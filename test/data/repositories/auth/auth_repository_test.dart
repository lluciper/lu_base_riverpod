import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/data/index.dart';

import '../../../helpers/fakes.dart';

/// A project's other way of logging in (OTP, social, sign-up): its own API
/// call, then the session start every login shares.
class _OtpAuthRepository extends AuthRepository {
  _OtpAuthRepository(super.services);

  Future<void> verifyOtp(LoginResponseModel tokens) => startSession(tokens);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthSession session;

  Future<AuthRepository> buildRepository(LoginResponseModel response) async {
    FlutterSecureStorage.setMockInitialValues({});
    session = AuthSession(SecureStorage(const FlutterSecureStorage()));
    return AuthRepository(
      await fakeServices(session, dio: FakeDioClient(loginResponse: response)),
    );
  }

  const request = LoginRequestModel(email: 'a@b.co', password: '12345678');

  test('login stores access and refresh tokens', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access', refreshToken: 'refresh'),
    );

    final response = await repository.login(request);

    expect(response.accessToken, 'access');
    expect(await session.accessToken, 'access');
    expect(await session.refreshToken, 'refresh');
  });

  test('login without a refresh token stores only the access token', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access'),
    );

    await repository.login(request);

    expect(await session.accessToken, 'access');
    expect(await session.refreshToken, isNull);
  });

  test('login ends the session of the account logged in before', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access-B'),
    );
    await session.start(
      LoginResponseModel(accessToken: 'access-A', refreshToken: 'refresh-A'),
    );
    var ended = 0;
    repository.sessionEnded.addListener(() => ended++);

    await repository.login(request);

    expect(ended, 1); // A's requests no longer count as the current session
    expect(await session.accessToken, 'access-B');
    expect(
      await session.refreshToken,
      isNull,
      reason: "B's session must never be refreshed with A's refresh token",
    );
  });

  test('while login ends the old session, no token is visible', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access-B'),
    );
    await session.start(LoginResponseModel(accessToken: 'access-A'));
    final loggedIn = <Future<bool>>[];
    // The router re-runs its login guards inside this notification.
    repository.sessionEnded.addListener(
      () => loggedIn.add(repository.isLoggedIn()),
    );

    await repository.login(request);

    expect(await Future.wait(loggedIn), [
      false,
    ], reason: "a token here sends LoginPage's user to Home, not on to `from`");
  });

  test('another way of logging in ends the old session like login', () async {
    FlutterSecureStorage.setMockInitialValues({});
    session = AuthSession(SecureStorage(const FlutterSecureStorage()));
    final repository = _OtpAuthRepository(await fakeServices(session));
    await session.start(
      LoginResponseModel(accessToken: 'access-A', refreshToken: 'refresh-A'),
    );
    final loggedIn = <Future<bool>>[];
    repository.sessionEnded.addListener(
      () => loggedIn.add(repository.isLoggedIn()),
    );

    await repository.verifyOtp(LoginResponseModel(accessToken: 'access-B'));

    expect(await Future.wait(loggedIn), [false]);
    expect(await session.accessToken, 'access-B');
    expect(await session.refreshToken, isNull);
  });

  test('isLoggedIn is false without a token and true after login', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access'),
    );

    expect(await repository.isLoggedIn(), isFalse);
    await repository.login(request);
    expect(await repository.isLoggedIn(), isTrue);
  });

  test('logout clears the tokens and signals the session end', () async {
    final repository = await buildRepository(
      LoginResponseModel(accessToken: 'access', refreshToken: 'refresh'),
    );
    await repository.login(request);
    var ended = 0;
    repository.sessionEnded.addListener(() => ended++);

    await repository.logout();

    expect(await repository.isLoggedIn(), isFalse);
    expect(await session.refreshToken, isNull);
    expect(ended, 1);
  });

  test('unreadable storage counts as logged out instead of throwing', () async {
    final repository = AuthRepository(
      await fakeServices(AuthSession(BrokenSecureStorage())),
    );

    expect(await repository.isLoggedIn(), isFalse);
  });

  test('a logout while a token is being read wins', () async {
    FlutterSecureStorage.setMockInitialValues({
      LocalStorageKey.refreshToken: 'stale',
    });
    session = AuthSession(SecureStorage(const FlutterSecureStorage()));

    // e.g. the first refresh reads the token while the user taps Log out
    final reading = session.refreshToken;
    final loggingOut = session.end();

    expect(await reading, isNull);
    await loggingOut;
    expect(await session.refreshToken, isNull);
  });

  test(
    'a logout while a token is still being written leaves none on disk',
    () async {
      // A storage whose write finishes after a delete called later.
      final disk = _SlowDisk()..values[LocalStorageKey.refreshToken] = 'r-1';
      session = AuthSession(SecureStorage(disk));

      final saving = session.refresh(
        (_) async => LoginResponseModel(accessToken: 'access'),
      );
      await disk.writing.future; // the refresh is saving its token
      final loggingOut = session.end(); // the user logs out
      disk.encrypted.complete();
      await Future.wait([saving, loggingOut]);

      expect(disk.values, isEmpty);
      // After a reload the app starts logged out.
      expect(await AuthSession(SecureStorage(disk)).accessToken, isNull);
    },
  );

  test('a logout and login while the refresh token is being read do not '
      "send the new session's refresh token", () async {
    final disk = _SlowDisk()..values[LocalStorageKey.refreshToken] = 'r-A';
    disk.encrypted.complete(); // writes are not what this test is about
    disk.unlocked = Completer<void>();
    session = AuthSession(SecureStorage(disk));
    final auth = AuthRepository(
      await fakeServices(
        session,
        dio: FakeDioClient(
          loginResponse: LoginResponseModel(
            accessToken: 'access-B',
            refreshToken: 'r-B',
          ),
        ),
      ),
    );
    final sent = <String>[];

    final refreshing = session
        .refresh((refreshToken) async {
          sent.add(refreshToken);
          return LoginResponseModel(accessToken: 'new');
        })
        .then<Object?>((_) => null, onError: (Object e) => e);
    await auth.logout();
    await auth.login(request);
    disk.unlocked.complete(); // the Keychain answers A's read only now

    expect(await refreshing, isStateError);
    expect(sent, isEmpty, reason: "a rotating backend would revoke B's token");
    expect(await session.accessToken, 'access-B');
    expect(await session.refreshToken, 'r-B');
  });

  group('a Keychain/Keystore that cannot be written', () {
    late AuthRepository repository;

    setUp(() async {
      session = AuthSession(SecureStorage(_FailingWritesStorage()));
      repository = AuthRepository(
        await fakeServices(
          session,
          dio: FakeDioClient(
            loginResponse: LoginResponseModel(
              accessToken: 'access',
              refreshToken: 'refresh',
            ),
          ),
        ),
      );
    });

    test('login still works for this run', () async {
      await repository.login(request);

      expect(await repository.isLoggedIn(), isTrue);
      expect(await session.refreshToken, 'refresh');
    });

    test('logout still ends the session', () async {
      await repository.login(request);
      var ended = 0;
      repository.sessionEnded.addListener(() => ended++);

      await repository.logout();

      expect(ended, 1);
      expect(await repository.isLoggedIn(), isFalse);
    });
  });

  test(
    'DemoAuthRepository logs in without the API and stores tokens',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      session = AuthSession(SecureStorage(const FlutterSecureStorage()));
      // FakeDioClient() fails the test if the demo login calls the API.
      final repository = DemoAuthRepository(await fakeServices(session));

      await repository.login(request);

      expect(await repository.isLoggedIn(), isTrue);
      expect(await session.refreshToken, isNotNull);
      await repository.logout();
      expect(await repository.isLoggedIn(), isFalse);
    },
  );
}

/// Keychain/Keystore whose writes and deletes fail; reads find nothing.
class _FailingWritesStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.memberName == #read
      ? Future<String?>.value()
      : Future<void>.error(PlatformException(code: 'keystore-unavailable'));
}

/// Storage whose writes wait for [encrypted] and reads for [unlocked], while
/// a delete runs at once. [writing] completes when the first write starts.
class _SlowDisk implements FlutterSecureStorage {
  final values = <String, String>{};
  final writing = Completer<void>();
  final encrypted = Completer<void>();
  Completer<void> unlocked = Completer<void>()..complete();

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    switch (invocation.memberName) {
      case #write:
        if (!writing.isCompleted) writing.complete();
        return encrypted.future.then(
          (_) => values[key] = invocation.namedArguments[#value] as String,
        );
      case #delete:
        return Future<void>.sync(() => values.remove(key));
      default:
        return unlocked.future.then((_) => values[key]);
    }
  }
}
