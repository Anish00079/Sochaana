import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/account_center.dart';
import 'package:nepal_quiz/design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets(
    'guest account button opens a dismissible panel and sign-in works',
    (tester) async {
      var signIns = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            appBar: AppBar(
              actions: [
                AccountCenterButton(
                  onSignIn: () async => signIns++,
                  onSignOut: () async => fail('Guests cannot sign out'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Account center'));
      await tester.pumpAndSettle();
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Sign out'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountCenterPanel), findsNothing);
      await tester.tap(find.byTooltip('Account center'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in with Google'));
      await tester.pumpAndSettle();
      expect(signIns, 1);
      expect(find.byType(AccountCenterPanel), findsNothing);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('signed-in identity and actions fit a small phone at $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var syncs = 0, signOuts = 0;
      final user = User(
        id: 'test-user',
        appMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
        email: 'learner.with.a.long.address@example.test',
        userMetadata: {
          'full_name': 'Nepal Quiz Learner',
          'avatar_url': 'invalid',
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Dialog(
              insetPadding: const EdgeInsets.all(12),
              child: AccountCenterPanel(
                user: user,
                status: 'Progress saved here. Waiting to sync.',
                onSync: () => syncs++,
                onClose: () {},
                onSignIn: () => fail('Signed-in users cannot sign in again'),
                onSignOut: () => signOuts++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(user.email!), findsOneWidget);
      expect(find.text('Nepal Quiz Learner'), findsOneWidget);
      expect(find.text('N'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsNothing);
      await tester.ensureVisible(find.text('Sync now'));
      await tester.tap(find.text('Sync now'));
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      expect(syncs, 1);
      expect(signOuts, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
