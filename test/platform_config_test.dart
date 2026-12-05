import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/core/index.dart';

/// Native settings that no Dart test would notice when they go missing.
/// Change the scheme here too when `/project-setup` renames it.
void main() {
  final androidManifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();

  test('Android release builds may use the network', () {
    // Flutter's template only adds INTERNET to the debug/profile manifests.
    expect(androidManifest, contains('android.permission.INTERNET'));
  });

  test('Android backup is off (secure storage keys cannot be restored)', () {
    expect(androidManifest, contains('android:allowBackup="false"'));
  });

  test('the deep link scheme is declared on Android and iOS', () {
    expect(androidManifest, contains('android:scheme="lubaseriverpod"'));
    expect(
      infoPlist,
      matches(
        RegExp(
          r'CFBundleURLSchemes</key>\s*<array>\s*<string>lubaseriverpod</string>',
        ),
      ),
    );
  });

  test('iOS declares the languages of the ARB files', () {
    // Without CFBundleLocalizations iOS and the App Store see English only.
    final arb = Directory('lib/resources/l10n')
        .listSync()
        .map((f) => RegExp(r'intl_(\w+)\.arb$').firstMatch(f.path)?[1])
        .nonNulls
        .map((code) => code.replaceAll('_', '-')); // pt_BR → pt-BR
    final declared = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(infoPlist)?[1];

    expect(
      RegExp(
        '<string>(.+?)</string>',
      ).allMatches(declared ?? '').map((m) => m[1]),
      unorderedEquals(arb),
    );
  });

  test('every ARB file translates every key of intl_en.arb', () {
    // A missing key falls back to English without any error.
    Set<String> keysOf(File arb) =>
        (jsonDecode(arb.readAsStringSync()) as Map<String, dynamic>).keys
            .where((k) => !k.startsWith('@'))
            .toSet();
    final english = keysOf(File('lib/resources/l10n/intl_en.arb'));

    // Only .arb: Finder adds .DS_Store next to them.
    for (final arb in Directory(
      'lib/resources/l10n',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.arb'))) {
      expect(keysOf(arb), english, reason: arb.path);
    }
  });

  test('every launch configuration has a valid ENV and its own flavor', () {
    final launch =
        jsonDecode(File('.vscode/launch.json').readAsStringSync())
            as Map<String, dynamic>;
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    for (final config
        in (launch['configurations'] as List).cast<Map<String, dynamic>>()) {
      final name = config['name'] as String;
      final args = (config['args'] as List).cast<String>();
      final defines = args
          .firstWhere((a) => a.startsWith('--dart-define-from-file='))
          .split('=')
          .last;
      final env =
          (jsonDecode(File(defines).readAsStringSync()) as Map)['ENV']
              as String;
      final flavor = args
          .where((a) => a.startsWith('--flavor='))
          .map((a) => a.split('=').last)
          .firstOrNull;
      // The same check the app runs at startup: --flavor goes with its file.
      expect(
        () => AppFlavor.fromEnv(env, flavor: flavor),
        returnsNormally,
        reason: name,
      );
      if (flavor != null) {
        expect(gradle, contains('create("$flavor")'), reason: name);
      }
    }
  });
}
