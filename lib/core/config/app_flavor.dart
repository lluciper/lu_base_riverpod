import 'package:flutter/services.dart';

import '../../data/services/api/api_constants.dart';

/// The environment: `ENV` in `dart_defines/<env>.json` is its [name].
enum AppFlavor {
  development(ApiConstants.devBaseUrl, androidFlavor: 'dev'),
  staging(ApiConstants.stagingBaseUrl, androidFlavor: 'stage'),
  production(ApiConstants.prodBaseUrl, androidFlavor: 'prod');

  const AppFlavor(this.baseUrl, {required this.androidFlavor});

  final String baseUrl;

  /// `productFlavors` in android/app/build.gradle.kts.
  final String androidFlavor;

  /// `ENV` from `--dart-define-from-file=dart_defines/<env>.json` (or
  /// `--dart-define=ENV=…`). An unknown value fails at startup instead of
  /// silently shipping a build that points at the wrong server; so does an
  /// Android `--flavor` ([appFlavor]; none on iOS) built with another env's
  /// file, e.g. the store app id (`prod`) talking to the dev server.
  static AppFlavor fromEnv(String env, {String? flavor = appFlavor}) {
    final selected =
        values.asNameMap()[env] ??
        (throw ArgumentError.value(
          env,
          'ENV',
          'Use development | staging | production',
        ));
    if (flavor != null && flavor != selected.androidFlavor) {
      throw ArgumentError.value(
        flavor,
        '--flavor',
        'Does not match ENV=$env (dev | stage | prod)',
      );
    }
    return selected;
  }
}
