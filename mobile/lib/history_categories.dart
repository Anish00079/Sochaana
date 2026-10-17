import 'package:flutter/material.dart';

import 'design.dart';
import 'language.dart';
import 'photos.dart';

/// Topic routes share questions; the two geographic collections never overlap.
List<Map<String, dynamic>> historySelection(
  Map<String, dynamic> topic,
  List<Map<String, dynamic>> questions,
  List<Map<String, dynamic>> chapters,
) {
  final nepalChapters = chapters
      .where((c) => c['parent_id'] == 'history')
      .map((c) => c['id'])
      .toSet();
  return questions.where((q) {
    final world = q['category'] == 'world-history';
    if (topic['id'] == 'world-history') return world;
    if (topic['id'] == 'nepal-history') {
      return !world &&
          (q['category'] == 'history' || nepalChapters.contains(q['category']));
    }
    return (topic['chapters'] as List? ?? []).contains(q['category']) ||
        (q['historyTopics'] as List? ?? []).contains(topic['id']);
  }).toList();
}

class HistoryCategoriesPage extends StatefulWidget {
  const HistoryCategoriesPage({
    super.key,
    required this.topics,
    required this.questions,
    required this.chapters,
    required this.photos,
    required this.onPractice,
    required this.onNepalAtlas,
    this.onTimeline,
    this.onMaps,
    this.onCreateQuiz,
  });
  final List<Map<String, dynamic>> topics, questions, chapters, photos;
  final Future<void> Function(List<Map<String, dynamic>>) onPractice;
  final VoidCallback onNepalAtlas;
  final VoidCallback? onTimeline, onMaps, onCreateQuiz;

  @override
  State<HistoryCategoriesPage> createState() => _HistoryCategoriesPageState();
}

class _HistoryCategoriesPageState extends State<HistoryCategoriesPage> {
  bool busy = false;
  Future<void> play(List<Map<String, dynamic>> questions) async {
    if (busy || questions.isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.onPractice(questions);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AppHeader(title: AppText('History categories')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                'Explore history',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              const AppText(
                'Choose a period, place or theme. Nepal History and World History have separate question collections.',
                style: TextStyle(height: 1.6),
              ),
              const SizedBox(height: 8),
              const AppText(
                'World History uses AD dates only.',
                style: TextStyle(color: AppPalette.muted),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (widget.onTimeline != null)
                    FilledButton.tonalIcon(
                      onPressed: widget.onTimeline,
                      icon: const Icon(Icons.timeline),
                      label: const AppText('Interactive timeline'),
                    ),
                  if (widget.onMaps != null)
                    FilledButton.tonalIcon(
                      onPressed: widget.onMaps,
                      icon: const Icon(Icons.map_outlined),
                      label: const AppText('Historical maps'),
                    ),
                  if (widget.onCreateQuiz != null)
                    OutlinedButton.icon(
                      onPressed: widget.onCreateQuiz,
                      icon: const Icon(Icons.edit_note),
                      label: const AppText('Custom quiz creator'),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, box) {
                  final columns =
                      MediaQuery.textScalerOf(context).scale(14) > 20 ||
                          box.maxWidth < 360
                      ? 1
                      : box.maxWidth < 720
                      ? 2
                      : 3;
                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      for (final topic in widget.topics)
                        SizedBox(
                          width: (box.maxWidth - (columns - 1) * 14) / columns,
                          child: _card(topic),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: widget.onNepalAtlas,
                icon: const Icon(Icons.map_outlined),
                label: const AppText('Open Nepal History Atlas'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _card(Map<String, dynamic> topic) {
    final questions = historySelection(
      topic,
      widget.questions,
      widget.chapters,
    );
    final photo = widget.photos.where((p) => p['id'] == topic['photo']).first;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppPalette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => showPhoto(context, photo),
            child: Image.asset(
              photoAsset(photo['path']),
              height: 120,
              width: double.infinity,
              fit:
                  const [
                    'world-apollo',
                    'wiki-prithvi',
                  ].contains(topic['photo'])
                  ? BoxFit.contain
                  : BoxFit.cover,
              semanticLabel: photo['caption'],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic['emoji'], style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppText(
                        topic['name'],
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AppText(
                  topic['description'],
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppPalette.muted,
                  ),
                ),
                const SizedBox(height: 12),
                AppText('${questions.length} questions'),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: busy || questions.isEmpty
                      ? null
                      : () => play(questions),
                  child: AppText('Play ${topic['name']}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
