import 'package:freezed_annotation/freezed_annotation.dart';

import '../../entities/email_entity.dart';
import '../../entities/password_entity.dart';

part 'login_state.freezed.dart';

@freezed
sealed class LoginState with _$LoginState {
  const factory LoginState({
    required EmailEntity email,
    required PasswordEntity password,
  }) = _LoginState;

  const LoginState._();

  bool get canSubmit => email.valid && password.valid;

  factory LoginState.initial() =>
      LoginState(email: EmailEntity.pure(), password: PasswordEntity.pure());
}
