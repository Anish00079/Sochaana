import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/welcome_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'first launch requires a choice and guest persists after reopening',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      Widget app() => MaterialApp(
        home: WelcomeGate(
          prefs: prefs,
          child: const Scaffold(body: Text('Quiz home')),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Quiz home'), findsNothing);
      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue as guest'));
      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();
      expect(find.text('Quiz home'), findsOneWidget);
      expect(prefs.getBool(guestWelcomeKey), isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Quiz home'), findsOneWidget);
    },
  );

  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(1440, 900),
  ]) {
    testWidgets(
      'welcome fits $size and Google failure leaves guest available',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var entered = false;
        await tester.pumpWidget(
          MaterialApp(
            home: WelcomePage(
              onGoogle: () async => throw StateError('Sign-in was cancelled.'),
              onGuest: () async {
                entered = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Continue with Google'));
        await tester.tap(find.text('Continue with Google'));
        await tester.pumpAndSettle();
        expect(find.text('Sign-in was cancelled.'), findsOneWidget);
        await tester.ensureVisible(find.text('Continue as guest'));
        await tester.tap(find.text('Continue as guest'));
        await tester.pumpAndSettle();
        expect(entered, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
