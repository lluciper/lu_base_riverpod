import 'package:shared_preferences/shared_preferences.dart';

class SharePreference {
  SharePreference(this._preferences);

  final SharedPreferences _preferences;

  /// `null` also for a value of another type (an older build, a tampered
  /// file): `SharedPreferences.getString` would throw, before the first frame.
  /// Cả giá trị khác kiểu cũng trả `null`.
  String? getString(String key) => switch (_preferences.get(key)) {
    final String value => value,
    _ => null,
  };

  Future<bool> setString(String key, String value) =>
      _preferences.setString(key, value);
}
