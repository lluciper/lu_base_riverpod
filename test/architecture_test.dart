import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CLAUDE.md § Quy tắc phụ thuộc, checked on every import/export in `lib/`
/// (generated files aside). main.dart, app.dart, app_router.dart are the
/// composition root: they may import anything.
void main() {
  const package = 'package:lubaseriverpod/';
  const allowed = {
    'resources': {'resources'},
    'utils': {'utils', 'resources'},
    'data': {'data', 'utils'},
    'core': {'core', 'data', 'utils', 'resources'},
    'view': {'view', 'core', 'utils', 'resources', 'app_router.dart'},
  };
  final generated = RegExp(r'\.(g|freezed)\.dart$|^resources/generated/');
  const root = {'main.dart', 'app.dart', 'app_router.dart'};
  // The whole directive, so a conditional import's every URI is checked too.
  final directive = RegExp(r'^(?:import|export|part)\b[^;]*;', multiLine: true);
  final quoted = RegExp(r"""['"]([^'"]+)['"]""");
  final feature = RegExp(r'^view/features/([^/]+)/');
  final lib = Directory('lib').absolute.uri;

  test('lib/ imports follow the layer rules', () {
    final errors = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      final from = file.absolute.uri.path.substring(lib.path.length);
      final layer = from.split('/').first;
      if (!from.endsWith('.dart') || generated.hasMatch(from)) continue;
      if (root.contains(from)) continue; // composition root
      if (!allowed.containsKey(layer)) {
        errors.add(
          '$from: not in a known layer — move it into one, or add its folder '
          'to `allowed` here and to CLAUDE.md § Quy tắc phụ thuộc.',
        );
        continue;
      }
      final uris = [
        for (final d in directive.allMatches(
          File(file.path).readAsStringSync(),
        ))
          for (final q in quoted.allMatches(d[0]!)) q[1]!,
      ];
      for (final uri in uris) {
        if (uri.startsWith('dart:')) continue;
        if (uri.startsWith('package:') && !uri.startsWith(package)) continue;
        final to = uri.startsWith(package)
            ? uri.substring(package.length)
            : file.absolute.uri.resolve(uri).path.substring(lib.path.length);
        final target = to.split('/').first;
        final fromFeature = feature.firstMatch(from)?[1];
        final toFeature = feature.firstMatch(to)?[1];
        if (layer == 'view' && target == 'data') {
          if (!RegExp(r'_(view_model|state)\.dart$').hasMatch(from)) {
            errors.add(
              '$from → $to: pages and widgets reach data/ only through their '
              'ViewModel — move the call or type into the *_view_model.dart.',
            );
          }
        } else if (!allowed[layer]!.contains(target)) {
          errors.add(
            '$from → $to: $layer/ may import only ${allowed[layer]} — move '
            'the shared code down to a layer $layer/ may import, or wire it in '
            'main.dart / app.dart / app_router.dart.',
          );
        } else if (fromFeature != null &&
            toFeature != null &&
            fromFeature != toFeature) {
          errors.add(
            '$from → $to: features do not import each other — move what both '
            'use to view/widgets/ or view/entities/.',
          );
        }
      }
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  });
}
