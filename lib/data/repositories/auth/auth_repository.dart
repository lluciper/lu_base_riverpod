import 'package:flutter/foundation.dart';

import '../../../utils/error/error_reporter.dart';
import '../../models/auth/login_request_model.dart';
import '../../models/auth/login_response_model.dart';
import '../../services/services.dart';

/// Login, logout and whether the user is logged in; the session rules are
/// AuthSession's.
class AuthRepository {
  AuthRepository(this._services);

  final Services _services;

  Future<LoginResponseModel> login(LoginRequestModel loginRequest) async {
    final response = await requestLogin(loginRequest);
    await startSession(response);
    return response;
  }

  /// Every way of logging in (password, OTP, social, sign-up that logs in)
  /// ends with this once its API call succeeds: it ends what is left of the
  /// previous session (see AuthSession.start).
  @protected
  Future<void> startSession(LoginResponseModel tokens) =>
      _services.session.start(tokens);

  /// Whether an access token is stored. It may be expired: DioInterceptor
  /// refreshes it on the first 401.
  Future<bool> isLoggedIn() async {
    try {
      return (await _services.session.accessToken)?.isNotEmpty ?? false;
    } catch (e, s) {
      // Unreadable storage: ask to log in again. A throwing login guard would
      // loop forever through the router's onException.
      reportError(e, s);
      return false;
    }
  }

  Future<void> logout() => _services.session.end();

  /// The login API call; [DemoAuthRepository] replaces it in development.
  @protected
  Future<LoginResponseModel> requestLogin(LoginRequestModel loginRequest) =>
      _services.dio.login(loginRequest);

  /// Fires when the session ends: [logout], [startSession], or DioInterceptor
  /// after a rejected refresh / forceLogout.
  Listenable get sessionEnded => _services.session.ended;
}
