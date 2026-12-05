import 'package:freezed_annotation/freezed_annotation.dart';

import '../../resources/generated/l10n.dart';

part 'email_entity.freezed.dart';

@freezed
sealed class EmailEntity with _$EmailEntity {
  const factory EmailEntity(String? value) = _EmailEntity;

  const EmailEntity._();

  /// Trimmed (a pasted or autofilled email often ends in a space), so the
  /// value checked is the value sent. Passwords are never trimmed.
  factory EmailEntity.create(String value) => EmailEntity(value.trim());

  factory EmailEntity.pure() => const EmailEntity(null);

  bool get valid => _isEmail();

  String? errorText() {
    if (_isEmail()) {
      return null;
    } else if (value == null) {
      return null;
    } else if (value?.isEmpty ?? false) {
      return S.current.email_required;
    } else {
      return S.current.email_invalid;
    }
  }

  static final _email = RegExp(
    r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$',
  );

  bool _isEmail() => _email.hasMatch(value ?? '');
}
