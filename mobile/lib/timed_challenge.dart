import 'language.dart';

import 'dart:async';

import 'app_audio.dart';

import 'package:flutter/material.dart';

import 'facts.dart';
import 'question_metadata.dart';
import 'photos.dart';
import 'timed_round.dart';

const _night = Color(0xFF183E50);
const _sun = Color(0xFFFFCD75);

Widget _body(List<Widget> children, {ScrollController? controller}) => SafeArea(
  child: Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        controller: controller,
        padding: const EdgeInsets.all(20),
        children: children,
      ),
    ),
  ),
);

class TimedSetupPage extends StatefulWidget {
  const TimedSetupPage({
    super.key,
    required this.questions,
    required this.photos,
    required this.subjects,
    required this.matchesCategory,
    required this.bestFor,
    required this.onComplete,
  });
  final List<Map<String, dynamic>> questions, photos;
  final List<(String, String)> subjects;
  final bool Function(Map<String, dynamic>, String?) matchesCategory;
  final int Function(int, String?) bestFor;
  final Future<void> Function(TimedResult) onComplete;

  @override
  State<TimedSetupPage> createState() => _TimedSetupPageState();
}

class _TimedSetupPageState extends State<TimedSetupPage> {
  int seconds = 60;
  String subject = 'all';
  bool playing = false;
  String? get category => subject == 'all' ? null : subject;

  Future<void> start(List<Map<String, dynamic>> pool) async {
    if (playing || pool.isEmpty) return;
    setState(() => playing = true);
    final round = TimedRound(
      questions: pool,
      seconds: seconds,
      subject: category,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TimedChallengePage(
          round: round,
          photos: widget.photos,
          previousBest: widget.bestFor(seconds, category),
          onComplete: widget.onComplete,
        ),
      ),
    );
    if (mounted) setState(() => playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final pool = widget.questions
        .where((q) => widget.matchesCategory(q, category))
        .toList();
    final best = widget.bestFor(seconds, category);
    return Scaffold(
      appBar: AppHeader(title: const AppText('Timed challenge')),
      body: _body([
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _night,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.timer_outlined, size: 44, color: _sun),
              const SizedBox(height: 16),
              const AppText(
                'How many can\nyou answer?',
                style: TextStyle(
                  fontSize: 32,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              const AppText(
                'One clock. A fresh question after every tap.\nKeep going until your time runs out.',
                style: TextStyle(
                  color: Colors.white,
                  height: 1.6,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const AppText(
          'Choose your time',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final duration in timedDurations)
              ChoiceChip(
                label: AppText(timedDurationLabel(duration)),
                selected: seconds == duration,
                onSelected: playing
                    ? null
                    : (_) => setState(() => seconds = duration),
              ),
          ],
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          initialValue: subject,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'Subject')),
          items: [
            const DropdownMenuItem(
              value: 'all',
              child: AppText('All subjects'),
            ),
            for (final item in widget.subjects)
              DropdownMenuItem(value: item.$1, child: AppText(item.$2)),
          ],
          onChanged: playing
              ? null
              : (value) => setState(() => subject = value!),
        ),
        const SizedBox(height: 12),
        AppText(
          '${pool.length} questions available · No repeats in a round',
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_outlined, color: _night),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    best == 0
                        ? 'Set your first personal best'
                        : 'Personal best: $best correct',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                AppText(timedDurationLabel(seconds)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const AppText(
          'Tap an answer to submit it immediately, or skip a question. The clock keeps running when you leave the app. Review answers after the round.',
          style: TextStyle(height: 1.6),
        ),
        const SizedBox(height: 12),
        const AppText(
          'Personal practice · Works offline · Saves practice progress and best scores on this device',
          style: TextStyle(fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _night),
          onPressed: playing || pool.isEmpty ? null : () => start(pool),
          icon: const Icon(Icons.play_arrow_rounded),
          label: AppText('Start ${timedDurationLabel(seconds)} challenge'),
        ),
        if (pool.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: AppText('No questions available. Choose another subject.'),
          ),
      ]),
    );
  }
}

class TimedChallengePage extends StatefulWidget {
  const TimedChallengePage({
    super.key,
    required this.round,
    required this.photos,
    required this.onComplete,
    this.previousBest = 0,
  });
  final TimedRound round;
  final List<Map<String, dynamic>> photos;
  final Future<void> Function(TimedResult) onComplete;
  final int previousBest;

  @override
  State<TimedChallengePage> createState() => _TimedChallengePageState();
}

class _TimedChallengePageState extends State<TimedChallengePage>
    with WidgetsBindingObserver {
  final scroll = ScrollController();
  Timer? timer;
  late int remaining;
  TimedResult? result;
  bool changing = false, saving = false, saved = false;
  String? lastFeedback, saveError;

  @override
  void initState() {
    super.initState();
    remaining = widget.round.remainingSeconds;
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) tick();
  }

  void tick() {
    if (!mounted || result != null) return;
    widget.round.refresh();
    if (widget.round.finished) {
      finish();
    } else if (remaining != widget.round.remainingSeconds) {
      setState(() => remaining = widget.round.remainingSeconds);
    }
  }

  void answer(String id, int? choice) {
    if (changing || result != null) return;
    final correct =
        choice != null && choice == widget.round.current?['correct'];
    final accepted = widget.round.answer(id, choice);
    if (accepted && choice != null) {
      AppAudio.of(context)
          ?.play(correct ? QuizSound.correct : QuizSound.incorrect);
    }
    if (widget.round.finished) {
      finish();
      return;
    }
    if (!accepted) return;
    setState(() {
      changing = true;
      remaining = widget.round.remainingSeconds;
      lastFeedback = choice == null
          ? 'Skipped. Keep going!'
          : correct
          ? 'Correct! Keep going.'
          : 'Not quite. Try the next one.';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (scroll.hasClients) scroll.jumpTo(0);
      setState(() => changing = false);
    });
  }

  void finish() {
    if (result != null) return;
    timer?.cancel();
    setState(() => result = widget.round.finish());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
    unawaited(save());
  }

  Future<void> save() async {
    if (saving || saved || result == null) return;
    setState(() {
      saving = true;
      saveError = null;
    });
    try {
      await widget.onComplete(result!);
      if (mounted) setState(() => saved = true);
    } catch (_) {
      if (mounted) {
        setState(() => saveError = 'Could not save this round on your device.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget metric(String value, String label) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText(
        value,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: _night,
        ),
      ),
      AppText(label, style: const TextStyle(fontSize: 12)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final complete = result;
    if (complete != null) {
      final title = switch (complete.reason) {
        TimedFinish.timeUp => 'Time’s up!',
        TimedFinish.exhausted => 'You finished every question!',
        TimedFinish.endedEarly => 'Round ended',
      };
      return Scaffold(
        appBar: AppHeader(title: const AppText('Timed results')),
        body: _body([
          const Icon(Icons.timer_rounded, size: 64, color: _night),
          const SizedBox(height: 20),
          AppText(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          AppText(
            '${timedDurationLabel(complete.seconds)} challenge · ${complete.elapsed.inSeconds}s played',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _night,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                AppText(
                  '${complete.correct}',
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w700,
                    color: _sun,
                  ),
                ),
                const AppText(
                  'correct answers',
                  style: TextStyle(color: Colors.white, fontSize: 20),
                ),
                const SizedBox(height: 10),
                AppText(
                  complete.correct > widget.previousBest
                      ? 'New personal best!'
                      : 'Personal best: ${widget.previousBest} correct',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 24,
            runSpacing: 16,
            children: [
              metric('${complete.answered}', 'Answered'),
              metric('${complete.wrong}', 'Wrong'),
              metric('${complete.skipped}', 'Skipped'),
              metric('${complete.accuracy}%', 'Accuracy'),
            ],
          ),
          const SizedBox(height: 22),
          const AppText(
            'Accuracy counts submitted answers; skips are separate. Questions left when time expires do not count as wrong.',
            style: TextStyle(height: 1.5),
          ),
          const SizedBox(height: 14),
          AppText(
            saving
                ? 'Saving your practice progress…'
                : saved
                ? 'Practice progress and personal best saved on this device.'
                : saveError ?? '',
            style: const TextStyle(fontSize: 13),
          ),
          if (saveError != null)
            TextButton.icon(
              onPressed: saving ? null : save,
              icon: const Icon(Icons.refresh),
              label: const AppText('Retry saving'),
            ),
          const SizedBox(height: 22),
          if (complete.answers.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _TimedReviewPage(
                    answers: complete.answers,
                    photos: widget.photos,
                  ),
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: const AppText('Review this round'),
            ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: const AppText('Try another timed challenge'),
          ),
        ], controller: scroll),
      );
    }
    final question = widget.round.current!;
    final clock =
        '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}';
    return HistoryDateScope(
      adOnly:
          question['category'] == 'world-history' ||
          question['category'] == 'world-knowledge',
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) finish();
        },
        child: Scaffold(
          appBar: AppHeader(
            title: const AppText('Timed challenge'),
            actions: [
              TextButton(onPressed: finish, child: const AppText('End round')),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(78),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Semantics(
                          label: '$remaining seconds remaining',
                          child: AppText(
                            clock,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: remaining <= 10
                                  ? Colors.red.shade800
                                  : _night,
                            ),
                          ),
                        ),
                        AppText(
                          '${widget.round.answered} answered',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        AppText(
                          '${widget.round.correct} correct',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: remaining / widget.round.seconds,
                      color: _night,
                      backgroundColor: const Color(0xFFE0E8EC),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: _body([
            AppText(
              'QUESTION ${widget.round.number} · PERSONAL PRACTICE',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _night,
              ),
            ),
            const SizedBox(height: 8),
            AppText(
              lastFeedback ?? 'Tap an answer to submit and move on.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (question['image'] != null &&
                question['revealImageAfterAnswer'] != true) ...[
              HeritagePhoto(
                photos: widget.photos,
                path: question['image'],
                height: 115,
                showCaption: false,
                interactive: false,
              ),
              const SizedBox(height: 14),
            ],
            if (question['kind'] == 'belief')
              const AppText(
                'TRADITION & BELIEF',
                style: TextStyle(fontSize: 11, color: _night),
              ),
            AppText(
              question['prompt'],
              style: const TextStyle(
                fontSize: 22,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < (question['choices'] as List).length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                  onPressed: changing ? null : () => answer(question['id'], i),
                  child: AppText(
                    '${String.fromCharCode(65 + i)}  ${question['choices'][i]}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: changing ? null : () => answer(question['id'], null),
              icon: const Icon(Icons.skip_next_rounded),
              label: const AppText('Skip question'),
            ),
          ], controller: scroll),
        ),
      ),
    );
  }
}

class _TimedReviewPage extends StatelessWidget {
  const _TimedReviewPage({required this.answers, required this.photos});
  final List<TimedAnswer> answers;
  final List<Map<String, dynamic>> photos;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: const AppText('Your timed discoveries')),
    body: _body([
      for (final answer in answers)
        HistoryDateScope(
          adOnly:
              answer.question['category'] == 'world-history' ||
              answer.question['category'] == 'world-knowledge',
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    answer.skipped
                        ? 'SKIPPED'
                        : answer.correct
                        ? 'CORRECT'
                        : 'NOT QUITE',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _night,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    answer.question['prompt'],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!answer.skipped)
                    AppText(
                      'Your answer: ${answer.question['choices'][answer.choice]}',
                    ),
                  AppText(
                    'Correct answer: ${answer.question['choices'][answer.question['correct']]}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (answer.question['image'] != null)
                    HeritagePhoto(
                      photos: photos,
                      path: answer.question['image'],
                    ),
                  AppText(
                    answer.question['explanation'] ?? '',
                    style: const TextStyle(height: 1.5),
                  ),
                  QuestionContext(question: answer.question),
                  QuestionFacts(facts: answer.question['facts'] as List? ?? []),
                ],
              ),
            ),
          ),
        ),
    ]),
  );
}
