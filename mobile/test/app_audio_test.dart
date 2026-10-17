import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/app_audio.dart';
import 'package:nepal_quiz/language.dart';

class RecordingAudio implements AudioOutput {
  final sounds = <QuizSound>[];
  bool fail = false;
  int stops = 0;
  @override
  Future<void> effect(QuizSound sound) async {
    if (fail) throw StateError('Audio device unavailable');
    sounds.add(sound);
  }

  @override
  Future<void> stopEffects() async {
    stops++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late RecordingAudio output;
  late AppAudio audio;
  setUp(() async {
    // Upgrading from an older version must not restore background music.
    SharedPreferences.setMockInitialValues({
      'audio.music': true,
      'audio.volume': .8,
    });
    prefs = await SharedPreferences.getInstance();
    output = RecordingAudio();
    audio = AppAudio(prefs, output: output);
  });
  tearDown(() {
    audio.dispose();
  });

  test(
    'startup and foreground resume are silent; background stops feedback',
    () async {
      await audio.settled;
      expect(output.sounds, isEmpty);
      audio.play(QuizSound.correct);
      await audio.settled;
      expect(output.sounds, [QuizSound.correct]);
      audio.didChangeAppLifecycleState(AppLifecycleState.hidden);
      audio.play(QuizSound.incorrect);
      await audio.settled;
      expect(output.stops, 1);
      audio.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await audio.settled;
      expect(output.sounds, [QuizSound.correct]);
      audio.play(QuizSound.incorrect);
      await audio.settled;
      expect(output.sounds, [QuizSound.correct, QuizSound.incorrect]);
    },
  );

  test(
    'mute cancels queued feedback and persists; enabling remains silent',
    () async {
      audio.play(QuizSound.correct);
      audio.configure(effects: false);
      await audio.settled;
      expect(output.sounds, isEmpty);
      expect(output.stops, 1);
      final restored = AppAudio(prefs, output: RecordingAudio());
      expect(restored.muted, true);
      restored.dispose();
      audio.configure(effects: true);
      await audio.settled;
      expect(output.sounds, isEmpty);
    },
  );

  test('only latest queued answer feedback plays', () async {
    audio.play(QuizSound.incorrect);
    audio.play(QuizSound.correct);
    await audio.settled;
    expect(output.sounds, [QuizSound.correct]);
    audio.configure(effects: false);
    audio.play(QuizSound.incorrect);
    await audio.settled;
    expect(output.sounds, [QuizSound.correct]);
  });

  test('audio failure never prevents another answer', () async {
    output.fail = true;
    audio.play(QuizSound.correct);
    await audio.settled;
    expect(audio.error, isNotNull);
    output.fail = false;
    audio.configure(effects: true);
    audio.play(QuizSound.incorrect);
    await audio.settled;
    expect(audio.error, isNull);
    expect(output.sounds, [QuizSound.incorrect]);
  });

  testWidgets('one silent answer-sound switch fits a 320px screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AudioScope(
          audio: audio,
          child: LanguageScope(language: AppLanguage(), child: child!),
        ),
        home: Scaffold(appBar: AppHeader(title: const Text('Quiz'))),
      ),
    );
    await tester.tap(find.byTooltip('Answer sounds'));
    await tester.pumpAndSettle();
    expect(find.text('Background music'), findsNothing);
    expect(find.byType(SwitchListTile), findsOneWidget);
    await tester.tap(find.text('Play answer sounds'));
    await tester.pumpAndSettle();
    expect(audio.muted, true);
    await tester.tap(find.text('Play answer sounds'));
    await tester.pumpAndSettle();
    expect(audio.effectsEnabled, true);
    expect(output.sounds, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
