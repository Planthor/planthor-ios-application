import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/core/theme/app_colors.dart';
import 'package:planthor_ios_application/core/widgets/planthor_app_bar.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/privacy_settings_provider.dart';
import 'package:planthor_ios_application/features/auth/presentation/widgets/delete_account_action.dart';
import 'package:planthor_ios_application/features/auth/presentation/widgets/delete_account_dialog.dart';
import 'package:planthor_ios_application/features/auth/presentation/widgets/settings_widgets.dart';

/// Privacy & Security settings.
///
/// Sections:
///  1. Visibility (profile, activity sharing, leaderboards) — stored locally
///  2. Security (change password, devices & sessions) — Keycloak account console
///  3. Legal (privacy policy, terms of service)
///  4. Delete account
class PrivacySecurityScreen extends ConsumerWidget {
  const PrivacySecurityScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, String url) async {
    bool opened;
    try {
      opened = await ref.read(urlOpenerProvider)(Uri.parse(url));
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open link. Please try again later.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const DeleteAccountDialog(),
    );
    // No member DELETE endpoint exists yet (see docs/api.md). Do not show
    // the "account deleted" screen while the account still exists.
    // TODO: call the delete API, then authProvider.signOut() and go to
    // '/account-deleted' once the backend supports it.
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Account deletion is not available yet. Please contact support.',
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(privacySettingsProvider);
    final settings = settingsAsync.value ?? const PrivacySettings();
    final notifier = ref.read(privacySettingsProvider.notifier);
    // Switches stay disabled until stored values load.
    final ready = settingsAsync.hasValue && !settingsAsync.isLoading;

    return Scaffold(
      appBar: const PlanthorAppBar(showBack: true),
      backgroundColor: AppColors.surfaceBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Privacy & Security',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textMain,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Control who sees your data and keep your account secure.',
              style: GoogleFonts.inter(
                fontSize: 16,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 32),

            // ── 1. Visibility ──
            const SettingsSectionLabel(label: 'VISIBILITY'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                SettingsToggleRow(
                  icon: Icons.visibility_outlined,
                  title: 'Public Profile',
                  subtitle: 'Other members can view your profile',
                  value: settings.profileVisible,
                  onChanged: ready ? notifier.setProfileVisible : null,
                ),
                SettingsToggleRow(
                  icon: Icons.directions_run,
                  title: 'Share Activities',
                  subtitle: 'Show your workouts in the community',
                  value: settings.shareActivities,
                  onChanged: ready ? notifier.setShareActivities : null,
                ),
                SettingsToggleRow(
                  icon: Icons.leaderboard_outlined,
                  title: 'Show on Leaderboards',
                  subtitle: 'Appear in plan and community rankings',
                  value: settings.showOnLeaderboards,
                  onChanged: ready ? notifier.setShowOnLeaderboards : null,
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Saved on this device only. These settings will sync to your '
                'account in a future update.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── 2. Security ──
            const SettingsSectionLabel(label: 'SECURITY'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  subtitle: 'Update your sign-in password',
                  onTap: () =>
                      _open(context, ref, AppConfig.accountSecurityUrl),
                ),
                SettingsNavRow(
                  icon: Icons.devices_outlined,
                  title: 'Devices & Sessions',
                  subtitle: 'Sign out of other devices',
                  onTap: () => _open(context, ref, AppConfig.accountDevicesUrl),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── 3. Legal ──
            const SettingsSectionLabel(label: 'LEGAL'),
            const SizedBox(height: 8),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.policy_outlined,
                  title: 'Privacy Policy',
                  subtitle: 'How we collect and use your data',
                  onTap: () => _open(context, ref, AppConfig.privacyPolicyUrl),
                ),
                SettingsNavRow(
                  icon: Icons.description_outlined,
                  title: 'Terms of Service',
                  subtitle: 'Rules for using Planthor',
                  onTap: () => _open(context, ref, AppConfig.termsOfServiceUrl),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── 4. Danger zone ──
            DeleteAccountAction(onTap: () => _confirmDeleteAccount(context)),
          ],
        ),
      ),
    );
  }
}
