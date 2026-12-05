import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/index.dart';
import 'view/features/detail/detail_page.dart';
import 'view/features/home/home_page.dart';
import 'view/features/login/login_page.dart';

part 'app_router.g.dart';

/// Deep links (`lubaseriverpod://app/<path>`) arrive here as full URIs;
/// go_router matches only the path, so `lubaseriverpod://app/home` opens `/home`
/// (`lubaseriverpod://home` has `home` as its host: it opens `/`).
/// [refreshListenable] re-runs the login guards: when the session ends, a
/// screen that needs login moves to Login.
/// The app reads [routerProvider]; tests may build a fresh router per test,
/// with [routes] of their own.
GoRouter createAppRouter({
  Listenable? refreshListenable,
  List<RouteBase>? routes,
}) => GoRouter(
  routes: routes ?? $appRoutes,
  refreshListenable: refreshListenable,
  redirect: _loginGuard,
  // Unknown deep link or location: back to the entry point, which picks the
  // first screen.
  onException: (_, _, router) => router.go(const SplashRoute().location),
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter(
    refreshListenable: ref.watch(repositoryProvider).auth.sessionEnded,
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Whether [location] is a path inside this app (`/home/detail?id=42`): check
/// any location from outside (a URL param, a push payload) before opening it.
/// A full URL or `//host/…` is not one, though go_router would open its path.
bool isInAppLocation(String location) =>
    location.startsWith('/') && !location.startsWith('//');

/// Route paths open without login (`const XRoute().location`), each with the
/// routes below it: list a public route with a path param
/// (`/reset-password/:token`) as `/reset-password`. `/` (the entry point) is
/// public on its own, not the routes below it.
final _publicPaths = [const LoginRoute().location];

/// The login guard of every route, routes added later included: without a
/// stored token the user goes to Login, which continues to the requested
/// screen afterwards. A screen open without login goes in [_publicPaths].
/// Public paths answer synchronously, so LoginRoute's redirect still runs
/// inside the notification of a login, before the new token is saved.
FutureOr<String?> _loginGuard(BuildContext context, GoRouterState state) {
  // The matched route's pattern, not the URL: `/login/posts` may match a
  // route `/:username/posts` that needs login.
  final path = state.fullPath ?? '';
  if (path == const SplashRoute().location ||
      _publicPaths.any((p) => path == p || path.startsWith('$p/'))) {
    return null;
  }
  return _isLoggedIn(context).then(
    (loggedIn) =>
        loggedIn ? null : LoginRoute(from: _inAppLocation(state.uri)).location,
  );
}

/// Path and query only: deep links arrive with the app's scheme and host.
String _inAppLocation(Uri uri) =>
    Uri(path: uri.path, query: uri.hasQuery ? uri.query : null).toString();

Future<bool> _isLoggedIn(BuildContext context) => ProviderScope.containerOf(
  context,
  listen: false,
).read(repositoryProvider).auth.isLoggedIn();

/// Entry point: picks the first screen (the native splash shows meanwhile).
@TypedGoRoute<SplashRoute>(path: '/')
class SplashRoute extends GoRouteData with $SplashRoute {
  const SplashRoute();

  @override
  Future<String?> redirect(BuildContext context, GoRouterState state) async =>
      await _isLoggedIn(context)
      ? const HomeRoute().location
      : const LoginRoute().location;
}

/// Top level, not nested under `/`: the entry redirect would otherwise also
/// run for `/login` and loop.
@TypedGoRoute<LoginRoute>(path: '/login')
class LoginRoute extends GoRouteData with $LoginRoute {
  const LoginRoute({this.from});

  /// Where to continue after login: the screen the login guard sent the user
  /// away from (e.g. a deep link).
  final String? from;

  /// [from] comes from a URL: only an in-app path is followed, otherwise Home.
  String get _next {
    final from = this.from;
    return from != null && isInAppLocation(from)
        ? from
        : const HomeRoute().location;
  }

  /// No Login while a token is stored, deep link and [from] included.
  /// A login re-runs this guard (it ends the previous session) before saving
  /// the new token, so LoginPage still continues to [from] afterwards.
  @override
  Future<String?> redirect(BuildContext context, GoRouterState state) async =>
      await _isLoggedIn(context) ? const HomeRoute().location : null;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      LoginPage(next: _next);
}

@TypedGoRoute<HomeRoute>(
  path: '/home',
  routes: [TypedGoRoute<DetailRoute>(path: 'detail')],
)
class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const HomePage();
}

/// Nested under Home: back goes to Home.
/// Fields that are not in the path become query params:
/// `lubaseriverpod://app/home/detail?id=42` → `DetailRoute(id: '42')`.
class DetailRoute extends GoRouteData with $DetailRoute {
  const DetailRoute({this.id});
  final String? id;

  @override
  Widget build(BuildContext context, GoRouterState state) => DetailPage(id: id);
}
