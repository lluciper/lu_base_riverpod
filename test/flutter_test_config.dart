import 'dart:async';

import 'package:lubaseriverpod/core/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';
import 'package:lubaseriverpod/utils/index.dart';

/// Runs around every test file: app logs off, so `flutter test` prints only
/// what matters — the failures (read by people and by Claude). `S.current` is
/// the app's default language (a test that switches the language switches it
/// back).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LoggerHelper.enabled = false;
  await S.load(SupportLocale.defaultLocale);
  await testMain();
}
