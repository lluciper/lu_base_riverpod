import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../utils/error/error_reporter.dart';
import '../../models/auth/login_response_model.dart';
import '../storage/local_storage_key.dart';
import '../storage/secure_storage.dart';

/// The login session: its tokens, its [id] and its end. The one owner of the
/// session rules, so DioInterceptor and AuthRepository cannot break them:
///
/// - **One id per session.** [end] (logout, a rejected refresh, forceLogout,
///   and [start] — a login first ends what is left of the previous session)
///   grows [id]. A request or refresh remembers the [id] it started in and,
///   via [isCurrent], never attaches, saves or ends anything once that session
///   is over: an old account's data never goes out with the next account's
///   token, and its late 401 or forceLogout never logs the next account out.
///   Check [isCurrent] right where the token is used or saved, with no `await`
///   in between.
/// - **[end] clears memory, then notifies [ended]**: the router's login guards
///   re-run inside that notification and must see no token (see LoginRoute).
/// - **One refresh in flight** ([refresh]): concurrent 401s share it, since
///   each refreshing would issue conflicting tokens.
/// - **Both tokens change together**, in memory at once: a logout or login
///   never lands between the access and the refresh token.
/// - Tokens are kept in memory for this run: the interceptor and the login
///   guard ask on every request and navigation (a Keychain/Keystore read is
///   slow), and a failed write must not log the user out (it is reported).
class AuthSession {
  AuthSession(this._storage);

  final SecureStorage _storage;
  final _ended = ValueNotifier<int>(0);
  final _tokens = <String, String?>{};
  Future<String>? _refreshing;

  /// Notifies on [end]. The router listens to it to leave screens that need
  /// login.
  Listenable get ended => _ended;

  /// The current session; grows on every [end].
  int get id => _ended.value;

  /// Whether the session [sessionId] (an earlier [id]) has not ended yet.
  bool isCurrent(int? sessionId) => sessionId == _ended.value;

  Future<String?> get accessToken => _token(LocalStorageKey.accessToken);

  Future<String?> get refreshToken => _token(LocalStorageKey.refreshToken);

  Future<String?> _token(String key) async {
    if (_tokens.containsKey(key)) return _tokens[key];
    final value = await _storage.read(key);
    // A save or logout during the read is newer than what was read.
    return _tokens.containsKey(key) ? _tokens[key] : _tokens[key] = value;
  }

  /// Every way of logging in ends with this once its API call succeeds. Ends
  /// what is left of the previous session first (e.g. a refresh token left
  /// when the access token could not be read).
  Future<void> start(LoginResponseModel tokens) async {
    await end();
    await _save(tokens);
  }

  /// Ends the session at once, even when the device storage fails: a logout
  /// that does nothing, or a first launch that never starts, is worse than a
  /// token left on disk (reported by SecureStorage).
  Future<void> end() async {
    _tokens[LocalStorageKey.accessToken] = null;
    _tokens[LocalStorageKey.refreshToken] = null;
    _ended.value++;
    await _storage.delete([
      LocalStorageKey.accessToken,
      LocalStorageKey.refreshToken,
    ]);
  }

  /// Both writes start before any await (each updates memory at once).
  Future<void> _save(LoginResponseModel tokens) {
    Future<bool> set(String key, String value) {
      _tokens[key] = value;
      return _storage.write(key, value);
    }

    final refreshToken = tokens.refreshToken;
    return Future.wait([
      set(LocalStorageKey.accessToken, tokens.accessToken),
      if (refreshToken != null) set(LocalStorageKey.refreshToken, refreshToken),
    ]);
  }

  /// Gets new tokens with [request] (the refresh API call) and saves them;
  /// returns the new access token. Calls while one is in flight share it.
  ///
  /// Only a definite "no" ([isRefreshRejected]) ends the session; offline,
  /// timeouts and 5xx keep it, so the next call can refresh again. A session
  /// that ended meanwhile is neither brought back nor ended again.
  Future<String> refresh(
    Future<LoginResponseModel> Function(String refreshToken) request,
  ) => _refreshing ??= _refresh(request).whenComplete(() => _refreshing = null);

  Future<String> _refresh(
    Future<LoginResponseModel> Function(String refreshToken) request,
  ) async {
    final session = id;
    try {
      final refreshToken = await this.refreshToken;
      // Logged out (and maybe in again) during the Keychain read: the token
      // read is the next session's, and a backend that rotates refresh tokens
      // would revoke it once sent.
      if (!isCurrent(session)) throw StateError('Session ended during refresh');
      if (refreshToken == null || refreshToken.isEmpty) {
        throw StateError('No refresh token');
      }
      final tokens = await request(refreshToken);
      // Logged out (or another login) while the refresh was in flight: saving
      // these tokens would bring the ended session back.
      if (!isCurrent(session)) {
        throw StateError('Session ended during refresh');
      }
      await _save(tokens);
      return tokens.accessToken;
    } catch (e, s) {
      // Neither the network, the server's answer nor our expected StateErrors:
      // a bug (e.g. the refresh response no longer matches its DTO) or an
      // unreadable Keychain. It ends the session too, and the caller only
      // sees the 401, so report it here, once for all waiting requests.
      // A Dio `unknown` (a 200 body that is not JSON, e.g. a captive portal)
      // keeps the session, so nobody would hear of it otherwise.
      if ((e is! DioException && e is! StateError) ||
          (e is DioException && e.type == DioExceptionType.unknown)) {
        reportError(e, s);
      }
      if (isRefreshRejected(e) && isCurrent(session)) await end();
      rethrow;
    }
  }

  /// Ends the session only for an error that is not a [DioException] (no
  /// refresh token, a response that does not match its DTO) or a response
  /// 400/401/403 (expired or revoked; adjust to the backend). Any other
  /// [DioException] — offline, timeout, 5xx, an unreadable body, so no
  /// response status — keeps the session: never treat a missing status as 401.
  ///
  /// Chỉ kết thúc phiên khi lỗi không phải [DioException] (không có refresh
  /// token, response lệch DTO) hoặc response 400/401/403. [DioException] khác
  /// — mất mạng, timeout, 5xx, body không đọc được (không có status) — giữ
  /// phiên: không coi thiếu status là 401.
  static bool isRefreshRejected(Object error) =>
      error is! DioException ||
      const {400, 401, 403}.contains(error.response?.statusCode);
}
