import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:planthor_ios_application/core/router/app_routes.dart';
import 'package:planthor_ios_application/core/theme/app_colors.dart';
import 'package:planthor_ios_application/core/utils/jwt_utils.dart';
import 'package:planthor_ios_application/core/widgets/planthor_app_bar.dart';
import 'package:planthor_ios_application/core/widgets/planthor_bottom_nav.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/auth_token.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';
import 'package:planthor_ios_application/features/plans/presentation/providers/personal_plans_provider.dart';

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  static const _tabRoutes = [
    AppRoutes.home,
    AppRoutes.plans,
    AppRoutes.settings,
  ];

  bool _welcomeShown = false;

  int _indexFromLocation(String location) {
    if (location.startsWith(AppRoutes.plans)) return 1;
    if (location.startsWith(AppRoutes.settings)) return 2;
    return 0;
  }

  void _onTabTap(int newIndex) {
    context.go(_tabRoutes[newIndex]);
  }

  String _resolveDisplayName(AuthToken token) {
    try {
      final claims = decodeJwtPayload(token.accessToken);
      return claims['name'] as String? ??
          claims['preferred_username'] as String? ??
          'User';
    } catch (_) {
      return 'User';
    }
  }

  String? _resolveAvatarUrl(AuthToken? token) {
    if (token == null) return null;
    try {
      return decodeJwtPayload(token.accessToken)['avatarUrl'] as String?;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthToken?>>(authProvider, (prev, next) {
      if (prev?.value == null && next.value != null && !_welcomeShown) {
        _welcomeShown = true;
        final name = _resolveDisplayName(next.value!);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.brandDark,
                content: Text(
                  'Welcome, $name!',
                  style: const TextStyle(color: Colors.white),
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          }
        });
      }
    });

    // Eagerly watch to trigger MemberSessionFilter JIT provisioning on first load.
    ref.watch(personalPlansProvider);

    final location = GoRouterState.of(context).matchedLocation;
    final selectedIndex = _indexFromLocation(location);
    final isNestedPlanRoute = location.startsWith('${AppRoutes.plans}/');
    final isPlanDetails =
        RegExp(r'^/plans/[^/]+$').hasMatch(location) &&
        location != AppRoutes.planNew;
    final avatarUrl = _resolveAvatarUrl(ref.watch(authProvider).value);

    return Scaffold(
      appBar: PlanthorAppBar(
        showBack: isNestedPlanRoute,
        onBack: isNestedPlanRoute ? () => context.go(AppRoutes.plans) : null,
        onRefreshTap: isPlanDetails
            ? () => ref.invalidate(personalPlansProvider)
            : null,
        onProfileTap: () => context.go(AppRoutes.settings),
        avatarUrl: avatarUrl,
      ),
      body: widget.child,
      bottomNavigationBar: PlanthorBottomNav(
        currentIndex: selectedIndex,
        onTap: _onTabTap,
      ),
    );
  }
}
