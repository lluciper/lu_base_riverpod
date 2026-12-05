import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharePreference> open(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SharePreference(await SharedPreferences.getInstance());
  }

  test('getString returns what setString stored, null when absent', () async {
    final prefs = await open({});
    expect(prefs.getString('key'), isNull);

    expect(await prefs.setString('key', 'value'), isTrue);

    expect(prefs.getString('key'), 'value');
  });

  // A stored value of another type (an older build, a tampered file) must read
  // as "nothing stored": SharedPreferences.getString itself throws TypeError,
  // which would stop the app before its first frame.
  test('getString returns null for a value that is not a String', () async {
    final prefs = await open({
      'int': 5,
      'bool': true,
      'double': 1.5,
      'list': ['a'],
    });

    for (final key in ['int', 'bool', 'double', 'list']) {
      expect(prefs.getString(key), isNull, reason: key);
    }
  });

  test('setString replaces a value of another type', () async {
    final prefs = await open({'key': 5});

    await prefs.setString('key', 'value');

    expect(prefs.getString('key'), 'value');
  });
}
