import 'package:flutter_test/flutter_test.dart';
import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/member.dart';
import 'package:planthor_ios_application/features/auth/presentation/utils/member_display.dart';

Member _member({
  String first = 'Ada',
  String last = 'Lovelace',
  String avatar = '',
}) => Member(
  id: 'm-1',
  firstName: first,
  lastName: last,
  pathAvatar: avatar,
  autoLinkPlansAndActivityApplications: false,
);

void main() {
  group('resolveDisplayName', () {
    test('prefers member name', () {
      expect(resolveDisplayName(_member(), {'name': 'Jwt'}), 'Ada Lovelace');
    });
    test('falls back to claims when member name empty', () {
      expect(
        resolveDisplayName(_member(first: '', last: ''), {'name': 'Jwt'}),
        'Jwt',
      );
    });
    test('falls back to User', () {
      expect(resolveDisplayName(null, null), 'User');
    });
  });

  group('resolveAvatarUrl', () {
    test('prefixes relative path with apiBase', () {
      expect(
        resolveAvatarUrl(_member(avatar: 'a.png'), null),
        '${AppConfig.apiBase}/a.png',
      );
    });
    test('keeps absolute URL', () {
      expect(
        resolveAvatarUrl(_member(avatar: 'https://x/a.png'), null),
        'https://x/a.png',
      );
    });
    test('falls back to claims avatar', () {
      expect(
        resolveAvatarUrl(_member(), {'avatarUrl': 'https://c'}),
        'https://c',
      );
    });
  });
}
