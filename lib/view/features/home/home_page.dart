import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app_router.dart';
import '../../../core/index.dart';
import '../../../resources/generated/l10n.dart';
import 'home_view_model.dart';

final _provider = NotifierProvider.autoDispose<HomeViewModel, void>(
  HomeViewModel.new,
);

class HomePage extends BasePage {
  const HomePage({super.key});

  @override
  BasePageState<HomePage, HomeViewModel> createState() => _HomePageState();
}

class _HomePageState extends BasePageState<HomePage, HomeViewModel> {
  @override
  ViewModelProvider<HomeViewModel, void> get provider => _provider;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) => AppBar(
    title: Text(S.current.home_title),
    actions: [
      IconButton(
        icon: const Icon(Icons.logout),
        tooltip: S.current.logout,
        onPressed: () => run(viewModel.logout()),
      ),
    ],
  );

  @override
  Widget buildBody(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(S.current.welcome, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton(
          // go, not push: the URL then names Detail, so a session ending
          // there returns to it after login. Back still goes to Home.
          onPressed: () => const DetailRoute().go(context),
          child: Text(S.current.home_open_detail),
        ),
      ],
    ),
  );
}
