import 'package:flutter/material.dart';

import 'design.dart';
import 'history_journey.dart';
import 'language.dart';
import 'learning_library.dart';
import 'learning_pages.dart';
import 'photos.dart';

class NepalFocusPage extends StatefulWidget {
  const NepalFocusPage({
    super.key,
    required this.library,
    required this.photos,
    required this.onPractice,
  });
  final LearningLibrary library;
  final List<Map<String, dynamic>> photos;
  final LessonPractice onPractice;
  @override
  State<NepalFocusPage> createState() => _NepalFocusPageState();
}

class _NepalFocusPageState extends State<NepalFocusPage> {
  bool launching = false;
  Future<void> practice(List<String> ids) async {
    if (launching) return;
    setState(() => launching = true);
    try {
      await widget.onPractice(ids);
    } finally {
      if (mounted) setState(() => launching = false);
    }
  }

  void read(Map<String, dynamic> lesson) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LearningReader(
        library: widget.library,
        lesson: lesson,
        photos: widget.photos,
        onPractice: widget.onPractice,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final library = widget.library;
    return Scaffold(
      appBar: AppHeader(title: const AppText('Nepal in focus')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  library.focus['title'],
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                AppText(
                  library.focus['summary'],
                  style: const TextStyle(fontSize: 16, height: 1.6),
                ),
                const SizedBox(height: 12),
                AppText(
                  library.focus['note'],
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppPalette.muted,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: launching
                          ? null
                          : () => practice(
                              library.focusLessons
                                  .expand(
                                    (l) =>
                                        (l['chapters'] as List).cast<String>(),
                                  )
                                  .toList(),
                            ),
                      icon: const Icon(Icons.quiz_outlined),
                      label: const AppText('Mixed Nepal quiz'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HistoryJourneyPage(
                            library: library,
                            photos: widget.photos,
                            onPractice: widget.onPractice,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.timeline),
                      label: const AppText('Explore the history timeline'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth >= 760
                        ? (constraints.maxWidth - 20) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        for (final lesson in library.focusLessons)
                          SizedBox(
                            width: width,
                            child: Card(
                              margin: EdgeInsets.zero,
                              semanticContainer: false,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    HeritagePhoto(
                                      photos: widget.photos,
                                      path: lesson['image'],
                                      height: width < 400 ? 170 : 220,
                                    ),
                                    const SizedBox(height: 8),
                                    AppText(
                                      lesson['title'],
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w700,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    AppText(
                                      lesson['subtitle'],
                                      style: const TextStyle(height: 1.6),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => read(lesson),
                                          icon: const Icon(
                                            Icons.menu_book_outlined,
                                            size: 18,
                                          ),
                                          label: const AppText('Read lesson'),
                                        ),
                                        FilledButton.icon(
                                          onPressed: launching
                                              ? null
                                              : () => practice(
                                                  (lesson['chapters'] as List)
                                                      .cast<String>(),
                                                ),
                                          icon: const Icon(
                                            Icons.quiz_outlined,
                                            size: 18,
                                          ),
                                          label: const AppText(
                                            'Practice this topic',
                                          ),
                                        ),
                                      ],
                                    ),
                                    ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      title: const AppText(
                                        'Quick revision notes',
                                      ),
                                      children: [
                                        RevisionNotes(
                                          notes: lesson['revisionNotes'],
                                          library: library,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
