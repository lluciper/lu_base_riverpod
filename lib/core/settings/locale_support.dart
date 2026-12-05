import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../resources/generated/l10n.dart';

final localeProvider = NotifierProvider<LocaleProvider, Locale>(
  LocaleProvider.new,
);

class LocaleProvider extends Notifier<Locale> {
  @override
  Locale build() => SupportLocale.defaultLocale;

  void setLocale(Locale locale) {
    if (!SupportLocale.support.contains(locale)) {
      return;
    }
    state = locale;
  }
}

class SupportLocale {
  static const Locale en = Locale('en');
  static const Locale vn = Locale('vi');

  /// The language the app opens in — the one line to change for another
  /// default (base tests compare with it). / Ngôn ngữ khi mở app.
  static const Locale defaultLocale = en;

  /// The ARB files are the single source: adding `intl_xx.arb` adds a locale.
  static List<Locale> get support => S.delegate.supportedLocales;
}
