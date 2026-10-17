import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'design.dart';
import 'facts.dart';
import 'language.dart';
import 'learning_library.dart';

/// Equal-spaced milestones, with alternating annotations like a classroom timeline.
class ChronicleTimeline extends StatefulWidget {
  const ChronicleTimeline({
    super.key,
    required this.library,
    required this.onRead,
  });
  final LearningLibrary library;
  final void Function(String lesson) onRead;
  @override
  State<ChronicleTimeline> createState() => _ChronicleTimelineState();
}

class _ChronicleTimelineState extends State<ChronicleTimeline> {
  final scroll = ScrollController();
  String period = 'all';
  static const colors = [
    Color(0xFFFFB789),
    Color(0xFFF8A1AB),
    Color(0xFFFFCCAB),
    Color(0xFFF0E9A5),
    Color(0xFFBFE0B5),
    Color(0xFFB8D8F4),
  ];
  @override
  void initState() {
    super.initState();
    scroll.addListener(update);
  }

  void update() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    scroll.removeListener(update);
    scroll.dispose();
    super.dispose();
  }

  void move(int direction) {
    if (!scroll.hasClients) return;
    final target =
        (scroll.offset + direction * scroll.position.viewportDimension * .85)
            .clamp(0.0, scroll.position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(target);
    } else {
      scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  double textHeight(String text, TextStyle style, double width) {
    if (RegExp(r'[\u0900-\u097F]').hasMatch(tr(context, text))) {
      style = style.copyWith(
        letterSpacing: 0,
        height: math.max(style.height ?? 1.5, 1.4),
      );
    }
    final painter = TextPainter(
      text: TextSpan(text: tr(context, text), style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final all = (widget.library.chronicle['timeline'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final events = all
        .where((e) => period == 'all' || e['periodId'] == period)
        .toList();
    final base = Theme.of(context).textTheme.bodyMedium!;
    final dateStyle = base.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      height: 1.25,
      color: AppPalette.ink,
    );
    final bodyStyle = base.copyWith(
      fontSize: 14,
      height: 1.5,
      color: AppPalette.ink,
    );
    const width = 224.0, textWidth = 184.0;
    final actionStyle = bodyStyle.copyWith(
      fontSize: 12,
      color: AppPalette.primary,
    );
    final scheduledStyle = bodyStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: AppPalette.primary,
    );
    final actionHeight = math.max(
      48.0,
      textHeight('Read lesson', actionStyle, textWidth - 48) + 16,
    );
    final cardHeight = events.fold<double>(
      220,
      (height, event) => math.max(
        height,
        textHeight(event['date'], dateStyle, textWidth) +
            textHeight(event['text'], bodyStyle, textWidth) +
            (event['scheduled'] == true
                ? textHeight('Scheduled', scheduledStyle, textWidth) + 8
                : 0) +
            actionHeight +
            40 +
            MediaQuery.textScalerOf(context).scale(16),
      ),
    );
    final half = cardHeight + 40, chartHeight = half * 2 + 12;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const AppText(
          'Nepal through the dates',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const AppText(
          'Follow the line from the earliest evidence to recent events.',
          style: TextStyle(height: 1.5),
        ),
        const SizedBox(height: 16),
        Semantics(
          container: true,
          child: DropdownButtonFormField<String>(
            itemHeight: null,
            initialValue: period,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, 'Choose a period'),
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: 'all', child: AppText('All periods')),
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
              if (value == null) return;
              if (scroll.hasClients) scroll.jumpTo(0);
              setState(() => period = value);
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AppText(
                'Swipe or use the arrows to explore.',
                style: TextStyle(fontSize: 12, color: AppPalette.muted),
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Previous dates'),
              onPressed: scroll.hasClients && scroll.offset > 1
                  ? () => move(-1)
                  : null,
              icon: const Icon(Icons.arrow_back),
            ),
            IconButton(
              tooltip: tr(context, 'Next dates'),
              onPressed:
                  !scroll.hasClients ||
                      scroll.offset < scroll.position.maxScrollExtent - 1
                  ? () => move(1)
                  : null,
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppPalette.line),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Scrollbar(
              controller: scroll,
              thumbVisibility: true,
              interactive: true,
              child: SingleChildScrollView(
                key: const ValueKey('dated-timeline-scroll'),
                controller: scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < events.length; i++)
                      SizedBox(
                        width: width,
                        height: chartHeight,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: half - 1.5,
                              child: const SizedBox(
                                height: 3,
                                child: ColoredBox(color: AppPalette.ink),
                              ),
                            ),
                            Positioned(
                              left: 26,
                              top: i.isEven ? cardHeight : half,
                              bottom: i.isEven
                                  ? chartHeight - half
                                  : chartHeight - half - 40,
                              child: const SizedBox(
                                width: 1.5,
                                child: ColoredBox(color: AppPalette.ink),
                              ),
                            ),
                            Positioned(
                              left: 12,
                              top: half - 14,
                              child: ExcludeSemantics(
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        colors[all.indexOf(events[i]) %
                                            colors.length],
                                    border: Border.all(
                                      color: AppPalette.ink,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 26,
                              right: 14,
                              top: i.isEven ? 0 : half + 40,
                              height: cardHeight,
                              child: Semantics(
                                sortKey: OrdinalSortKey(i.toDouble()),
                                container: true,
                                explicitChildNodes: true,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      events[i]['date'],
                                      style: dateStyle,
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      height: 2,
                                      color:
                                          colors[all.indexOf(events[i]) %
                                              colors.length],
                                    ),
                                    const SizedBox(height: 10),
                                    if (events[i]['scheduled'] == true) ...[
                                      AppText(
                                        'Scheduled',
                                        style: scheduledStyle,
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    AppText(
                                      events[i]['text'],
                                      style: bodyStyle,
                                    ),
                                    const Spacer(),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextButton(
                                            onPressed: () => widget.onRead(
                                              events[i]['lesson'],
                                            ),
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              alignment: Alignment.centerLeft,
                                            ),
                                            child: AppText(
                                              'Read lesson',
                                              style: actionStyle,
                                            ),
                                          ),
                                        ),
                                        if (widget.library.sources
                                                .where(
                                                  (s) =>
                                                      s['id'] ==
                                                      events[i]['sourceId'],
                                                )
                                                .firstOrNull
                                            case final source?)
                                          IconButton(
                                            tooltip: tr(context, 'Read source'),
                                            icon: const Icon(
                                              Icons.open_in_new,
                                              size: 17,
                                            ),
                                            onPressed: () =>
                                                const QuestionFacts(
                                                  facts: [],
                                                ).open(context, source['url']),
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
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const AppText(
          'Dates are in order. Distances between markers are not to scale.',
          style: TextStyle(fontSize: 12, color: AppPalette.muted, height: 1.5),
        ),
      ],
    );
  }
}
