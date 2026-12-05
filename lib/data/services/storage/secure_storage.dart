import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../utils/error/error_reporter.dart';

/// The Keychain/Keystore. Writes and deletes run one after another, in call
/// order, and report a failure instead of throwing. The login tokens are kept
/// by AuthSession, on top of this.
class SecureStorage {
  SecureStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// The last queued disk write or delete.
  Future<void> _lastDiskOp = Future.value();

  /// In call order: a write finishing after a later delete would leave the old
  /// token on disk when a logout comes during a save, logging the user back in
  /// on the next start.
  Future<T> _queued<T>(Future<T> Function() op) {
    final result = _lastDiskOp.then((_) => op());
    // A failed op is the caller's to handle; the next one still runs.
    _lastDiskOp = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<String?> read(String key) => _storage.read(key: key);

  /// `false` (reported) when the device storage fails.
  Future<bool> write(String key, String value) =>
      _queued(() => _storage.write(key: key, value: value)).then(
        (_) => true,
        onError: (Object e, StackTrace s) {
          reportError(e, s);
          return false;
        },
      );

  /// A failure is reported.
  Future<void> delete(List<String> keys) => _queued(
    () => Future.wait([for (final key in keys) _storage.delete(key: key)]),
  ).then((_) {}, onError: reportError);
}
