import 'package:flutter/foundation.dart';

import '../logger/logger_helper.dart';

/// Single sink for uncaught errors (framework and async), wired in main.dart.
// shortcut: only logs (LoggerHelper in debug, device log in profile/release);
// send to Crashlytics/Sentry here once the project picks a crash service.
void reportError(Object error, StackTrace? stackTrace) {
  // Not `kReleaseMode`: profile builds would print nothing (LoggerHelper is
  // debug-only).
  if (kDebugMode) {
    LoggerHelper.error('$error', stackTrace: stackTrace);
  } else {
    debugPrint('Uncaught error: $error\n$stackTrace');
  }
}
