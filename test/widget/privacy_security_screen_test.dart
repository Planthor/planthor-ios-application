import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/features/auth/presentation/privacy_security_screen.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/privacy_settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

Widget _wrap({List<Uri>? opened, bool openResult = true}) => ProviderScope(
  overrides: [
    ...authOverrides(),
    urlOpenerProvider.overrideWithValue((uri) async {
      opened?.add(uri);
      return openResult;
    }),
  ],
  child: const MaterialApp(home: PrivacySecurityScreen()),
);

/// `sub` claim from `makeJwt()` in fakes.dart.
const _userId = 'user-123';

Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('PrivacySecurityScreen', () {
    testWidgets('renders heading and sections', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Security'), findsOneWidget);
      expect(find.text('VISIBILITY'), findsOneWidget);
      expect(find.text('SECURITY'), findsOneWidget);
      await _scrollTo(tester, find.text('LEGAL'));
      expect(find.text('LEGAL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('visibility toggles default on', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      final switches = tester.widgetList<Switch>(find.byType(Switch));
      expect(switches.length, 3);
      expect(switches.every((s) => s.value), isTrue);
    });

    testWidgets('toggling Public Profile persists to local store', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PrivacyKeys.profileVisible(_userId)), isFalse);
    });

    testWidgets('loads stored values', (tester) async {
      SharedPreferences.setMockInitialValues({
        PrivacyKeys.shareActivities(_userId): false,
      });
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      final values = tester
          .widgetList<Switch>(find.byType(Switch))
          .map((s) => s.value)
          .toList();
      expect(values, [true, false, true]);
    });

    testWidgets('Change Password opens account console', (tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(_wrap(opened: opened));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Change Password'));
      await tester.tap(find.text('Change Password'));
      await tester.pump();
      expect(opened, [Uri.parse(AppConfig.accountSecurityUrl)]);
    });

    testWidgets('Privacy Policy opens policy URL', (tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(_wrap(opened: opened));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Privacy Policy'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pump();
      expect(opened, [Uri.parse(AppConfig.privacyPolicyUrl)]);
    });

    testWidgets('shows snackbar when link fails to open', (tester) async {
      await tester.pumpWidget(_wrap(openResult: false));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Terms of Service'));
      await tester.tap(find.text('Terms of Service'));
      await tester.pump();
      expect(find.textContaining('Could not open link'), findsOneWidget);
    });

    testWidgets('opens and cancels delete-account confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      final deleteAccount = find.byKey(const Key('delete-account-row'));
      await _scrollTo(tester, deleteAccount);
      await tester.tap(deleteAccount);
      await tester.pumpAndSettle();

      expect(find.text('Yes, Delete My Account'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cancel-delete-account')));
      await tester.pumpAndSettle();
      expect(find.text('Yes, Delete My Account'), findsNothing);
    });

    testWidgets('confirming delete explains it is unavailable', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      final deleteAccount = find.byKey(const Key('delete-account-row'));
      await _scrollTo(tester, deleteAccount);
      await tester.tap(deleteAccount);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete-account')));
      await tester.pump();

      expect(find.textContaining('not available yet'), findsOneWidget);
      expect(find.byType(PrivacySecurityScreen), findsOneWidget);
    });

    testWidgets('settings are scoped per user', (tester) async {
      SharedPreferences.setMockInitialValues({
        PrivacyKeys.profileVisible('someone-else'): false,
      });
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
    });

    testWidgets('shows device-only note', (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved on this device only'), findsOneWidget);
    });

    testWidgets('opener that throws shows snackbar', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...authOverrides(),
            urlOpenerProvider.overrideWithValue(
              (_) async => throw Exception('no browser'),
            ),
          ],
          child: const MaterialApp(home: PrivacySecurityScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Privacy Policy'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pump();
      expect(find.textContaining('Could not open link'), findsOneWidget);
    });
  });
}
