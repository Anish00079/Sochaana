import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/custom_quizzes.dart';
import 'package:nepal_quiz/material_questions.dart';
import 'package:nepal_quiz/material_scan.dart';

const paper = '''1. Which is the capital of Nepal?
A) Pokhara
B) Kathmandu
C) Biratnagar
D) Dharan
Answer: B
2. Which is a mountain?
A) Everest
B) Bagmati
C) Pokhara
D) Patan
Correct: A''';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('older saved drafts remain available for editing', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = CustomQuizStore(prefs);
    await prefs.setString(
      store.key,
      jsonEncode([
        {
          'id': 'old-draft',
          'name': 'Review me',
          'questionIds': [],
          'questions': draftMaterialQuestions(paper, generate: false),
        },
      ]),
    );
    store.restore();
    expect(store.quizzes.single['name'], 'Review me');
    await expectLater(store.save(store.quizzes.single), throwsFormatException);
  });
  test('extracts consecutive questions and the actual answer letter', () {
    final questions = draftMaterialQuestions(paper, generate: false);
    expect(questions, hasLength(2));
    expect(questions.first['correct'], 1);
    expect(questions.last['correct'], 0);
    expect(questions.every((q) => q['answerNeedsReview'] == true), isTrue);
    expect(
      () => CustomQuizStore.validate({
        'id': 'scan',
        'name': 'Scan',
        'questionIds': [],
        'questions': questions,
      }),
      throwsFormatException,
    );
  });
  test('missing answers require explicit selection and malformed options are rejected', () {
    final question = draftMaterialQuestions(
      paper.split('Answer:').first,
      generate: false,
    ).single;
    expect(question['answerMissing'], isTrue);
    expect(
      () => draftMaterialQuestions(
        'Question\nA) One\nC) Two\nB) Three\nD) Four',
        generate: false,
      ),
      throwsFormatException,
    );
    expect(
      () => draftMaterialQuestions(
        'Question\nA) One\nB) one\nC) Three\nD) Four',
        generate: false,
      ),
      throwsFormatException,
    );
  });
  test('generates grounded cloze questions and enforces input bounds', () {
    const facts =
        'Photosynthesis allows green plants to make their own food. '
        'Evaporation turns liquid water into gas through heating. '
        'Gravity pulls objects toward the center of the Earth. '
        'The Himalayas form a mountain range across several countries.';
    final questions = draftMaterialQuestions(facts, extract: false);
    expect(questions, hasLength(4));
    for (final q in questions) {
      final choices = q['choices'] as List;
      expect(choices.toSet(), hasLength(4));
      expect(q['explanation'], contains(choices[q['correct']]));
      expect(q['prompt'], contains('_____'));
    }
    expect(() => draftMaterialQuestions('x' * 12001), throwsFormatException);
    expect(() => draftMaterialQuestions(''), throwsFormatException);
  });
  testWidgets('scan, review, save, restore and play at 320px', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = CustomQuizStore(await SharedPreferences.getInstance());
    List<Map<String, dynamic>>? played;
    await tester.pumpWidget(
      MaterialApp(
        home: CustomQuizCreator(
          store: store,
          topics: const [],
          questions: const [],
          chapters: const [],
          startWithScan: true,
          scanner: ({required camera, required nepali}) async =>
              ScannedMaterial('Geography.txt', paper.split('2. Which').first),
          onPlay: (_, questions) async {
            played = questions;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
    }

    await tap('Choose document or photo');
    expect(find.text('Geography.txt'), findsOneWidget);
    expect(find.text('Geography'), findsOneWidget);
    await tap('Create quiz draft');
    await tap('Save quiz');
    expect(store.quizzes, isEmpty);
    expect(
      find.text('Review and save each draft question before saving the quiz.'),
      findsOneWidget,
    );
    await tap('Edit question');
    await tap('Save question');
    await tap('Save quiz');
    expect(store.quizzes, hasLength(1));
    expect((CustomQuizStore(store.prefs)..restore()).quizzes, hasLength(1));
    await tap('Play saved quiz');
    expect(played?.single['correct'], 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('cancel and failed scan retain pasted text', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CustomQuizCreator(
          store: CustomQuizStore(await SharedPreferences.getInstance()),
          topics: const [],
          questions: const [],
          chapters: const [],
          startWithScan: true,
          scanner: ({required camera, required nepali}) async {
            if (attempts++ == 0) return null;
            throw const FormatException('No readable text found.');
          },
          onPlay: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.widgetWithText(
      TextField,
      'Review or paste study material',
    );
    await tester.enterText(field, 'Keep these notes');
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Choose document or photo'));
      await tester.tap(find.text('Choose document or photo'));
      await tester.pumpAndSettle();
      expect(find.text('Keep these notes'), findsOneWidget);
    }
    expect(find.text('No readable text found.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
