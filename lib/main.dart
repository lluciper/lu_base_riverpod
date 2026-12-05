import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/index.dart';
import 'utils/index.dart';

/// From `--dart-define-from-file=dart_defines/<env>.json` (see .vscode/launch.json).
/// Debug and profile runs default to development. A release build without it
/// fails at startup instead of shipping the dev server and its fake login.
const _env = String.fromEnvironment(
  'ENV',
  defaultValue: kReleaseMode ? '' : 'development',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details); // console output / red screen in debug
    if (kReleaseMode) reportError(details.exception, details.stack);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stackTrace) {
    reportError(error, stackTrace);
    return true;
  };

  final ProviderContainer container;
  try {
    container = await Dependence.initDependence(AppFlavor.fromEnv(_env));
  } catch (e, s) {
    // Otherwise the app hangs on the native splash. The framework's error
    // screen (the message in debug, a plain grey box in release) reads no
    // provider.
    reportError(e, s);
    // ignore: riverpod_lint/missing_provider_scope
    runApp(ErrorWidget.builder(FlutterErrorDetails(exception: e, stack: s)));
    return;
  }
  runApp(UncontrolledProviderScope(container: container, child: const App()));
}
