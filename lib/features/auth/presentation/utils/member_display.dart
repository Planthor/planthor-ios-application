import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/member.dart';

/// Display name for profile headers: member API first, JWT claims as fallback.
String resolveDisplayName(Member? member, Map<String, dynamic>? claims) {
  final memberName = member?.displayName ?? '';
  if (memberName.isNotEmpty) return memberName;
  return (claims?['name'] as String?) ??
      (claims?['preferred_username'] as String?) ??
      'User';
}

/// Absolute avatar URL: member API first, JWT claims as fallback.
/// Relative member paths are resolved against [AppConfig.apiBase].
String resolveAvatarUrl(Member? member, Map<String, dynamic>? claims) {
  final raw = member?.pathAvatar ?? '';
  if (raw.isEmpty) return (claims?['avatarUrl'] as String?) ?? '';
  return raw.startsWith('http') ? raw : '${AppConfig.apiBase}/$raw';
}
