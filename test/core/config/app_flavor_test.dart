import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/core/index.dart';

void main() {
  test('ENV selects the flavor', () {
    expect(AppFlavor.fromEnv('development'), AppFlavor.development);
    expect(AppFlavor.fromEnv('staging'), AppFlavor.staging);
    expect(AppFlavor.fromEnv('production'), AppFlavor.production);
  });

  test('an unknown ENV fails instead of falling back to a server', () {
    expect(() => AppFlavor.fromEnv('prod'), throwsArgumentError);
    expect(() => AppFlavor.fromEnv(''), throwsArgumentError); // release, no ENV
  });

  test('the Android --flavor must match ENV', () {
    expect(
      AppFlavor.fromEnv('development', flavor: 'dev'),
      AppFlavor.development,
    );
    expect(AppFlavor.fromEnv('staging', flavor: 'stage'), AppFlavor.staging);
    expect(
      AppFlavor.fromEnv('production', flavor: 'prod'),
      AppFlavor.production,
    );
    // e.g. --flavor prod with develop.json: the store app id on the dev server
    expect(
      () => AppFlavor.fromEnv('development', flavor: 'prod'),
      throwsArgumentError,
    );
    expect(
      () => AppFlavor.fromEnv('production', flavor: 'dev'),
      throwsArgumentError,
    );
    expect(
      () => AppFlavor.fromEnv('production', flavor: 'qa'),
      throwsArgumentError,
    );
  });

  test('no --flavor (iOS) checks ENV only', () {
    expect(AppFlavor.fromEnv('production', flavor: null), AppFlavor.production);
  });
}
