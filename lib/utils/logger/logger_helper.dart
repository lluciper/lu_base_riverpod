import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class LoggerHelper {
  const LoggerHelper._();

  /// Debug builds only: logs carry request data (release errors go through
  /// reportError). Tests turn it off in `test/flutter_test_config.dart`, so a
  /// failing test is not buried under page logs.
  static bool enabled = kDebugMode;

  static Logger loggerInfo = Logger(
    level: Level.info,
    printer: PrettyPrinter(
      methodCount: 0,
      printEmojis: false,
      colors: true,
      noBoxingByDefault: true,
    ),
  );
  static Logger loggerError = Logger(
    level: Level.error,
    // The whole stack of the error; none for a plain line (see [error]).
    printer: PrettyPrinter(
      methodCount: null,
      printEmojis: false,
      colors: true,
      noBoxingByDefault: true,
    ),
  );

  static void info(Object? message) {
    if (enabled) {
      loggerInfo.i('[INFO]    :$message');
    }
  }

  static void error(Object? message, {StackTrace? stackTrace}) {
    if (enabled) {
      // Not the logger's own StackTrace.current: that is where it was called
      // (this file), not where the error happened.
      loggerError.e(
        '[ERROR]   :$message',
        stackTrace: stackTrace ?? StackTrace.empty,
      );
    }
  }
}
