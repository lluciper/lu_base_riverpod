import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lubaseriverpod/app_router.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';
import 'package:lubaseriverpod/view/features/detail/detail_page.dart';
import 'package:lubaseriverpod/view/features/home/home_page.dart';
import 'package:lubaseriverpod/view/features/login/login_page.dart';

import 'helpers/fakes.dart';

const _homeLink = 'lubaseriverpod://app/home';
const _loginLink = 'lubaseriverpod://app/login';

void main() {
  late FakeAuthRepository auth;
  late GoRouter router;

  // Fixed pumps: async redirects and page transitions need a few frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Starts the app as the OS does when it is launched by [link] (cold start).
  Future<void> launch(
    WidgetTester tester, {
    String link = '/',
    bool loggedIn = true,
    List<RouteBase> extraRoutes = const [],
  }) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = link;
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    auth = FakeAuthRepository(loggedIn: loggedIn);
    router = createAppRouter(
      refreshListenable: auth.sessionEnded,
      routes: [...$appRoutes, ...extraRoutes],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(FakeRepository(auth: auth)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await settle(tester);
  }

  /// Delivers [link] the way the engine does while the app is running.
  Future<void> openLink(WidgetTester tester, String link) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': link, 'state': null}),
      ),
      (_) {},
    );
    await settle(tester);
  }

  testWidgets('cold-start link to home opens Home with title and welcome', (
    tester,
  ) async {
    await launch(tester, link: _homeLink);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(S.current.home_title), findsOneWidget);
    expect(find.text(S.current.welcome), findsOneWidget);
  });

  testWidgets('without a token, a cold-start link to login opens Login', (
    tester,
  ) async {
    await launch(tester, link: _loginLink, loggedIn: false);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  group('Login with a token goes Home', () {
    testWidgets('a cold-start link to login opens Home', (tester) async {
      await launch(tester, link: _loginLink);

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('a link to login while running goes to Home', (tester) async {
      await launch(tester, link: 'lubaseriverpod://app/home/detail?id=1');

      await openLink(tester, _loginLink);

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(router.canPop(), isFalse); // like any link: the stack is replaced
    });

    testWidgets('a link to login with "from" opens Home too', (tester) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/login?from=%2Fhome%2Fdetail%3Fid%3D42',
      );

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(DetailPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  testWidgets('without a token, a link to home lands on Login', (tester) async {
    await launch(tester, link: _homeLink, loggedIn: false);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  group('login guard covers routes that do not declare one', () {
    // Only in these tests: top-level routes added without a redirect, like a
    // project adding `/settings` later.
    GoRoute screen(String path) =>
        GoRoute(path: path, builder: (_, _) => Text('screen $path'));
    final extraRoutes = [
      screen('/settings'),
      screen('/login/help'),
      screen('/loginhelp'),
      screen('/:username/posts'),
    ];

    testWidgets('without a token, a new top-level route lands on Login', (
      tester,
    ) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/settings?tab=2',
        loggedIn: false,
        extraRoutes: extraRoutes,
      );

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('screen /settings'), findsNothing);
      expect(
        router.state.uri.queryParameters['from'],
        '/settings?tab=2',
        reason: 'login then continues to the requested screen',
      );
    });

    testWidgets('with a token, the new route opens', (tester) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/settings',
        extraRoutes: extraRoutes,
      );
      expect(find.text('screen /settings'), findsOneWidget);
    });

    testWidgets('session ending on the new route moves to Login', (
      tester,
    ) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/settings',
        extraRoutes: extraRoutes,
      );

      await auth.logout();
      await settle(tester);

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('a path below a public path is public', (tester) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/login/help',
        loggedIn: false,
        extraRoutes: extraRoutes,
      );
      expect(find.text('screen /login/help'), findsOneWidget);
    });

    testWidgets('a URL under a public path matching another route is not', (
      tester,
    ) async {
      // `/login` has no `posts` below it: go_router matches `/:username/posts`.
      await launch(
        tester,
        link: 'lubaseriverpod://app/login/posts',
        loggedIn: false,
        extraRoutes: extraRoutes,
      );

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('screen /:username/posts'), findsNothing);
    });

    testWidgets('a path that only starts with the same letters is not', (
      tester,
    ) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/loginhelp',
        loggedIn: false,
        extraRoutes: extraRoutes,
      );
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  test('isInAppLocation accepts only paths inside the app', () {
    expect(isInAppLocation('/'), isTrue);
    expect(isInAppLocation('/home/detail?id=42'), isTrue);
    // go_router would open the path of these, ignoring scheme and host.
    expect(isInAppLocation('//evil.example/home'), isFalse);
    expect(isInAppLocation('https://evil.example/home'), isFalse);
    expect(isInAppLocation('lubaseriverpod://app/home'), isFalse);
    expect(isInAppLocation('home'), isFalse);
    expect(isInAppLocation(''), isFalse);
  });

  group('entry point', () {
    testWidgets('opening the app picks Home with a token', (tester) async {
      await launch(tester);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('opening the app picks Login without a token', (tester) async {
      await launch(tester, loggedIn: false);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('an unknown link goes to the entry point instead of an error', (
      tester,
    ) async {
      await launch(tester, link: 'lubaseriverpod://app/does-not-exist');

      expect(find.byType(HomePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('session end', () {
    testWidgets('session ending on Detail moves to Login', (tester) async {
      await launch(tester, link: 'lubaseriverpod://app/home/detail?id=1');

      await auth.logout();
      await settle(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(DetailPage), findsNothing);
    });

    testWidgets('logging in again returns to the screen opened from Home', (
      tester,
    ) async {
      await launch(tester, link: _homeLink);
      await tester.tap(find.text(S.current.home_open_detail));
      await settle(tester);

      await auth.logout(); // e.g. the refresh was rejected
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);

      Finder field(String label) => find.widgetWithText(TextFormField, label);
      await tester.enterText(field(S.current.email), 'user@example.com');
      await tester.enterText(field(S.current.password), '12345678');
      await tester.pump();
      final login = find.widgetWithText(ElevatedButton, S.current.login_button);
      await tester.ensureVisible(login);
      await tester.tap(login);
      await settle(tester);

      expect(find.byType(DetailPage), findsOneWidget);
    });

    testWidgets('logout button returns to Login with no way back', (
      tester,
    ) async {
      await launch(tester, link: _homeLink);

      await tester.tap(find.byTooltip(S.current.logout));
      await settle(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(router.canPop(), isFalse);
    });
  });

  group('detail param', () {
    String shown(String id) => S.current.detail_param(id);

    testWidgets('cold-start link shows the param, back goes to Home', (
      tester,
    ) async {
      await launch(tester, link: 'lubaseriverpod://app/home/detail?id=42');

      expect(find.byType(DetailPage), findsOneWidget);
      expect(find.text(shown('42')), findsOneWidget);

      await tester.pageBack();
      await settle(tester);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('a new link while running shows the new param', (tester) async {
      await launch(tester);

      await openLink(tester, 'lubaseriverpod://app/home/detail?id=1');
      expect(find.text(shown('1')), findsOneWidget);

      await openLink(tester, 'lubaseriverpod://app/home/detail?id=2');
      expect(find.text(shown('2')), findsOneWidget);
      expect(find.text(shown('1')), findsNothing);
    });

    testWidgets('URL-encoded param is shown decoded', (tester) async {
      await launch(
        tester,
        link: 'lubaseriverpod://app/home/detail?id=Xin%20ch%C3%A0o',
      );
      expect(find.text(shown('Xin chào')), findsOneWidget);
    });

    testWidgets('Home button opens Detail without a param', (tester) async {
      await launch(tester, link: _homeLink);

      await tester.tap(find.text(S.current.home_open_detail));
      await settle(tester);
      expect(find.text(S.current.detail_no_param), findsOneWidget);

      await tester.pageBack();
      await settle(tester);
      expect(find.byType(HomePage), findsOneWidget);
    });
  });
}
