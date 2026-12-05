import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/app.dart';
import 'package:lubaseriverpod/app_router.dart';
import 'package:lubaseriverpod/core/index.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';
import 'package:lubaseriverpod/resources/resources.dart';
import 'package:lubaseriverpod/view/features/home/home_page.dart';
import 'package:lubaseriverpod/view/features/login/login_page.dart';

import 'helpers/fakes.dart';

/// The composition root (router, translations, theme) as `main.dart` runs it.
void main() {
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    required bool loggedIn,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(
            FakeRepository(auth: FakeAuthRepository(loggedIn: loggedIn)),
          ),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(App)));
  }

  // Through routerProvider, which wires the session end to the router.
  testWidgets('the session ending moves to Login, no way back', (tester) async {
    final container = await pumpApp(tester, loggedIn: true);
    expect(find.byType(HomePage), findsOneWidget);

    // e.g. the interceptor clearing tokens after a rejected refresh
    await container.read(repositoryProvider).auth.logout();
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(container.read(routerProvider).canPop(), isFalse);
  });

  testWidgets('the app opens in the default language; switching re-translates '
      'it', (tester) async {
    addTearDown(() => S.load(SupportLocale.defaultLocale));
    final container = await pumpApp(tester, loggedIn: true);
    expect(
      Localizations.localeOf(tester.element(find.byType(HomePage))),
      SupportLocale.defaultLocale,
    );

    for (final (locale, title) in [
      (SupportLocale.en, 'Home'),
      (SupportLocale.vn, 'Trang chủ'),
    ]) {
      container.read(localeProvider.notifier).setLocale(locale);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: '$locale');
    }
  });

  testWidgets('switching the theme changes the brightness', (tester) async {
    final container = await pumpApp(tester, loggedIn: true);

    container.read(themeProvider.notifier).setBrightness(Brightness.dark);
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(HomePage))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('Material widgets use the brand colors, light and dark', (
    tester,
  ) async {
    final container = await pumpApp(tester, loggedIn: true);

    for (final brightness in Brightness.values) {
      container.read(themeProvider.notifier).setBrightness(brightness);
      await tester.pumpAndSettle();
      final colors = tester.element(find.byType(HomePage)).colors;
      final appBar = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppBar),
              matching: find.byType(Material),
            )
            .first,
      );
      final buttonLabel = find.descendant(
        of: find.widgetWithText(ElevatedButton, S.current.home_open_detail),
        matching: find.byType(Text),
      );

      expect(appBar.color, colors.background, reason: '$brightness');
      expect(
        DefaultTextStyle.of(tester.element(buttonLabel)).style.color,
        colors.primary,
        reason: '$brightness',
      );
    }
  });
}
