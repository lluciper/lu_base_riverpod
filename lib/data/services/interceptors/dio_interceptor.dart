import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../utils/error/error_reporter.dart';
import '../../index.dart';

/// Adds the access token, refreshes it on 401 (through [AuthSession.refresh])
/// and resends once, and maps a connection cut mid-request to
/// `connectionError`. Offline needs no check of its own: Dio already reports a
/// failed connection as `connectionError`.
///
/// Each request carries the [AuthSession.id] it was sent in: once that session
/// ended (logout, another login), its 401 or forceLogout only fails it — no
/// refresh, no resend with the next session's token, no logout.
///
/// Not a [QueuedInterceptorsWrapper]: its onError queue deadlocks when a
/// retried request fails, and it serializes every request.
///
/// Needs dio >= 5.11: older versions did not observe errors thrown by async
/// callbacks, so a throwing interceptor left the request hanging forever.
class DioInterceptor extends Interceptor {
  DioInterceptor(this._dio, this._session);

  final Dio _dio;
  final AuthSession _session;
  late final _api = DioClient(_dio);

  static const _retriedKey = 'auth_retried';
  static const _sessionIdKey = 'auth_session';

  /// Whether the request gets the token: our API only, except login/refresh.
  /// Same origin (scheme, host, port) as this Dio's baseUrl: another host
  /// (e.g. a pre-signed upload link), plain `http` or another port on the
  /// same host must never see it. This Dio's baseUrl, not the request's: a
  /// Retrofit client with its own `@RestApi(baseUrl:)` sets that on each of
  /// its requests. Compared field by field: `Uri.origin` throws without one.
  /// Other requests keep their own `Authorization`, and their 401 or
  /// forceLogout belongs to that host: no refresh, no logout.
  bool isAuthenticatedPath(RequestOptions options) {
    final api = Uri.parse(_dio.options.baseUrl);
    final uri = options.uri;
    return uri.scheme == api.scheme &&
        uri.host == api.host &&
        uri.port == api.port &&
        !ApiConstants.nonAuthenticatedPaths.contains(options.path);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Kept on a retry: the retry belongs to the same session.
    options.extra.putIfAbsent(_sessionIdKey, () => _session.id);
    if (isAuthenticatedPath(options)) {
      final accessToken = await _session.accessToken;
      // Checked after the read, with no await before the header is set.
      if (_session.isCurrent(options.extra[_sessionIdKey] as int?) &&
          accessToken != null &&
          accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    // A refresh rejected with a body Dio cannot parse must keep its status
    // (a parse error drops it, and the dead session would be kept). The
    // body of a failed refresh is never read.
    if (options.path == ApiConstants.refreshToken) {
      options.receiveDataWhenStatusError = false;
    }

    // No Content-Type here: Dio infers it from the body (JSON for maps,
    // multipart for FormData) and keeps one set explicitly on the request.
    // Headers set on the request win. The language follows the app (S.load
    // sets Intl's locale), so server messages match the UI.
    options.headers
      ..putIfAbsent('Accept', () => 'application/json')
      // Intl uses `pt_BR`; the header wants a language tag (`pt-BR`).
      ..putIfAbsent(
        'Accept-Language',
        () => Intl.getCurrentLocale().replaceAll('_', '-'),
      );
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      await _onError(err, handler);
    } catch (e, s) {
      // A bug here: reported, while the user still gets the original API
      // error (and its server message) Dio would otherwise replace.
      reportError(e, s);
      if (!handler.isCompleted) handler.next(err);
    }
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final currentSession =
        isAuthenticatedPath(requestOptions) &&
        _session.isCurrent(requestOptions.extra[_sessionIdKey] as int?);

    // Any status: the server ends the session for good (e.g. user deleted).
    // The router moves to Login (see `refreshListenable` in app_router.dart).
    if (currentSession && _isForceLogout(err.response)) {
      await _session.end();
      handler.next(err);
      return;
    }
    // Not the refresh itself (a backend may want the Bearer on it): its 401
    // means the refresh was rejected (AuthSession.refresh ends the session),
    // and handling it here would wait on its own refresh forever.
    if (currentSession &&
        err.response?.statusCode == HttpStatus.unauthorized &&
        requestOptions.path != ApiConstants.refreshToken) {
      await _handleUnauthorized(err, handler);
      return;
    }
    // Cut off mid-request (upload or response body): Dio says `unknown`, but
    // for the user it is the network, not an unknown error. A local file
    // error (e.g. an upload's temporary file deleted) is a bug, not offline.
    final cause = err.error;
    if (err.type == DioExceptionType.unknown &&
        cause is IOException &&
        cause is! FileSystemException) {
      handler.next(
        DioException.connectionError(
          requestOptions: requestOptions,
          reason: '${err.error}',
          error: err.error,
        ),
      );
      return;
    }
    handler.next(err);
  }

  Future<void> _handleUnauthorized(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    // A fresh token was just issued for this retry: a 401 now comes from this
    // endpoint (e.g. a wrong current password), not from the session.
    if (options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    try {
      await _refreshAccessToken(options);
    } catch (e) {
      // Session kept (offline, timeout, 5xx): report that failure, e.g.
      // "network error". Session ended: the router is already leaving.
      handler.next(
        e is DioException && !AuthSession.isRefreshRejected(e) ? e : err,
      );
      return;
    }

    // onRequest attaches the new token, if the session is still current.
    options.extra[_retriedKey] = true;
    // A FormData body can only be sent once.
    final data = options.data;
    if (data is FormData) options.data = data.clone();
    try {
      handler.resolve(await _dio.fetch(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<void> _refreshAccessToken(RequestOptions failed) async {
    // Another request refreshed after this one was sent: just retry.
    final current = await _session.accessToken;
    if (current != null &&
        current.isNotEmpty &&
        failed.headers['Authorization'] != 'Bearer $current') {
      return;
    }
    await _session.refresh(
      (refreshToken) => _api.refreshToken(
        RefreshTokenRequestModel(refreshToken: refreshToken),
      ),
    );
  }

  /// The server ends the session for good (e.g. the user was deleted): logout
  /// without trying a refresh. Reads the raw body, not a DTO, so an unexpected
  /// error shape cannot throw here. Rename the key to match the backend.
  bool _isForceLogout(Response? response) {
    var data = response?.data;
    if (data is String) {
      try {
        data = jsonDecode(data);
      } on FormatException {
        return false;
      }
    }
    return data is Map && data['forceLogout'] == true;
  }
}
