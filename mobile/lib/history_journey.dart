import 'package:flutter/material.dart';

import 'design.dart';
import 'chronicle_timeline.dart';
import 'facts.dart';
import 'language.dart';
import 'learning_library.dart';
import 'learning_pages.dart';

class RevisionNotes extends StatelessWidget {
  const RevisionNotes({super.key, required this.notes, required this.library});
  final List<dynamic> notes;
  final LearningLibrary library;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final note in notes)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                note['date'],
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppPalette.primary,
                ),
              ),
              const SizedBox(height: 5),
              AppText(note['text'], style: const TextStyle(height: 1.6)),
              if (library.sources
                      .where((s) => s['id'] == note['sourceId'])
                      .firstOrNull
                  case final source?)
                TextButton.icon(
                  onPressed: () =>
                      const QuestionFacts(facts: [])
                          .open(context, source['url']),
                  icon: const Icon(Icons.open_in_new, size: 15),
                  label: AppText(
                    source['publisher'],
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
    ],
  );
}

class HistoryJourneyPage extends StatefulWidget {
  const HistoryJourneyPage({
    super.key,
    required this.library,
    required this.photos,
    required this.onPractice,
  });
  final LearningLibrary library;
  final List<Map<String, dynamic>> photos;
  final LessonPractice onPractice;
  @override
  State<HistoryJourneyPage> createState() => _HistoryJourneyPageState();
}

class _HistoryJourneyPageState extends State<HistoryJourneyPage> {
  String mode = 'Timeline';
  bool launching = false;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> practice(List<String> chapters) async {
    if (launching) return;
    setState(() => launching = true);
    try {
      await widget.onPractice(chapters);
    } finally {
      if (mounted) setState(() => launching = false);
    }
  }

  void read(Map<String, dynamic> period) {
    final lesson = widget.library.byId(period['lesson']);
    if (lesson == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LearningReader(
          library: widget.library,
          lesson: lesson,
          photos: widget.photos,
          onPractice: widget.onPractice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.library, course = library.chronicle;
    return Scaffold(
      appBar: AppHeader(title: const AppText('From beginnings to today')),
      body: ListView(
        controller: scroll,
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: mode == 'Timeline' ? 1320 : 760,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    course['subtitle'],
                    style: const TextStyle(fontSize: 18, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    course['dateLabel'],
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppPalette.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    course['calendarNote'],
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: AppPalette.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in [
                        'Timeline',
                        'Read the story',
                        'Revision notes',
                        'Quiz each period',
                      ])
                        ChoiceChip(
                          label: AppText(option),
                          selected: mode == option,
                          onSelected: (_) => setState(() {
                            mode = option;
                            scroll.jumpTo(0);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (mode == 'Quiz each period') ...[
                    FilledButton.icon(
                      onPressed: launching
                          ? null
                          : () => practice(
                              library.historyPeriods
                                  .map((p) => p['chapter'] as String)
                                  .toList(),
                            ),
                      icon: const Icon(Icons.shuffle),
                      label: const AppText('Mixed history quiz'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (mode == 'Timeline')
                    ChronicleTimeline(
                      library: library,
                      onRead: (id) => read({'lesson': id}),
                    ),
                  if (mode != 'Timeline')
                    for (var i = 0; i < library.historyPeriods.length; i++)
                      Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                '${i + 1}. ${tr(context, library.historyPeriods[i]['period'])}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: AppPalette.primary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              AppText(
                                library.historyPeriods[i]['title'],
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (mode == 'Revision notes')
                                RevisionNotes(
                                  notes: library.historyPeriods[i]['notes'],
                                  library: library,
                                )
                              else
                                AppText(
                                  library.historyPeriods[i]['summary'],
                                  style: const TextStyle(height: 1.5),
                                ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (mode != 'Quiz each period')
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          read(library.historyPeriods[i]),
                                      icon: const Icon(
                                        Icons.menu_book_outlined,
                                        size: 18,
                                      ),
                                      label: const AppText('Read lesson'),
                                    ),
                                  FilledButton.icon(
                                    onPressed: launching
                                        ? null
                                        : () => practice([
                                            library
                                                .historyPeriods[i]['chapter'],
                                          ]),
                                    icon: const Icon(
                                      Icons.quiz_outlined,
                                      size: 18,
                                    ),
                                    label: const AppText('Quiz this period'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
