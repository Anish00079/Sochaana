import 'package:flutter/material.dart';

import 'app_audio.dart';
import 'design.dart';
import 'facts.dart';
import 'journey_pages.dart';
import 'language.dart';
import 'learning_library.dart';
import 'photos.dart';

class HistoryExplorerPage extends StatefulWidget {
  const HistoryExplorerPage({
    super.key,
    required this.library,
    required this.data,
    required this.questions,
    required this.onRead,
    required this.onPractice,
    this.initialView = 'Timeline',
    this.initialRegion = 'nepal',
  });
  final LearningLibrary library;
  final Map<String, dynamic> data;
  final List<Map<String, dynamic>> questions;
  final ValueChanged<String> onRead;
  final Future<void> Function(List<Map<String, dynamic>>) onPractice;
  final String initialView;
  final String initialRegion;
  @override
  State<HistoryExplorerPage> createState() => _HistoryExplorerPageState();
}

class _HistoryExplorerPageState extends State<HistoryExplorerPage> {
  final datesScroll = ScrollController();
  final dateKeys = <String, GlobalKey>{};
  @override
  void dispose() {
    datesScroll.dispose();
    super.dispose();
  }

  late String view = widget.initialView;
  late String region = widget.initialRegion;
  String period = 'all';
  int selected = 0;
  bool busy = false;
  List<Map<String, dynamic>> get events => region == 'world'
      ? (widget.data['worldTimeline'] as List).cast<Map<String, dynamic>>()
      : (widget.library.chronicle['timeline'] as List)
            .cast<Map<String, dynamic>>()
            .where((e) => period == 'all' || e['periodId'] == period)
            .toList();
  void change(VoidCallback action) {
    AppAudio.of(context)?.play(QuizSound.select);
    setState(action);
  }

  void selectMilestone(int value) {
    change(() => selected = value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target =
          dateKeys['$region-${events[selected]['id']}']?.currentContext;
      if (target != null) {
        Scrollable.of(target).position.ensureVisible(
          target.findRenderObject()!,
          alignment: .5,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
        );
      }
    });
  }

  Future<void> practice(Map<String, dynamic> event) async {
    if (busy) return;
    final ids = (event['questions'] as List? ?? []).toSet();
    final chapter = widget.library.historyPeriods
        .where((p) => p['id'] == event['periodId'])
        .firstOrNull?['chapter'];
    final questions = widget.questions
        .where(
          (q) => region == 'world'
              ? ids.contains(q['id'])
              : chapter != null && q['category'] == chapter,
        )
        .toList();
    if (questions.isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.onPractice(questions);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => HistoryDateScope(
    adOnly: region == 'world',
    child: Scaffold(
      appBar: const AppHeader(title: AppText('History explorer')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Travel through history',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in [
                      ('nepal', 'Nepal History'),
                      ('world', 'World History'),
                    ])
                      ChoiceChip(
                        label: AppText(entry.$2),
                        selected: region == entry.$1,
                        onSelected: (_) => change(() {
                          region = entry.$1;
                          selected = 0;
                          period = 'all';
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final option in ['Timeline', 'Historical maps'])
                      ChoiceChip(
                        label: AppText(option),
                        selected: view == option,
                        onSelected: (_) => change(() => view = option),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (view == 'Timeline')
                  _timeline()
                else ...[
                  HistoricalMapViewer(
                    key: ValueKey(region),
                    map: (widget.data['maps'] as List)
                        .cast<Map<String, dynamic>>()
                        .firstWhere((m) => m['region'] == region),
                  ),
                  if (region == 'nepal') ...[
                    const SizedBox(height: 24),
                    const AppText(
                      'Explore historic places',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    LearningMap(
                      places: widget.library.places,
                      onLesson: widget.onRead,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _timeline() {
    final entries = events;
    if (entries.isEmpty) return const AppText('No events in this period.');
    final event = entries[selected.clamp(0, entries.length - 1)];
    final source =
        event['source'] ??
        widget.library.sources
            .where((s) => s['id'] == event['sourceId'])
            .firstOrNull?['url'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          'Select a milestone, or move along the timeline. Milestones are evenly spaced, not to a time scale.',
          style: TextStyle(height: 1.5),
        ),
        const SizedBox(height: 14),
        if (region == 'nepal')
          DropdownButtonFormField<String>(
            initialValue: period,
            isExpanded: true,
            itemHeight: null,
            decoration: const InputDecoration(
              labelText: 'Historical period',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                value: 'all',
                child: AppText('All periods'),
              ),
              for (final p in widget.library.historyPeriods)
                DropdownMenuItem(
                  value: p['id'],
                  child: AppText(
                    p['title'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                change(() {
                  period = value;
                  selected = 0;
                });
              }
            },
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(32) + 36,
          child: Scrollbar(
            controller: datesScroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: datesScroll,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < entries.length; i++)
                    Padding(
                      key: dateKeys.putIfAbsent(
                        '$region-${entries[i]['id']}',
                        () => GlobalKey(),
                      ),
                      padding: const EdgeInsets.only(right: 8, bottom: 12),
                      child: ChoiceChip(
                        label: AppText(entries[i]['date']),
                        selected: i == selected,
                        onSelected: (_) => selectMilestone(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (entries.length > 1)
          Slider(
            key: const ValueKey('history-milestone-slider'),
            min: 0,
            max: (entries.length - 1).toDouble(),
            divisions: entries.length - 1,
            value: selected.toDouble(),
            label: event['date'],
            semanticFormatterCallback: (value) =>
                entries[value.round()]['date'],
            onChanged: (value) => setState(() => selected = value.round()),
            onChangeEnd: (_) => selectMilestone(selected),
          ),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous milestone',
              onPressed: selected == 0
                  ? null
                  : () => selectMilestone(selected - 1),
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: AppText(
                '${selected + 1} / ${entries.length}',
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Next milestone',
              onPressed: selected == entries.length - 1
                  ? null
                  : () => selectMilestone(selected + 1),
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          child: Card(
            key: ValueKey('$region-${event['id']}'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    event['date'],
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.primary,
                    ),
                  ),
                  if (event['title'] != null)
                    AppText(
                      event['title'],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 12),
                  AppText(
                    event['text'],
                    style: const TextStyle(fontSize: 17, height: 1.6),
                  ),
                  if (event['scheduled'] == true) const AppText('Scheduled'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (event['lesson'] != null)
                        OutlinedButton(
                          onPressed: () => widget.onRead(event['lesson']),
                          child: const AppText('Read lesson'),
                        ),
                      FilledButton(
                        onPressed: busy ? null : () => practice(event),
                        child: const AppText('Quiz this milestone'),
                      ),
                      if (source != null)
                        TextButton.icon(
                          onPressed: () =>
                              const QuestionFacts(facts: [])
                                  .open(context, source),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const AppText('Read source'),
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
  }
}

class HistoricalMapViewer extends StatefulWidget {
  const HistoricalMapViewer({super.key, required this.map});
  final Map<String, dynamic> map;
  @override
  State<HistoricalMapViewer> createState() => _HistoricalMapViewerState();
}

class _HistoricalMapViewerState extends State<HistoricalMapViewer> {
  final transform = TransformationController();
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  void zoom(double factor) {
    final current = transform.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(1.0, 6.0);
    if (next == 1) {
      transform.value = Matrix4.identity();
      return;
    }
    transform.value = transform.value.clone()
      ..scaleByDouble(next / current, next / current, 1, 1);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(
        widget.map['title'],
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      AppText(widget.map['date']),
      const SizedBox(height: 8),
      AppText(widget.map['note'], style: const TextStyle(height: 1.5)),
      const SizedBox(height: 10),
      const AppText('Pinch or use the zoom buttons. Drag to explore the map.'),
      Wrap(
        spacing: 8,
        children: [
          IconButton(
            tooltip: 'Zoom in',
            onPressed: () => zoom(1.5),
            icon: const Icon(Icons.zoom_in),
          ),
          IconButton(
            tooltip: 'Zoom out',
            onPressed: () => zoom(1 / 1.5),
            icon: const Icon(Icons.zoom_out),
          ),
          TextButton(
            onPressed: () => transform.value = Matrix4.identity(),
            child: const AppText('Reset map'),
          ),
        ],
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: AppPalette.soft,
          child: SizedBox(
            height: 420,
            width: double.infinity,
            child: InteractiveViewer(
              transformationController: transform,
              minScale: 1,
              maxScale: 6,
              child: Image.asset(
                photoAsset(widget.map['path']),
                fit: BoxFit.contain,
                semanticLabel: widget.map['caption'],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      AppText(widget.map['caption'], style: const TextStyle(height: 1.5)),
      AppText(
        '${widget.map['author']} · ${widget.map['license']}',
        style: const TextStyle(fontSize: 12),
      ),
      TextButton.icon(
        onPressed: () => showPhoto(context, widget.map),
        icon: const Icon(Icons.info_outline),
        label: const AppText('Map source & credit'),
      ),
    ],
  );
}
