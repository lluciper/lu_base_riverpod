import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/index.dart';
import '../../../../resources/generated/l10n.dart';
import '../login_state.dart';
import '../login_view_model.dart';

class LoginPanel extends StatelessWidget {
  const LoginPanel({
    required this.provider,
    required this.onPressLogin,
    super.key,
  });

  final ViewModelProvider<LoginViewModel, LoginState> provider;
  final Function() onPressLogin;

  // AutofillGroup: the system offers saved credentials and, once Login is
  // left after a login, offers to save them.
  @override
  Widget build(BuildContext context) => AutofillGroup(
    child: Column(
      children: [
        Consumer(
          builder: (context, ref, child) => TextFormField(
            decoration: InputDecoration(
              labelText: S.current.email,
              hintText: S.current.enter_email,
              errorText: provider.listen(
                ref,
                (value) => value.email.errorText(),
              ),
            ),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next, // on to the password
            onChanged: provider.viewModel(ref).onEmailChanged,
          ),
        ),
        const SizedBox(height: 8),
        Consumer(
          builder: (context, ref, child) => TextFormField(
            decoration: InputDecoration(
              labelText: S.current.password,
              hintText: S.current.enter_password,
              errorText: provider.listen(
                ref,
                (value) => value.password.errorText(),
              ),
            ),
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onChanged: provider.viewModel(ref).onPasswordChanged,
            // The keyboard's done key: the same as the button.
            onFieldSubmitted: (_) {
              if (ref.read(provider).canSubmit) onPressLogin();
            },
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: Consumer(
            builder: (context, ref, child) => ElevatedButton(
              onPressed: provider.listen(ref, (value) => value.canSubmit)
                  ? onPressLogin
                  : null,
              child: Text(S.current.login_button),
            ),
          ),
        ),
      ],
    ),
  );
}
