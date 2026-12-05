import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/utils/index.dart';

StackTrace _stackOfDepth(int depth) =>
    depth == 0 ? StackTrace.current : _stackOfDepth(depth - 1);

void main() {
  /// The frame lines LoggerHelper.error prints (debug console output).
  List<String> framesPrinted(void Function() log) {
    final lines = <String>[];
    LoggerHelper.enabled = true;
    addTearDown(() => LoggerHelper.enabled = false);
    runZoned(
      log,
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => lines.add(line),
      ),
    );
    return lines.where((l) => RegExp(r'#\d+ ').hasMatch(l)).toList();
  }

  test('an error is printed with its whole stack trace', () {
    final stack = _stackOfDepth(12);
    final frames = '$stack'.split('\n').where((l) => l.isNotEmpty);

    final printed = framesPrinted(
      () => LoggerHelper.error('boom', stackTrace: stack),
    );

    expect(printed, hasLength(frames.length));
  });

  // e.g. LoggerInterceptor's error line.
  test('a log line without a stack trace prints no frames', () {
    expect(framesPrinted(() => LoggerHelper.error('╚════')), isEmpty);
  });
}
