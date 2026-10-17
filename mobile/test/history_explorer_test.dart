import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/app_audio.dart';
import 'package:nepal_quiz/history_explorer.dart';
import 'package:nepal_quiz/main.dart';

import 'app_audio_test.dart' show RecordingAudio;

void main() {
  testWidgets(
    'world milestones select linked questions; maps zoom and reset; mute works',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(() async {
        final s = QuizState();
        await s.initialize();
        return s;
      }))!;
      final output = RecordingAudio();
      final audio = AppAudio(
        await SharedPreferences.getInstance(),
        output: output,
      );
      addTearDown(audio.dispose);
      List<Map<String, dynamic>>? selected;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => AudioScope(
            audio: audio,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
          home: HistoryExplorerPage(
            library: state.learning,
            data: state.historyExplorer,
            questions: state.samples,
            onRead: (_) {},
            onPractice: (q) async {
              selected = q;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(output.sounds, isEmpty);
      await tester.tap(find.text('World History'));
      await tester.pumpAndSettle();
      await audio.settled;
      expect(output.sounds.last, QuizSound.select);
      await tester.tap(find.text('Around 1455 AD').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Quiz this milestone').hitTestable(),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Quiz this milestone'));
      await tester.pumpAndSettle();
      expect(
        selected!.every((q) => q['id'].startsWith('world-printing-')),
        isTrue,
      );
      expect(find.textContaining('BS'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Historical maps').hitTestable(),
        -180,
        scrollable: find.byType(Scrollable).first,
      );
      audio.configure(effects: false);
      await audio.settled;
      final before = output.sounds.length;
      await tester.tap(find.text('Historical maps'));
      await tester.pumpAndSettle();
      await audio.settled;
      expect(output.sounds.length, before);
      await tester.scrollUntilVisible(
        find.byTooltip('Zoom in').hitTestable(),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      expect(
        viewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1),
      );
      await tester.tap(find.text('Reset map'));
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
      expect(tester.takeException(), isNull);
    },
  );
}
