import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/dashboard.dart';
import 'package:nepal_quiz/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'play modes remain usable with large text and guard loading taps',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var taps = 0;
      Widget screen(bool busy) => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: PlayModes(
                busy: busy,
                onQuiz: () => taps++,
                onTimed: () => taps++,
                onFriends: () => taps++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(screen(false));
      await tester.tap(find.text('Start a 10-question quiz'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(screen(true));
      await tester.tap(find.text('Getting ready…'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'chapter search survives visiting the independent reading library',
    (tester) async {
      SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
      final state = (await tester.runAsync(() async {
        final state = QuizState();
        await state.initialize();
        return state;
      }))!;
      await tester.pumpWidget(NepalQuizApp(state: state));
      await tester.pumpAndSettle();
      Future<void> revealSearch() async {
        await tester.scrollUntilVisible(
          find.byType(TextField),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Practice').last);
      await tester.pumpAndSettle();
      await revealSearch();
      await tester.enterText(find.byType(TextField), 'no-such-chapter');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Learn'));
      await tester.pumpAndSettle();
      expect(find.text('Reading room'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      await tester.tap(find.text('Practice').last);
      await tester.pumpAndSettle();
      await revealSearch();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'no-such-chapter',
      );
      await tester.tap(find.byTooltip('Clear chapter search'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
