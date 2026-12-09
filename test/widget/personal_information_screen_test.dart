import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/member.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/member_profile_provider.dart';
import 'package:planthor_ios_application/features/auth/presentation/personal_information_screen.dart';

import '../helpers/fakes.dart';

Widget _wrap() => ProviderScope(
  overrides: authOverrides(),
  child: const MaterialApp(home: PersonalInformationScreen()),
);

Widget _wrapNull() => ProviderScope(
  overrides: unauthOverrides(),
  child: const MaterialApp(home: PersonalInformationScreen()),
);

const _member = Member(
  id: 'm-1',
  firstName: 'Ada',
  middleName: 'K',
  lastName: 'Lovelace',
  pathAvatar: 'avatars/ada.png',
  autoLinkPlansAndActivityApplications: false,
);

class _FakeMemberWithData extends MemberProfileNotifier {
  @override
  Future<Member?> build() async => _member;

  @override
  Future<void> updateAutoLink(bool value) async {}
}

Widget _wrapMember() => ProviderScope(
  overrides: [
    authProvider.overrideWith(FakeAuth.new),
    memberProfileProvider.overrideWith(_FakeMemberWithData.new),
  ],
  child: const MaterialApp(home: PersonalInformationScreen()),
);

void main() {
  group('PersonalInformationScreen', () {
    testWidgets('renders without error with token', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows Personal Information heading', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('Personal Information'), findsOneWidget);
    });

    testWidgets('shows subtitle text', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.textContaining('profile details'), findsOneWidget);
    });

    testWidgets('shows First Name field', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('First Name'), findsOneWidget);
    });

    testWidgets('shows Last Name field', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('Last Name'), findsOneWidget);
    });

    testWidgets('shows Email Address field', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('Email Address'), findsOneWidget);
    });

    testWidgets('shows Description field', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('Description'), findsOneWidget);
    });

    testWidgets('shows Save Changes button', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('shows fallback display name while auth is loading', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.text('User'), findsOneWidget);
    });

    testWidgets('Save Changes shows snackbar', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await tester.pump();
      expect(find.textContaining('Profile update'), findsOneWidget);
    });

    testWidgets('renders without error when no token', (tester) async {
      await tester.pumpWidget(_wrapNull());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('back button visible in app bar', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('header and form use member API data', (tester) async {
      await tester.pumpWidget(_wrapMember());
      await tester.pumpAndSettle();

      expect(find.text('Ada K Lovelace'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Ada'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Lovelace'), findsOneWidget);

      final avatar = tester.widget<CircleAvatar>(
        find.byType(CircleAvatar).first,
      );
      expect(
        (avatar.backgroundImage! as NetworkImage).url,
        '${AppConfig.apiBase}/avatars/ada.png',
      );
    });

    testWidgets('hides top-bar profile avatar', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.byKey(const Key('profile-avatar')), findsNothing);
    });

    testWidgets('does not show Delete Account action', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pump();
      expect(find.byKey(const Key('delete-account-row')), findsNothing);
    });
  });
}
