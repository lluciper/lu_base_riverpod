import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart' show addTearDown, fail;
import 'package:logger/logger.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:lubaseriverpod/utils/index.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Turns the app's logs on for the current test and collects them instead of
/// printing: what `reportError` reported (`[ERROR] …` in debug) and what
/// `LoggerInterceptor` printed.
List<String> captureLogs() {
  final logs = <String>[];
  final enabled = LoggerHelper.enabled;
  final info = LoggerHelper.loggerInfo;
  final error = LoggerHelper.loggerError;
  LoggerHelper.enabled = true;
  LoggerHelper.loggerInfo = LoggerHelper.loggerError = Logger(
    filter: _Collect(logs),
  );
  addTearDown(() {
    LoggerHelper.enabled = enabled;
    LoggerHelper.loggerInfo = info;
    LoggerHelper.loggerError = error;
  });
  return logs;
}

class _Collect extends LogFilter {
  _Collect(this.logs);

  final List<String> logs;

  @override
  bool shouldLog(LogEvent event) {
    logs.add('${event.message}');
    return false; // collected, not printed
  }
}

/// In-memory auth for tests: logged out by default, login succeeds unless
/// [onLogin] says otherwise. When `AuthRepository` gains a member, add it here
/// once instead of in every test.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.loggedIn = false, this.onLogin});

  bool loggedIn;
  Future<LoginResponseModel> Function(LoginRequestModel request)? onLogin;
  final requests = <LoginRequestModel>[];
  final _sessionEnded = ValueNotifier<int>(0);

  @override
  Listenable get sessionEnded => _sessionEnded;

  @override
  Future<bool> isLoggedIn() async => loggedIn;

  @override
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    requests.add(request);
    final response =
        await (onLogin?.call(request) ??
            Future.value(LoginResponseModel(accessToken: 'token')));
    await startSession(response);
    return response;
  }

  @override
  Future<void> startSession(LoginResponseModel tokens) async {
    _sessionEnded.value++; // like the real one: the previous session ends
    loggedIn = true;
  }

  @override
  Future<LoginResponseModel> requestLogin(LoginRequestModel request) =>
      throw UnimplementedError('FakeAuthRepository overrides login itself');

  /// Same effect as the interceptor clearing tokens or the user logging out.
  @override
  Future<void> logout() async {
    loggedIn = false;
    _sessionEnded.value++;
  }
}

class FakeRepository implements Repository {
  FakeRepository({AuthRepository? auth}) : auth = auth ?? FakeAuthRepository();

  @override
  final AuthRepository auth;
}

/// A Dio `HttpClientAdapter` that answers every request with [onFetch], so a
/// test sees the real request (method, path, headers, body) and no network.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => onFetch(options);

  @override
  void close({bool force = false}) {}
}

/// A JSON response of [status] with [body], for [FakeHttpAdapter].
ResponseBody jsonResponse(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

/// The API answering a login with [loginResponse]. Any other call, or a login
/// without one (e.g. a demo login reaching the network), fails the test.
class FakeDioClient implements DioClient {
  FakeDioClient({this.loginResponse});

  final LoginResponseModel? loginResponse;

  @override
  Future<LoginResponseModel> login(LoginRequestModel request) async =>
      loginResponse ?? fail('Unexpected API call: login');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      fail('Unexpected API call: ${invocation.memberName}');
}

/// `Services` for a repository under test: [session], empty preferences, and
/// [dio] (by default one that fails the test if called).
Future<Services> fakeServices(AuthSession session, {DioClient? dio}) async {
  SharedPreferences.setMockInitialValues({});
  return Services(
    dio ?? FakeDioClient(),
    SharePreference(await SharedPreferences.getInstance()),
    session,
  );
}

/// Storage whose reads fail, like a Keychain that is locked or corrupted.
class BrokenSecureStorage extends SecureStorage {
  BrokenSecureStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> read(String key) =>
      Future.error(PlatformException(code: 'keychain-unavailable'));
}
