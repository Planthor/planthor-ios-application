import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planthor_ios_application/core/storage/local_store.dart';
import 'package:planthor_ios_application/core/utils/jwt_utils.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Privacy preferences for the current device.
///
/// The Resource API has no privacy fields yet, so these values are stored
/// locally only. Replace the storage with API calls once the backend adds
/// them.
class PrivacySettings {
  const PrivacySettings({
    this.profileVisible = true,
    this.shareActivities = true,
    this.showOnLeaderboards = true,
  });

  final bool profileVisible;
  final bool shareActivities;
  final bool showOnLeaderboards;

  PrivacySettings copyWith({
    bool? profileVisible,
    bool? shareActivities,
    bool? showOnLeaderboards,
  }) => PrivacySettings(
    profileVisible: profileVisible ?? this.profileVisible,
    shareActivities: shareActivities ?? this.shareActivities,
    showOnLeaderboards: showOnLeaderboards ?? this.showOnLeaderboards,
  );
}

/// Storage keys, scoped per user (JWT `sub`) so a different account on the
/// same device does not inherit another user's choices.
abstract final class PrivacyKeys {
  static String profileVisible(String userId) =>
      'privacy.$userId.profileVisible';
  static String shareActivities(String userId) =>
      'privacy.$userId.shareActivities';
  static String showOnLeaderboards(String userId) =>
      'privacy.$userId.showOnLeaderboards';
}

class PrivacySettingsNotifier extends AsyncNotifier<PrivacySettings> {
  String? _userId;

  @override
  Future<PrivacySettings> build() async {
    final token = ref.watch(authProvider).value;
    _userId = _subject(token?.accessToken);
    final userId = _userId;
    if (userId == null) return const PrivacySettings();

    final store = await ref.watch(localStoreProvider.future);
    return PrivacySettings(
      profileVisible:
          store.get<bool>(PrivacyKeys.profileVisible(userId)) ?? true,
      shareActivities:
          store.get<bool>(PrivacyKeys.shareActivities(userId)) ?? true,
      showOnLeaderboards:
          store.get<bool>(PrivacyKeys.showOnLeaderboards(userId)) ?? true,
    );
  }

  static String? _subject(String? accessToken) {
    if (accessToken == null) return null;
    try {
      return decodeJwtPayload(accessToken)['sub'] as String?;
    } on FormatException {
      return null;
    }
  }

  Future<void> setProfileVisible(bool value) => _update(
    PrivacyKeys.profileVisible,
    value,
    (s) => s.copyWith(profileVisible: value),
  );

  Future<void> setShareActivities(bool value) => _update(
    PrivacyKeys.shareActivities,
    value,
    (s) => s.copyWith(shareActivities: value),
  );

  Future<void> setShowOnLeaderboards(bool value) => _update(
    PrivacyKeys.showOnLeaderboards,
    value,
    (s) => s.copyWith(showOnLeaderboards: value),
  );

  Future<void> _update(
    String Function(String userId) key,
    bool value,
    PrivacySettings Function(PrivacySettings) apply,
  ) async {
    final userId = _userId;
    final current = state.value;
    // Ignore taps while loading or signed out; build() would overwrite them.
    if (userId == null || current == null || state.isLoading) return;

    state = AsyncData(apply(current));
    try {
      final store = await ref.read(localStoreProvider.future);
      await store.set<bool>(key(userId), value);
    } catch (_) {
      // Roll back so the switch matches what is actually stored.
      state = AsyncData(current);
    }
  }
}

final privacySettingsProvider =
    AsyncNotifierProvider<PrivacySettingsNotifier, PrivacySettings>(
      PrivacySettingsNotifier.new,
    );

/// Opens an external URL. Overridden in tests.
typedef UrlOpener = Future<bool> Function(Uri uri);

/// Returns `false` instead of throwing when the platform cannot open [uri].
final urlOpenerProvider = Provider<UrlOpener>(
  (ref) => (uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      return false;
    }
  },
);
