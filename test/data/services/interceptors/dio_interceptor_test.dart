import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lubaseriverpod/data/index.dart';

import '../../../helpers/fakes.dart';

/// A Keychain that is slow to write A's refreshed token (`new`): another login
/// can run while the refresh is saving.
class _SlowKeychain extends SecureStorage {
  _SlowKeychain() : super(const FlutterSecureStorage());

  final saving = Completer<void>();
  final release = Completer<void>();

  @override
  Future<bool> write(String key, String value) async {
    final saved = super.write(key, value); // memory already, Keychain later
    if (value == 'new') {
      saving.complete();
      await release.future;
    }
    return saved;
  }
}

/// A bug while ending the session: ending it throws.
class _FailingEndSession extends AuthSession {
  _FailingEndSession() : super(SecureStorage(const FlutterSecureStorage()));

  @override
  Future<void> end() => Future.error(StateError('end() bug'));
}

/// A backend that wants the Bearer on refresh too: the project removed the
/// refresh path from `ApiConstants.nonAuthenticatedPaths`.
class _BearerOnRefresh extends DioInterceptor {
  _BearerOnRefresh(super.dio, super.session);

  @override
  bool isAuthenticatedPath(RequestOptions options) =>
      super.isAuthenticatedPath(options) ||
      options.path == ApiConstants.refreshToken;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthSession session;
  late Dio dio;
  late int refreshCalls;
  late int refreshStatus; // 200 = new tokens, otherwise this status
  late Object? refreshThrows; // thrown instead: offline, timeout
  late ResponseBody Function()? refreshRaw; // answered instead, as it is
  late String acceptedToken;
  late Future<void> Function(RequestOptions options)? beforeApiResponse;
  late Map<String, dynamic> unauthorizedBody;
  late Completer<void>? refreshGate;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      LocalStorageKey.accessToken: 'old',
      LocalStorageKey.refreshToken: 'refresh-1',
    });
    session = AuthSession(SecureStorage(const FlutterSecureStorage()));
    refreshCalls = 0;
    refreshStatus = 200;
    refreshThrows = null;
    refreshRaw = null;
    acceptedToken = 'new';
    beforeApiResponse = null;
    unauthorizedBody = {};
    refreshGate = null;

    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = FakeHttpAdapter((options) async {
        if (options.path == ApiConstants.refreshToken) {
          refreshCalls++;
          await refreshGate?.future;
          // Slow refresh so concurrent 401s overlap with it.
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (refreshThrows case final error?) throw error;
          if (refreshRaw case final raw?) return raw();
          return refreshStatus == 200
              ? jsonResponse(200, {
                  'access_token': 'new',
                  'refresh_token': 'refresh-2',
                })
              : jsonResponse(refreshStatus, {});
        }
        await beforeApiResponse?.call(options);
        return options.headers['Authorization'] == 'Bearer $acceptedToken'
            ? jsonResponse(200, {'path': options.path})
            : jsonResponse(401, unauthorizedBody);
      });
    dio.interceptors.add(DioInterceptor(dio, session));
  });

  Matcher isStatus(int code) => isA<DioException>().having(
    (e) => e.response?.statusCode,
    'statusCode',
    code,
  );

  /// User B logs in through the app's login while user A's tokens are still
  /// stored, with no logout in between: the router keeps a logged-in user off
  /// Login, but the login itself must still end A's session.
  Future<void> logInAsB() async {
    final auth = AuthRepository(
      await fakeServices(
        session,
        dio: FakeDioClient(
          loginResponse: LoginResponseModel(
            accessToken: 'token-B',
            refreshToken: 'refresh-B',
          ),
        ),
      ),
    );
    await auth.login(const LoginRequestModel(email: 'b', password: 'b'));
  }

  test(
    'concurrent 401s share one refresh, then all retry with the new token',
    () async {
      final responses = await Future.wait([
        dio.get<dynamic>('/a'),
        dio.get<dynamic>('/b'),
        dio.get<dynamic>('/c'),
      ]);

      expect(responses.map((r) => r.statusCode), everyElement(200));
      expect(refreshCalls, 1);
      expect(await session.accessToken, 'new');
      expect(await session.refreshToken, 'refresh-2');
    },
  );

  test(
    'a rejected refresh fails every waiting request once and ends the session',
    () async {
      refreshStatus = 401; // refresh token expired or revoked by the server
      var sessionEnded = 0;
      session.ended.addListener(() => sessionEnded++);

      final results = await Future.wait([
        dio.get<dynamic>('/a').then<Object>((r) => r, onError: (Object e) => e),
        dio.get<dynamic>('/b').then<Object>((r) => r, onError: (Object e) => e),
      ]);

      expect(results, everyElement(isStatus(401)));
      expect(refreshCalls, 1);
      expect(await session.accessToken, isNull);
      expect(await session.refreshToken, isNull);
      expect(sessionEnded, greaterThan(0)); // the router moves to Login on this
    },
  );

  test(
    'a 401 after a successful refresh is reported without logging out',
    () async {
      acceptedToken = 'never'; // e.g. wrong current password on this endpoint
      var sessionEnded = 0;
      session.ended.addListener(() => sessionEnded++);

      await expectLater(dio.get<dynamic>('/a'), throwsA(isStatus(401)));

      expect(refreshCalls, 1);
      expect(sessionEnded, 0);
      expect(await session.accessToken, 'new');
      expect(await session.refreshToken, 'refresh-2');
    },
  );

  test('a 401 for a token that was already refreshed just retries', () async {
    // Another request refreshes while this one is in flight with 'old'.
    beforeApiResponse = (options) async {
      if (options.headers['Authorization'] == 'Bearer old') {
        await session.refresh(
          (_) async => LoginResponseModel(accessToken: 'new'),
        );
      }
    };

    final response = await dio.get<dynamic>('/a');
    expect(response.statusCode, 200);
    expect(refreshCalls, 0);
  });

  test('401 on a non-authenticated path is not refreshed', () async {
    await expectLater(
      dio.post<dynamic>(ApiConstants.login),
      throwsA(isStatus(401)),
    );
    expect(refreshCalls, 0);
  });

  test('forceLogout clears tokens without refreshing', () async {
    unauthorizedBody = {'forceLogout': true};

    await expectLater(dio.get<dynamic>('/a'), throwsA(isStatus(401)));
    expect(refreshCalls, 0);
    expect(await session.accessToken, isNull);
  });

  test('forceLogout ends the session whatever the status', () async {
    dio.httpClientAdapter = FakeHttpAdapter(
      (options) async => jsonResponse(403, {'forceLogout': true}),
    );

    await expectLater(dio.get<dynamic>('/a'), throwsA(isStatus(403)));
    expect(await session.accessToken, isNull);
  });

  test('requests carry the stored access token', () async {
    acceptedToken = 'old';
    final response = await dio.get<dynamic>('/a');
    expect(response.requestOptions.headers['Authorization'], 'Bearer old');
    expect(refreshCalls, 0);
  });

  test('the token goes only to the API host', () async {
    final sent = <String>[];
    dio.httpClientAdapter = FakeHttpAdapter((options) async {
      sent.add('${options.uri.host} ${options.headers['Authorization']}');
      return jsonResponse(
        401,
        {},
      ); // another host's 401 is not about our session
    });

    // e.g. uploading to a pre-signed S3 link with the same Dio
    await expectLater(
      dio.put<dynamic>('https://bucket.s3.test/f.png?sig=1'),
      throwsA(isStatus(401)),
    );
    expect(sent, ['bucket.s3.test null']);
    expect(await session.accessToken, 'old');
  });

  test('the token goes only to the API origin: same scheme and port', () async {
    final sent = <String>[];
    dio.httpClientAdapter = FakeHttpAdapter((options) async {
      sent.add('${options.uri.origin} ${options.headers['Authorization']}');
      return jsonResponse(200, {});
    });

    await dio.get<dynamic>('http://api.test/a'); // readable on the network
    await dio.get<dynamic>('https://api.test:8443/a'); // another server
    await dio.get<dynamic>('https://API.test:443/a'); // the API itself

    expect(sent, [
      'http://api.test null',
      'https://api.test:8443 null',
      'https://api.test Bearer old',
    ]);
  });

  test('a dev server on http with a port is still our API', () async {
    dio.options.baseUrl = 'http://10.0.2.2:8080';
    acceptedToken = 'old';

    final response = await dio.get<dynamic>('/a');

    expect(response.requestOptions.headers['Authorization'], 'Bearer old');
  });

  test('a client with its own baseUrl on this Dio is not our API', () async {
    // What retrofit_generator emits for @RestApi(baseUrl: …) + @GET('/geocode').
    final thirdParty = Options(method: 'GET')
        .compose(dio.options, '/geocode')
        .copyWith(baseUrl: 'https://maps.other.test');
    final sent = <String>[];
    dio.httpClientAdapter = FakeHttpAdapter((options) async {
      sent.add('${options.uri} ${options.headers['Authorization']}');
      return jsonResponse(401, unauthorizedBody);
    });

    await expectLater(dio.fetch<dynamic>(thirdParty), throwsA(isStatus(401)));
    unauthorizedBody = {'forceLogout': true};
    await expectLater(dio.fetch<dynamic>(thirdParty), throwsA(isStatus(401)));

    // No token, no refresh request, no logout.
    expect(sent, List.filled(2, 'https://maps.other.test/geocode null'));
    expect(await session.accessToken, 'old');
  });

  test('2xx responses other than 200 are successful', () async {
    acceptedToken = 'old';
    beforeApiResponse = null;
    dio.httpClientAdapter = FakeHttpAdapter(
      (options) async => jsonResponse(201, {}),
    );

    final response = await dio.post<dynamic>('/items');
    expect(response.statusCode, 201);
  });

  group('request headers', () {
    late String? sentContentType;

    setUp(() {
      acceptedToken = 'old';
      beforeApiResponse = (options) async =>
          sentContentType = options.contentType;
    });

    test('JSON bodies are sent as application/json', () async {
      await dio.post<dynamic>('/items', data: {'name': 'a'});
      expect(sentContentType, startsWith('application/json'));
    });

    test('an explicit content type (form-urlencoded) is kept', () async {
      await dio.post<dynamic>(
        '/token',
        data: {'grant_type': 'password'},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      expect(sentContentType, startsWith(Headers.formUrlEncodedContentType));
    });

    test('FormData uploads keep the multipart content type', () async {
      await dio.post<dynamic>('/upload', data: FormData.fromMap({'f': 'x'}));
      expect(sentContentType, startsWith('multipart/form-data'));
    });

    test('per-request headers win; the language follows the app', () async {
      Map<String, dynamic>? sent;
      beforeApiResponse = (options) async => sent = options.headers;
      final appLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = appLocale);
      Intl.defaultLocale = 'en'; // what S.load sets

      await dio.get<dynamic>(
        '/report',
        options: Options(headers: {'Accept': 'application/pdf'}),
      );

      expect(sent?['Accept'], 'application/pdf');
      expect(sent?['Accept-Language'], 'en');
    });

    test('a locale with a region is sent as a language tag', () async {
      Map<String, dynamic>? sent;
      beforeApiResponse = (options) async => sent = options.headers;
      final appLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = appLocale);
      Intl.defaultLocale = 'pt_BR'; // what S.load sets for intl_pt_BR.arb

      await dio.get<dynamic>('/a');

      expect(sent?['Accept-Language'], 'pt-BR');
    });
  });

  group('errors without a response', () {
    Matcher isType(DioExceptionType type) =>
        isA<DioException>().having((e) => e.type, 'type', type);

    test('offline stays the connectionError Dio reports', () async {
      // What Dio's IO adapter throws when the host cannot be reached.
      dio.httpClientAdapter = FakeHttpAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'Failed host lookup',
        ),
      );

      await expectLater(
        dio.get<dynamic>('/a'),
        throwsA(isType(DioExceptionType.connectionError)),
      );
    });

    test('a connection dropped mid-request is a connectionError', () async {
      // Upload or response body cut off (lift, Wi-Fi ↔ 4G): Dio says unknown.
      for (final dropped in [
        const SocketException('Connection reset by peer'),
        const HttpException('Connection closed while receiving data'),
      ]) {
        dio.httpClientAdapter = FakeHttpAdapter(
          (options) async => throw dropped,
        );

        await expectLater(
          dio.get<dynamic>('/a'),
          throwsA(isType(DioExceptionType.connectionError)),
          reason: '$dropped',
        );
      }
    });

    test('a local file error is not reported as the network', () async {
      // e.g. uploading a temporary file deleted before it was read: a bug.
      dio.httpClientAdapter = FakeHttpAdapter(
        (options) async =>
            throw const FileSystemException('Cannot open file', '/tmp/a.jpg'),
      );

      await expectLater(
        dio.get<dynamic>('/a'),
        throwsA(isType(DioExceptionType.unknown)),
      );
    });

    test('a cancelled request stays cancelled', () async {
      dio.httpClientAdapter = FakeHttpAdapter(
        (options) => Completer<ResponseBody>().future,
      );
      final cancelToken = CancelToken();

      final request = dio.get<dynamic>('/a', cancelToken: cancelToken);
      cancelToken.cancel();

      await expectLater(request, throwsA(isType(DioExceptionType.cancel)));
    });
  });

  // A throwing interceptor used to hang requests (dio < 5.11): time out
  // quickly instead of waiting for the suite timeout if that ever returns.
  const noHang = Duration(seconds: 2);

  group('robustness', () {
    test(
      'a 401 with an unexpected body shape still refreshes and retries',
      () async {
        unauthorizedBody = {
          'success': 0,
          'error': {'code': 'TOKEN_EXPIRED'},
        };

        final response = await dio.get<dynamic>('/a').timeout(noHang);

        expect(response.statusCode, 200);
        expect(refreshCalls, 1);
      },
    );

    test(
      'a storage failure while adding the token fails the request',
      () async {
        final broken = Dio(BaseOptions(baseUrl: 'https://api.test'))
          ..httpClientAdapter = FakeHttpAdapter(
            (options) async => jsonResponse(200, {}),
          );
        broken.interceptors.add(
          DioInterceptor(broken, AuthSession(BrokenSecureStorage())),
        );

        await expectLater(
          broken.get<dynamic>('/a').timeout(noHang),
          throwsA(isA<DioException>()),
        );
      },
    );

    test('a FormData upload is resent after a refresh', () async {
      final response = await dio
          .post<dynamic>('/upload', data: FormData.fromMap({'f': 'x'}))
          .timeout(noHang);

      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
    });

    test(
      'logging out during a refresh does not bring the session back',
      () async {
        refreshGate = Completer<void>();
        final pending = dio
            .get<dynamic>('/a')
            .then<Object>((r) => r, onError: (Object e) => e);
        for (var i = 0; refreshCalls == 0 && i < 100; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(refreshCalls, 1, reason: 'refresh must be in flight');

        await session.end(); // the user taps Log out
        refreshGate!.complete();

        expect(await pending.timeout(noHang), isStatus(401));
        expect(await session.accessToken, isNull);
        expect(await session.refreshToken, isNull);
      },
    );

    test(
      "a request of user A is never resent with B's token after B logs in",
      () async {
        acceptedToken = 'token-B'; // a resend would land in B's account
        final sentAuth = <Object?>[];
        final answer = Completer<void>();
        beforeApiResponse = (options) async {
          sentAuth.add(options.headers['Authorization']);
          if (sentAuth.length == 1) await answer.future;
        };
        final save = dio
            .put<dynamic>('/profile', data: {'name': 'of user A'})
            .then<Object>((r) => r, onError: (Object e) => e);
        for (var i = 0; sentAuth.isEmpty && i < 100; i++) {
          await Future<void>.delayed(Duration.zero);
        }

        await logInAsB();
        answer.complete(); // A's save is answered: 401, A's token expired

        final result = await save.timeout(noHang);
        expect(sentAuth, ['Bearer old'], reason: "A's data must not reach B");
        expect(result, isStatus(401));
        expect(refreshCalls, 0);
        expect(await session.accessToken, 'token-B');
      },
    );

    test(
      "A's forceLogout arriving after B logs in keeps B logged in",
      () async {
        unauthorizedBody = {'forceLogout': true};
        var sent = false;
        final answer = Completer<void>();
        beforeApiResponse = (_) {
          sent = true;
          return answer.future;
        };
        final save = dio
            .put<dynamic>('/profile', data: {'name': 'of user A'})
            .then<Object>((r) => r, onError: (Object e) => e);
        for (var i = 0; !sent && i < 100; i++) {
          await Future<void>.delayed(Duration.zero);
        }

        await logInAsB();
        answer.complete();

        final result = await save.timeout(noHang);
        expect(await session.accessToken, 'token-B');
        expect(result, isStatus(401));
      },
    );

    test("B logging in during A's refresh keeps B's tokens", () async {
      acceptedToken = 'token-B'; // a resend with B's token would be saved
      final sentAuth = <Object?>[];
      beforeApiResponse = (options) async =>
          sentAuth.add(options.headers['Authorization']);
      refreshGate = Completer<void>();
      final pending = dio
          .get<dynamic>('/a')
          .then<Object>((r) => r, onError: (Object e) => e);
      for (var i = 0; refreshCalls == 0 && i < 100; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(refreshCalls, 1, reason: 'refresh must be in flight');

      await logInAsB();
      refreshGate!.complete(); // A's refresh answers only now

      final result = await pending.timeout(noHang);
      expect(await session.accessToken, 'token-B');
      expect(await session.refreshToken, 'refresh-B');
      expect(sentAuth, ['Bearer old'], reason: "A's data must not reach B");
      expect(result, isStatus(401));
    });

    test("B logging in while A's refresh saves its tokens keeps B's", () async {
      final slow = _SlowKeychain();
      session = AuthSession(slow); // logInAsB() logs in on this session
      dio.interceptors
        ..clear()
        ..add(DioInterceptor(dio, session));
      acceptedToken = 'token-B'; // a resend with B's token would be saved
      final sentAuth = <Object?>[];
      beforeApiResponse = (options) async =>
          sentAuth.add(options.headers['Authorization']);
      final save = dio
          .put<dynamic>('/profile', data: {'name': 'of user A'})
          .then<Object>((r) => r, onError: (Object e) => e);
      await slow.saving.future.timeout(noHang); // A got 401, refresh is saving

      await logInAsB();
      slow.release.complete();

      final result = await save.timeout(noHang);
      expect(await session.refreshToken, 'refresh-B');
      expect(sentAuth, everyElement('Bearer old'), reason: "A's data, not B's");
      expect(result, isStatus(401));
      expect(await session.accessToken, 'token-B');
    });
  });

  group('refresh fails without ending the session', () {
    late int sessionEnded;

    setUp(() {
      sessionEnded = 0;
      session.ended.addListener(() => sessionEnded++);
    });

    // Session first: the user is logged out the moment it ends, whatever
    // error the caller then sees.
    const keepReason =
        'Offline / timeout / 5xx on refresh must keep the session '
        '(CLAUDE.md § Auth & token): AuthSession.isRefreshRejected may only '
        'reject a DioException that carries a 400/401/403 response.';

    // [reports]: how many times reportError is reached. The network and the
    // server's answers are expected, not bugs, so 0; an answer nobody can read
    // (`unknown`, no response) keeps the session but is reported once.
    Future<void> expectSessionKeptThenRecovers(
      Matcher error, {
      int reports = 0,
    }) async {
      final logs = captureLogs();
      final result = await dio
          .get<dynamic>('/a')
          .timeout(noHang)
          .then<Object>((r) => r, onError: (Object e) => e);
      expect(sessionEnded, 0, reason: keepReason);
      expect(result, error);
      expect(await session.accessToken, 'old');
      expect(await session.refreshToken, 'refresh-1');

      // Network/server back: the next call refreshes and the user carries on.
      refreshThrows = null;
      refreshRaw = null;
      refreshStatus = 200;
      final response = await dio.get<dynamic>('/a').timeout(noHang);
      expect(response.statusCode, 200);
      expect(
        logs,
        hasLength(reports),
        reason: reports == 0
            ? 'Offline, timeouts and 5xx on refresh are not bugs: not reported.'
            : 'A refresh answer that cannot be read keeps the session, so '
                  'nobody sees it: AuthSession._refresh must reportError it '
                  'once (not the network, not a status the server sent).',
      );
    }

    test('server error (5xx) on refresh', () async {
      refreshStatus = 503;
      await expectSessionKeptThenRecovers(isStatus(503));
    });

    // No response at all (lift, tunnel, weak signal): the server never said
    // the refresh token is bad, so the user stays logged in.
    Matcher isType(DioExceptionType type) =>
        isA<DioException>().having((e) => e.type, 'type', type);
    final refreshRequest = RequestOptions(path: ApiConstants.refreshToken);

    test('offline during refresh', () async {
      refreshThrows = DioException.connectionError(
        requestOptions: refreshRequest,
        reason: 'Failed host lookup',
      );
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.connectionError),
      );
    });

    test('connection timeout during refresh', () async {
      refreshThrows = DioException.connectionTimeout(
        requestOptions: refreshRequest,
        timeout: const Duration(seconds: 30),
      );
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.connectionTimeout),
      );
    });

    test('receive timeout during refresh', () async {
      refreshThrows = DioException.receiveTimeout(
        requestOptions: refreshRequest,
        timeout: const Duration(seconds: 30),
      );
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.receiveTimeout),
      );
    });

    test('a connection dropped mid-refresh', () async {
      refreshThrows = const SocketException('Connection reset by peer');
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.connectionError),
      );
    });

    // Dio reports a 200 it cannot read as `unknown` with no response: still
    // not the server saying the refresh token is bad.
    // Also reported once: kept silently, a backend whose refresh answers
    // changed would be logged out later with nobody knowing.
    test('a captive portal answers the refresh with an HTML page', () async {
      refreshRaw = () => ResponseBody.fromString(
        '<html>Sign in to the Wi-Fi</html>',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      );
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.unknown),
        reports: 1,
      );
    });

    test('a refresh answer that is broken JSON', () async {
      refreshRaw = () => ResponseBody.fromString(
        '{bad',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
      await expectSessionKeptThenRecovers(
        isType(DioExceptionType.unknown),
        reports: 1,
      );
    });

    test('offline refresh behind concurrent 401s: one refresh, all fail, '
        'session kept', () async {
      final logs = captureLogs();
      refreshThrows = DioException.connectionError(
        requestOptions: refreshRequest,
        reason: 'Failed host lookup',
      );

      final results = await Future.wait([
        dio.get<dynamic>('/a').then<Object>((r) => r, onError: (Object e) => e),
        dio.get<dynamic>('/b').then<Object>((r) => r, onError: (Object e) => e),
      ]).timeout(noHang);

      expect(sessionEnded, 0, reason: keepReason);
      expect(results, everyElement(isType(DioExceptionType.connectionError)));
      expect(refreshCalls, 1);
      expect(await session.accessToken, 'old');
      expect(await session.refreshToken, 'refresh-1');
      expect(logs, isEmpty, reason: 'offline is not a bug to report');
    });
  });

  // The other side of the rule above: the server saying "no" still ends it.
  for (final status in [400, 403]) {
    test('a $status answer to the refresh ends the session', () async {
      refreshStatus = status;
      var sessionEnded = 0;
      session.ended.addListener(() => sessionEnded++);

      // The caller sees its own 401; the router is already leaving.
      await expectLater(
        dio.get<dynamic>('/a').timeout(noHang),
        throwsA(isStatus(401)),
      );

      expect(sessionEnded, 1);
      expect(await session.accessToken, isNull);
      expect(await session.refreshToken, isNull);
    });
  }

  // Dio reads the body before the status: an unparseable body of a 401/403
  // becomes `unknown` and loses the status, but the server did say no.
  for (final (status, body) in [(401, 'Unauthorized'), (403, '{bad')]) {
    test('a $status answer to the refresh with a body that is not valid JSON '
        'ends the session', () async {
      refreshRaw = () => ResponseBody.fromString(
        body,
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
      var sessionEnded = 0;
      session.ended.addListener(() => sessionEnded++);

      final result = await dio
          .get<dynamic>('/a')
          .timeout(noHang)
          .then<Object>((r) => r, onError: (Object e) => e);

      expect(
        sessionEnded,
        1,
        reason:
            'The server refused the refresh (CLAUDE.md § Auth & token): end '
            'the session even when Dio lost the status reading the body, '
            'e.g. by not parsing the body of a refresh error answer.',
      );
      expect(await session.accessToken, isNull);
      expect(await session.refreshToken, isNull);
      expect(result, isStatus(401)); // the caller sees its own 401
    });
  }

  test('a refresh sent with the Bearer and answered 401 ends the session '
      'instead of waiting on itself', () async {
    dio.interceptors
      ..clear()
      ..add(_BearerOnRefresh(dio, session));
    refreshStatus = 401; // the refresh token expired too
    final sentAuth = <Object?>[];
    final fetch = dio.httpClientAdapter as FakeHttpAdapter;
    dio.httpClientAdapter = FakeHttpAdapter((options) {
      if (options.path == ApiConstants.refreshToken) {
        sentAuth.add(options.headers['Authorization']);
      }
      return fetch.onFetch(options);
    });

    await expectLater(
      dio.get<dynamic>('/a').timeout(noHang),
      throwsA(isStatus(401)),
    );

    expect(sentAuth, ['Bearer old'], reason: 'one refresh, with the Bearer');
    expect(await session.accessToken, isNull);
  });

  test('no refresh token stored ends the session', () async {
    final logs = captureLogs();
    await const FlutterSecureStorage().delete(
      key: LocalStorageKey.refreshToken,
    );
    var sessionEnded = 0;
    session.ended.addListener(() => sessionEnded++);

    await expectLater(
      dio.get<dynamic>('/a').timeout(noHang),
      throwsA(isStatus(401)),
    );

    expect(refreshCalls, 0);
    expect(sessionEnded, 1);
    expect(await session.accessToken, isNull);
    expect(logs, isEmpty, reason: 'an expected state, not a bug to report');
  });

  test('a refresh answer that does not match its DTO ends the session '
      'and is reported', () async {
    final logs = captureLogs();
    var sessionEnded = 0;
    session.ended.addListener(() => sessionEnded++);
    dio.httpClientAdapter = FakeHttpAdapter(
      (options) async => options.path == ApiConstants.refreshToken
          // e.g. the backend now wraps it in an envelope the DTO does not read
          ? jsonResponse(200, {
              'data': {'access_token': 'new'},
            })
          : jsonResponse(401, {}),
    );

    await expectLater(
      dio.get<dynamic>('/a').timeout(noHang),
      throwsA(isStatus(401)),
    );

    expect(sessionEnded, 1);
    expect(logs, hasLength(1), reason: 'the bug reaches reportError once');
  });

  test(
    'a failure inside the error handling is reported, the API error kept',
    () async {
      final logs = captureLogs();
      dio.interceptors
        ..clear()
        ..add(DioInterceptor(dio, _FailingEndSession()));
      dio.httpClientAdapter = FakeHttpAdapter(
        (options) async =>
            jsonResponse(403, {'forceLogout': true, 'msg': 'Banned'}),
      );

      await expectLater(
        dio.get<dynamic>('/a').timeout(noHang),
        throwsA(isStatus(403)),
      );

      expect(logs, [contains('end() bug')]);
    },
  );
}
