import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/online_room_api.dart';
import 'package:nepal_quiz/online_rooms_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeRooms implements OnlineRoomApi {
  @override
  String? get userId => 'me';
  String mode = 'duel';
  bool teacher = false, expired = false;
  int answers = 0;
  int questionIndex = 0;
  bool advanceOnAnswer = false, completed = false;
  int? selected;
  final calls = <String>[];
  Map<String, dynamic> snapshot() => {
    'code': 'TEST1234',
    'id': 'room',
    'hostId': teacher ? 'me' : 'host',
    'hostName': 'Teacher',
    'mode': mode,
    'status': completed ? 'completed' : 'playing',
    'serverNow': 100000,
    'startsAt': 95000,
    'endsAt': 125000,
    'questionEndsAt': expired ? 99000 : 125000,
    'questionCount': 2,
    'secondsPerQuestion': 30,
    'capacity': mode == 'duel' ? 2 : 50,
    'questionIndex': completed ? -1 : questionIndex,
    'question': completed
        ? null
        : {
            'id': 'q${questionIndex + 1}',
            'prompt': questionIndex == 0
                ? 'Which answer is right?'
                : 'Next question is ready',
            'choices': ['First', 'Second'],
          },
    'yourChoice': selected,
    'submittedCount': selected == null ? 0 : 1,
    'previousQuestion': null,
    'players': [
      {'id': 'student', 'name': 'Student', 'rank': 1, 'score': 0, 'timeMs': 0},
    ],
  };
  @override
  Future<Map<String, dynamic>> roomAction(
    String action, [
    Map<String, dynamic> data = const {},
  ]) async {
    calls.add(action);
    if (action == 'answer') {
      answers++;
      selected = data['choice'] as int;
      if (advanceOnAnswer) {
        if (questionIndex == 0) {
          questionIndex++;
          selected = null;
        } else {
          completed = true;
        }
      }
    }
    return snapshot();
  }
}

Future<void> enter(WidgetTester tester, FakeRooms api) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: OnlineRoomsPage(api: api, categories: const []),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'TEST1234');
  await tester.ensureVisible(find.text('Join room'));
  await tester.tap(find.text('Join room'));
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in ['duel', 'classroom']) {
    testWidgets(
      '$mode last answer opens the next question and finishes early',
      (tester) async {
        final api = FakeRooms()
          ..mode = mode
          ..advanceOnAnswer = true;
        await enter(tester, api);
        await tester.ensureVisible(find.text('A. First'));
        await tester.tap(find.text('A. First'));
        await tester.pumpAndSettle();
        expect(find.text('Next question is ready'), findsOneWidget);
        expect(
          tester
              .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'A. First'),
              )
              .onPressed,
          isNotNull,
        );
        await tester.ensureVisible(find.text('A. First'));
        await tester.tap(find.text('A. First'));
        await tester.pumpAndSettle();
        expect(find.text('Quiz complete!'), findsOneWidget);
        expect(find.text('A. First'), findsNothing);
        expect(api.answers, 2);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets(
    'Other players advance on the next poll before the old timer expires',
    (tester) async {
      final api = FakeRooms();
      await enter(tester, api);
      api.questionIndex = 1;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Next question is ready'), findsOneWidget);
      expect(api.calls, contains('get'));
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('One locked answer is submitted; another choice cannot be sent', (
    tester,
  ) async {
    final api = FakeRooms();
    await enter(tester, api);
    await tester.ensureVisible(find.text('A. First'));
    await tester.tap(find.text('A. First'));
    await tester.pumpAndSettle();
    expect(api.answers, 1);
    expect(api.selected, 0);
    final second = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'B. Second'),
    );
    expect(second.onPressed, isNull);
    expect(
      find.text('Answer saved. Waiting for everyone else or the timer to end.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Teacher observes the question but cannot answer', (
    tester,
  ) async {
    final api = FakeRooms()
      ..mode = 'classroom'
      ..teacher = true;
    await enter(tester, api);
    await tester.ensureVisible(find.text('A. First'));
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'A. First'),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('0 of 1 students answered'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('End quiz for everyone'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('End quiz for everyone'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Expired question is disabled even before the next poll', (
    tester,
  ) async {
    final api = FakeRooms()..expired = true;
    await enter(tester, api);
    await tester.ensureVisible(find.text('A. First'));
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'A. First'),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text('Time is up. Loading the next question...'),
      findsOneWidget,
    );
    expect(api.answers, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('A saved room is offered on another visit', (tester) async {
    final api = FakeRooms();
    await enter(tester, api);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: OnlineRoomsPage(api: api, categories: const []),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rejoin room TEST1234'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
