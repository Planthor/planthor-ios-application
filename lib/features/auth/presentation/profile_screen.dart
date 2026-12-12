import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:planthor_ios_application/core/theme/app_colors.dart';
import 'package:planthor_ios_application/core/utils/jwt_utils.dart';
import 'package:planthor_ios_application/features/auth/presentation/personal_information_screen.dart';
import 'package:planthor_ios_application/features/auth/presentation/privacy_security_screen.dart';
import 'package:planthor_ios_application/features/auth/presentation/utils/member_display.dart';
import 'package:planthor_ios_application/features/auth/presentation/widgets/settings_widgets.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/member_profile_provider.dart';
import 'package:planthor_ios_application/features/connect_apps/presentation/connect_apps_screen.dart';
import 'package:planthor_ios_application/features/connect_apps/providers/strava_connection_provider.dart';

/// Profile screen matching the Stitch "Profile - Updated Nav" design.
///
/// Sections:
///  1. Profile header (avatar + name + member since)
///  2. Performance stats bento grid (3 metric cards)
///  3. Settings (Personal Information, Connect to apps)
///  4. Units (km / miles radio)
///  5. Preferences (push notifications toggle, privacy & security)
///  6. Sign out button
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notificationsEnabled = true;
  bool _kmSelected = true;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Profile header ──
            _ProfileHeader(),
            const SizedBox(height: 24),

            // ── 2. Stats bento grid ──
            _StatsGrid(),
            const SizedBox(height: 24),

            // ── 3. Settings section ──
            const SettingsSectionLabel(label: 'SETTINGS'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.person_outline,
                  title: 'Personal Information',
                  subtitle: 'Name, Email, Password',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PersonalInformationScreen(),
                    ),
                  ),
                ),
                _ConnectToAppsRow(),
              ],
            ),
            const SizedBox(height: 24),

            // ── 4. Units section ──
            const SettingsSectionLabel(label: 'UNITS'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                _RadioRow(
                  title: 'Kilometers',
                  subtitle: 'Default distance unit',
                  selected: _kmSelected,
                  onTap: () => setState(() => _kmSelected = true),
                ),
                _RadioRow(
                  title: 'Miles',
                  subtitle: 'Default distance unit',
                  selected: !_kmSelected,
                  onTap: () => setState(() => _kmSelected = false),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── 5. Preferences section ──
            const SettingsSectionLabel(label: 'PREFERENCES'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                SettingsToggleRow(
                  icon: Icons.notifications_active_outlined,
                  title: 'Push Notifications',
                  subtitle: 'Workout reminders, goals',
                  value: _notificationsEnabled,
                  onChanged: (v) => setState(() => _notificationsEnabled = v),
                ),
                Consumer(
                  builder: (context, ref, child) {
                    final memberAsync = ref.watch(memberProfileProvider);
                    final autoLink =
                        memberAsync
                            .value
                            ?.autoLinkPlansAndActivityApplications ??
                        false;

                    return SettingsToggleRow(
                      icon: Icons.sync,
                      title: 'Auto Link Plans and Activity Applications',
                      subtitle: 'Automatically link external activities',
                      value: autoLink,
                      onChanged: (v) {
                        ref
                            .read(memberProfileProvider.notifier)
                            .updateAutoLink(v);
                      },
                    );
                  },
                ),
                SettingsNavRow(
                  icon: Icons.shield_outlined,
                  title: 'Privacy & Security',
                  subtitle: 'Data sharing, visibility',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacySecurityScreen(),
                    ),
                  ),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── 6. Account actions ──
            _SignOutButton(
              onTap: () => ref.read(authProvider.notifier).signOut(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile Header
// ─────────────────────────────────────────────────────────────────────────────

class _ProfileHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberAsync = ref.watch(memberProfileProvider);
    final member = memberAsync.value;

    // Fall back to JWT claims when the member profile is unavailable.
    final token = ref.watch(authProvider).value;
    Map<String, dynamic>? claims;
    if (token != null) {
      try {
        claims = decodeJwtPayload(token.accessToken);
      } on FormatException {
        claims = null;
      }
    }
    final displayName = resolveDisplayName(member, claims);
    final avatarUrl = resolveAvatarUrl(member, claims);

    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceContainer,
                border: Border.all(color: AppColors.surfaceCard, width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 20,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: avatarUrl.isNotEmpty
                    ? Image.network(
                        avatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.person,
                          size: 52,
                          color: AppColors.textMuted,
                        ),
                      )
                    : const Icon(
                        Icons.person,
                        size: 52,
                        color: AppColors.textMuted,
                      ),
              ),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.planthorBlue,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surfaceCard, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.edit, size: 14, color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          displayName,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats bento grid
// ─────────────────────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: _StatCard(
            icon: Icons.data_usage_outlined,
            label: 'AVG. COMPLETION',
            value: '—', // TODO: wire to API
            valueColor: AppColors.planthorBlue,
          ),
        ),
        SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: _StatCard(
            icon: Icons.fitness_center_outlined,
            label: 'TOTAL WORKOUTS',
            value: '—', // TODO: wire to API
            valueColor: AppColors.textMain,
          ),
        ),
        SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: _StatCard(
            icon: Icons.local_fire_department_outlined,
            label: 'CURRENT STREAK',
            value: '—', // TODO: wire to API
            iconColor: AppColors.achievementGreen,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor = AppColors.textMain,
    this.iconColor = AppColors.textMuted,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 4),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  height: 1.0,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings row variants
// ─────────────────────────────────────────────────────────────────────────────

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.showDivider = true,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 22,
                  color: selected ? AppColors.planthorBlue : AppColors.outline,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.borderSubtle),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sign out button
// ─────────────────────────────────────────────────────────────────────────────

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.planOverdue.withValues(alpha: 0.3),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout, size: 20, color: AppColors.planOverdue),
            const SizedBox(width: 8),
            Text(
              'Sign out',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppColors.planOverdue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Connect to apps row — reads Strava connection state for dynamic subtitle
// ─────────────────────────────────────────────────────────────────────────────

class _ConnectToAppsRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(stravaConnectionProvider).value ??
        StravaConnectionStatus.disconnected;
    final subtitle = switch (status) {
      StravaConnectionStatus.connected => 'Strava (Connected)',
      StravaConnectionStatus.connecting => 'Strava (Connecting…)',
      StravaConnectionStatus.disconnected => 'Strava (Not connected)',
    };

    return SettingsNavRow(
      icon: Icons.watch_outlined,
      title: 'Connect to apps',
      subtitle: subtitle,
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => const ConnectAppsScreen()),
      ),
      showDivider: false,
    );
  }
}
