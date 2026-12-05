import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/index.dart';
import '../../../resources/generated/assets.gen.dart';
import 'login_state.dart';
import 'login_view_model.dart';
import 'widgets/login_panel.dart';

final _provider = NotifierProvider.autoDispose<LoginViewModel, LoginState>(
  LoginViewModel.new,
);

class LoginPage extends BasePage {
  const LoginPage({required this.next, super.key});

  /// The location to open after login, already validated (see LoginRoute).
  final String next;

  @override
  BasePageState<LoginPage, LoginViewModel> createState() => _LoginPageState();
}

class _LoginPageState extends BasePageState<LoginPage, LoginViewModel> {
  @override
  ViewModelProvider<LoginViewModel, LoginState> get provider => _provider;

  @override
  Widget buildBody(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(height: 64),
          Assets.imageFlutter.image(),
          const SizedBox(height: 16),
          LoginPanel(provider: _provider, onPressLogin: onPressLogin),
        ],
      ),
    ),
  );

  void onPressLogin() => run(
    viewModel.onPressLogin(),
    loading: true,
    onSuccess: (_) => context.go(widget.next),
  );
}
