import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/index.dart';
import '../index.dart';

/// Composition root: builds the services once and hands them to Riverpod.
class Dependence {
  static Future<ProviderContainer> initDependence(AppFlavor appFlavor) async {
    final sharedPreference = SharePreference(
      await SharedPreferences.getInstance(),
    );

    // iOS: readable while the device is locked (push, background fetch, a 401
    // right after locking), or a failed read would end the session.
    // Tokens saved at the old default level stay readable and move to this
    // one on their next save (flutter_secure_storage_darwin 0.4).
    final session = AuthSession(
      SecureStorage(
        const FlutterSecureStorage(
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        ),
      ),
    );

    // iOS keeps Keychain items after uninstall, so a reinstall would start
    // "logged in" with stale tokens. Preferences are wiped on uninstall: use
    // them to detect the first launch of this install.
    if (sharedPreference.getString(LocalStorageKey.installed) == null) {
      await session.end();
      await sharedPreference.setString(LocalStorageKey.installed, '1');
    }

    // Dio defaults kept: any 2xx succeeds; each timeout keeps its own type
    // (after a receiveTimeout the server may have the request: never resend
    // a POST on it).
    final dio = Dio(
      BaseOptions(
        baseUrl: appFlavor.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    dio.interceptors.addAll([
      DioInterceptor(dio, session),
      // Debug only (bodies and headers: DevTools → Network). Dio's own
      // LogInterceptor would print bodies and tokens, in release builds too.
      if (kDebugMode) LoggerInterceptor(),
    ]);

    return ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(
          Repository(
            Services(DioClient(dio), sharedPreference, session),
            // shortcut: the dev API has no login endpoint yet, so development
            // logs in with fake tokens; set false once it does.
            demoLogin: appFlavor == AppFlavor.development,
          ),
        ),
      ],
    );
  }
}
