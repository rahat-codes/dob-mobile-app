import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/shell/presentation/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final refresh = _AuthRefreshListenable(auth.authChanges);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final isAuthRoute = {'/sign-in', '/sign-up', '/reset-password'}.contains(state.matchedLocation);
      if (!auth.isSignedIn && !isAuthRoute) return '/sign-in';
      if (auth.isSignedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/sign-in', builder: (context, state) => const AuthScreen(mode: AuthScreenMode.signIn)),
      GoRoute(path: '/sign-up', builder: (context, state) => const AuthScreen(mode: AuthScreenMode.signUp)),
      GoRoute(path: '/reset-password', builder: (context, state) => const AuthScreen(mode: AuthScreenMode.resetPassword)),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          for (final path in const ['home', 'meetings', 'attend', 'ranking', 'profile'])
            StatefulShellBranch(routes: [GoRoute(path: '/$path', pageBuilder: (context, state) => NoTransitionPage<void>(key: state.pageKey, child: AppShell.destination(path: path)))]),
        ],
      ),
    ],
  );
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Stream<void> authChanges) {
    _subscription = authChanges.listen((_) => notifyListeners());
  }

  late final StreamSubscription<void> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
