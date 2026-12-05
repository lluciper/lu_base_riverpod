import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/core/index.dart';

void main() {
  group('localeProvider', () {
    test('defaults to SupportLocale.defaultLocale, switches to any supported '
        'locale', () {
      final container = ProviderContainer.test();
      expect(container.read(localeProvider), SupportLocale.defaultLocale);
      expect(SupportLocale.support, contains(SupportLocale.defaultLocale));

      for (final locale in SupportLocale.support) {
        container.read(localeProvider.notifier).setLocale(locale);
        expect(container.read(localeProvider), locale);
      }
    });

    test('ignores unsupported locales', () {
      final container = ProviderContainer.test();
      container.read(localeProvider.notifier).setLocale(const Locale('ja'));
      expect(container.read(localeProvider), SupportLocale.defaultLocale);
    });
  });

  test('themeProvider defaults to light and can switch', () {
    final container = ProviderContainer.test();
    expect(container.read(themeProvider), Brightness.light);

    container.read(themeProvider.notifier).setBrightness(Brightness.dark);
    expect(container.read(themeProvider), Brightness.dark);
  });
}
