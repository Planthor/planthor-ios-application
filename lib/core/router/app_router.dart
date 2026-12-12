import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:planthor_ios_application/core/router/app_routes.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/auth_token.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';
import 'package:planthor_ios_application/features/auth/presentation/account_deleted_screen.dart';
import 'package:planthor_ios_application/features/auth/presentation/sign_in_screen.dart';
import 'package:planthor_ios_application/features/auth/presentation/profile_screen.dart';
import 'package:planthor_ios_application/features/navigation/presentation/main_scaffold.dart';
import 'package:planthor_ios_application/features/plans/domain/entities/personal_plan.dart';
import 'package:planthor_ios_application/features/plans/presentation/screens/plan_details_screen.dart';
import 'package:planthor_ios_application/features/plans/presentation/screens/plan_form_screen.dart';
import 'package:planthor_ios_application/features/plans/presentation/screens/plans_screen.dart';
import 'package:planthor_ios_application/features/plant_discovery/presentation/discovery_screen.dart';

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    final sub = ref.listen(authProvider, (_, _) => notifyListeners());
    ref.onDispose(sub.close);
    ref.onDispose(dispose);
  }
}

/// Resolves the auth-based redirect for [location], or null to stay.
String? _authRedirect(AsyncValue<AuthToken?> authState, String location) {
  if (authState.isLoading) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final isAuth = authState.value != null;
  final onAuthStack = location.startsWith(AppRoutes.signIn);

  if (!isAuth && !onAuthStack) return AppRoutes.signIn;
  if (isAuth && (onAuthStack || location == AppRoutes.splash)) {
    return AppRoutes.home;
  }
  return null;
}

PersonalPlan? _planFromExtra(GoRouterState state) {
  final extra = state.extra;
  return extra is PersonalPlan ? extra : null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthRefreshNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,
    redirect: (context, state) =>
        _authRedirect(ref.read(authProvider), state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const _SplashScreen()),
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: AppRoutes.accountDeleted,
        builder: (_, _) => const AccountDeletedScreen(),
      ),
      ShellRoute(
        builder: (context, _, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const DiscoveryScreen(),
          ),
          GoRoute(
            path: AppRoutes.plans,
            builder: (_, _) => const PlansScreen(),
          ),
          GoRoute(
            path: AppRoutes.planNew,
            builder: (_, _) => const PlanFormScreen(),
          ),
          GoRoute(
            path: AppRoutes.planEdit,
            builder: (_, state) => PlanFormScreen(plan: _planFromExtra(state)),
          ),
          GoRoute(
            path: AppRoutes.planDetails,
            builder: (_, state) =>
                PlanDetailsScreen(plan: _planFromExtra(state)),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
