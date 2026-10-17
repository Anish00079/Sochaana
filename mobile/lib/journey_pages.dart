import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design.dart';
import 'language.dart';
import 'learning_library.dart';
import 'learning_pages.dart';
import 'photos.dart';
import 'progress.dart';

Widget _title(String text, {double size = 25}) => Semantics(
  header: true,
  child: AppText(
    text,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: AppPalette.ink,
      height: 1.3,
    ),
  ),
);

Widget _progress({required double value, double minHeight = 3}) => Semantics(
  container: true,
  child: LinearProgressIndicator(value: value, minHeight: minHeight),
);

Widget _frame(List<Widget> children) => ListView(
  padding: const EdgeInsets.all(20),
  children: [
    Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  ],
);

class PathSummary extends StatelessWidget {
  const PathSummary({
    super.key,
    required this.library,
    required this.route,
    required this.onTap,
  });
  final LearningLibrary library;
  final Map<String, dynamic> route;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final lessons = library.routeLessons(route['id']);
    final done = lessons
        .where((l) => library.finished.contains(l['id']))
        .length;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          title: AppText(
            route['title'],
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(route['summary'], style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 5),
              AppText(
                '$done of ${lessons.length} lessons read',
                style: const TextStyle(fontSize: 12, color: AppPalette.muted),
              ),
            ],
          ),
          trailing: const Icon(Icons.arrow_forward, size: 18),
          onTap: onTap,
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class LearningPathPage extends StatelessWidget {
  const LearningPathPage({
    super.key,
    required this.library,
    required this.pathId,
    required this.photos,
    required this.onPractice,
  });
  final LearningLibrary library;
  final String pathId;
  final List<Map<String, dynamic>> photos;
  final LessonPractice onPractice;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: library,
    builder: (context, _) {
      final route = library.routes.firstWhere((r) => r['id'] == pathId);
      final lessons = library.routeLessons(pathId);
      final count = lessons
          .where((l) => library.finished.contains(l['id']))
          .length;
      void open(Map<String, dynamic> lesson) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LearningReader(
            library: library,
            lesson: lesson,
            photos: photos,
            onPractice: onPractice,
          ),
        ),
      );
      return Scaffold(
        appBar: const AppHeader(title: AppText('Learning path')),
        body: _frame([
          _title(route['title'], size: 28),
          const SizedBox(height: 10),
          AppText(route['summary']),
          const SizedBox(height: 16),
          AppText('$count of ${lessons.length} lessons read'),
          const SizedBox(height: 8),
          _progress(value: count / lessons.length, minHeight: 3),
          const SizedBox(height: 16),
          const AppText(
            'Follow the order or choose any lesson. Nothing is locked.',
            style: TextStyle(color: AppPalette.muted, fontSize: 13),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < lessons.length; i++) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: AppPalette.soft,
                foregroundColor: AppPalette.ink,
                child: library.finished.contains(lessons[i]['id'])
                    ? const Icon(Icons.check, size: 20)
                    : Text('${i + 1}'),
              ),
              title: AppText(
                (route['steps'] as List)[i]['title'],
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: AppText(lessons[i]['title']),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(lessons[i]),
            ),
            const Divider(height: 1),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => onPractice(
              lessons
                  .expand((l) => (l['chapters'] as List).cast<String>())
                  .toSet()
                  .toList(),
            ),
            icon: const Icon(Icons.quiz_outlined),
            label: const AppText('Practise this path'),
          ),
          if (pathId == 'history') ...[
            const SizedBox(height: 32),
            _title('Place events in time'),
            const SizedBox(height: 8),
            const AppText(
              'Dates use BCE/CE. A timeline is a guide, not a complete account.',
            ),
            for (final event in library.timeline)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                title: AppText(
                  event['year'],
                  style: const TextStyle(
                    color: AppPalette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title(event['title'], size: 17),
                    const SizedBox(height: 4),
                    AppText(event['text']),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _openSource(context, event['source']),
                          icon: const Icon(Icons.open_in_new, size: 14),
                          label: const AppText('Read source'),
                        ),
                        if (library.lessonForChapter(event['chapter'])
                            case final lesson?)
                          TextButton(
                            onPressed: () => open(lesson),
                            child: const AppText('Read related lesson'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
          if (pathId == 'history' || pathId == 'mythology') ...[
            const SizedBox(height: 24),
            _title('Connect the places'),
            const SizedBox(height: 12),
            LearningMap(
              places: library.places,
              onLesson: (id) {
                final lesson = library.byId(id);
                if (lesson != null) open(lesson);
              },
            ),
          ],
        ]),
      );
    },
  );
}

Future<void> _openSource(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: AppText(
          'Could not open source. Check your connection and try again.',
        ),
      ),
    );
  }
}

class LearningMap extends StatefulWidget {
  const LearningMap({super.key, required this.places, required this.onLesson});
  final List<Map<String, dynamic>> places;
  final ValueChanged<String> onLesson;
  @override
  State<LearningMap> createState() => _LearningMapState();
}

class _LearningMapState extends State<LearningMap> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    if (widget.places.isEmpty) return const SizedBox.shrink();
    final p = widget.places[selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          'Approximate location guide. No political borders or travel routes are shown.',
          style: TextStyle(fontSize: 12, color: AppPalette.muted),
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: SizedBox(
            height: 240,
            width: double.infinity,
            child: CustomPaint(
              painter: _PlacesPainter(widget.places, selected),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < widget.places.length; i++)
              ChoiceChip(
                label: AppText(
                  '${i + 1}. ${tr(context, widget.places[i]['name'])}',
                ),
                selected: i == selected,
                onSelected: (_) => setState(() => selected = i),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _title(p['name'], size: 20),
        const SizedBox(height: 6),
        AppText(p['detail']),
        Wrap(
          spacing: 10,
          children: [
            TextButton(
              onPressed: () => widget.onLesson(p['lesson']),
              child: const AppText('Read related lesson'),
            ),
            TextButton.icon(
              onPressed: () => _openSource(context, p['source']),
              icon: const Icon(Icons.open_in_new, size: 14),
              label: const AppText('Read source'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlacesPainter extends CustomPainter {
  _PlacesPainter(this.places, this.selected);
  final List<Map<String, dynamic>> places;
  final int selected;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      Paint()..color = AppPalette.soft,
    );
    final line = Paint()
      ..color = AppPalette.line
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * i / 5, 16),
        Offset(size.width * i / 5, size.height - 16),
        line,
      );
    }
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(16, size.height * i / 4),
        Offset(size.width - 16, size.height * i / 4),
        line,
      );
    }
    void text(String s, Offset at, Color color) {
      final t = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'NotoSans',
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, at - Offset(t.width / 2, t.height / 2));
    }

    text('N ↑', Offset(size.width - 30, 18), AppPalette.muted);
    for (var i = 0; i < places.length; i++) {
      final p = places[i];
      final point = Offset(
        24 + ((p['lon'] as num) - 81.5) / 5 * (size.width - 48),
        size.height -
            24 -
            ((p['lat'] as num) - 26.3) / 3.6 * (size.height - 48),
      );
      canvas.drawCircle(
        point,
        i == selected ? 15 : 12,
        Paint()..color = i == selected ? AppPalette.accent : AppPalette.ink,
      );
      text('${i + 1}', point, Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _PlacesPainter old) =>
      old.selected != selected || old.places != places;
}

class ProgressHub extends StatelessWidget {
  const ProgressHub({
    super.key,
    this.onLeaderboard,
    required this.library,
    required this.progress,
    required this.questions,
    required this.topics,
    required this.matchesCategory,
    required this.onReview,
    required this.onLearn,
    required this.onTopic,
  });
  final VoidCallback? onLeaderboard;
  final LearningLibrary library;
  final PracticeProgress progress;
  final List<Map<String, dynamic>> questions;
  final List<(String, String)> topics;
  final bool Function(Map<String, dynamic>, String) matchesCategory;
  final VoidCallback onReview, onLearn;
  final ValueChanged<String> onTopic;
  @override
  Widget build(BuildContext context) => _frame([
    _title('Your progress', size: 28),
    if (onLeaderboard != null)
      TextButton.icon(
        onPressed: onLeaderboard,
        icon: const Icon(Icons.emoji_events_outlined),
        label: const AppText('Leaderboard'),
      ),
    const SizedBox(height: 8),
    const AppText(
      'Reading and practice are tracked separately. You can learn at your own pace.',
      style: TextStyle(color: AppPalette.muted),
    ),
    const SizedBox(height: 22),
    Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Reading', size: 20),
            const SizedBox(height: 10),
            AppText(
              '${library.finished.length} of ${library.lessons.length} lessons read',
            ),
            const SizedBox(height: 8),
            _progress(
              value: library.finished.length / library.lessons.length,
              minHeight: 3,
            ),
            TextButton(
              onPressed: onLearn,
              child: const AppText('Continue learning'),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 20),
    _title('Practice', size: 21),
    const SizedBox(height: 10),
    AppText(
      '${progress.mastered.difference(progress.mistakes).length} questions answered correctly',
    ),
    AppText('${progress.mistakes.length} questions to revisit'),
    const SizedBox(height: 10),
    OutlinedButton.icon(
      onPressed: onReview,
      icon: const Icon(Icons.replay),
      label: const AppText('Review my mistakes'),
    ),
    const SizedBox(height: 24),
    _title('Progress by topic', size: 21),
    const SizedBox(height: 6),
    const AppText(
      'A correct answer clears a question from review. A later mistake brings it back.',
      style: TextStyle(fontSize: 13, color: AppPalette.muted),
    ),
    const SizedBox(height: 12),
    for (final topic in topics)
      Builder(
        builder: (context) {
          final ids = questions
              .where((q) => matchesCategory(q, topic.$1))
              .map((q) => q['id'])
              .toSet();
          if (ids.isEmpty) return const SizedBox.shrink();
          final correct = progress.mastered
              .difference(progress.mistakes)
              .intersection(ids.cast<String>())
              .length;
          final missed = progress.mistakes
              .intersection(ids.cast<String>())
              .length;
          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                title: AppText(topic.$2),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      '$correct of ${ids.length} answered correctly',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    _progress(value: correct / ids.length, minHeight: 3),
                    if (missed > 0)
                      AppText(
                        '$missed to revisit',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onTopic(topic.$1),
              ),
              const Divider(height: 1),
            ],
          );
        },
      ),
    const SizedBox(height: 24),
    const AppText(
      'Progress is saved on this device.',
      style: TextStyle(fontSize: 12, color: AppPalette.muted),
    ),
  ]);
}

class MistakeReviewPage extends StatelessWidget {
  const MistakeReviewPage({
    super.key,
    required this.questions,
    required this.progress,
    required this.changes,
    required this.library,
    required this.onLesson,
    required this.onPractice,
  });
  final List<Map<String, dynamic>> questions;
  final PracticeProgress Function() progress;
  final Listenable changes;
  final LearningLibrary library;
  final ValueChanged<Map<String, dynamic>> onLesson;
  final VoidCallback onPractice;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: changes,
    builder: (context, _) {
      final missed = questions
          .where((q) => progress().mistakes.contains(q['id']))
          .toList();
      return Scaffold(
        appBar: const AppHeader(title: AppText('Review my mistakes')),
        body: _frame([
          _title(
            missed.isEmpty
                ? 'Nothing to review yet'
                : 'Learn from your last attempts',
            size: 26,
          ),
          const SizedBox(height: 10),
          AppText(
            missed.isEmpty
                ? 'Questions you miss will appear here with explanations and reading links.'
                : 'Read the explanation, revisit the lesson, then try again.',
          ),
          if (missed.isNotEmpty) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onPractice,
              icon: const Icon(Icons.replay),
              label: const AppText('Practise missed questions'),
            ),
          ],
          const SizedBox(height: 18),
          for (final q in missed)
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title(q['prompt'], size: 18),
                    const SizedBox(height: 10),
                    AppText(
                      'Correct answer: ${tr(context, q['choices'][q['correct']])}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    AppText(q['explanation']),
                    if (library.lessonForChapter(q['category'])
                        case final lesson?)
                      TextButton.icon(
                        onPressed: () => onLesson(lesson),
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: const AppText('Read related lesson'),
                      ),
                    if ((q['source'] as String? ?? '').startsWith('https://'))
                      TextButton.icon(
                        onPressed: () => _openSource(context, q['source']),
                        icon: const Icon(Icons.open_in_new, size: 14),
                        label: const AppText('Read source'),
                      ),
                  ],
                ),
              ),
            ),
        ]),
      );
    },
  );
}

class LessonContext extends StatelessWidget {
  const LessonContext({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(top: 20),
    decoration: BoxDecoration(
      border: Border.all(color: AppPalette.line),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          data['kind'],
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppPalette.accent,
          ),
        ),
        if (data['period'] case final String period) ...[
          const SizedBox(height: 6),
          AppText(period),
        ],
        if ((data['people'] as List).isNotEmpty) ...[
          const SizedBox(height: 10),
          const AppText(
            'People & communities',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          AppText(
            (data['people'] as List).map((s) => tr(context, s)).join(' · '),
          ),
        ],
        if ((data['places'] as List).isNotEmpty) ...[
          const SizedBox(height: 10),
          const AppText(
            'Places',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          AppText(
            (data['places'] as List).map((s) => tr(context, s)).join(' · '),
          ),
        ],
        const SizedBox(height: 10),
        AppText(
          data['note'],
          style: const TextStyle(
            fontSize: 13,
            height: 1.6,
            color: AppPalette.muted,
          ),
        ),
      ],
    ),
  );
}

class PhotoStudy extends StatefulWidget {
  const PhotoStudy({
    super.key,
    required this.photos,
    required this.path,
    required this.annotations,
  });
  final List<Map<String, dynamic>> photos, annotations;
  final String path;
  @override
  State<PhotoStudy> createState() => _PhotoStudyState();
}

class _PhotoStudyState extends State<PhotoStudy> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final photo = widget.photos.firstWhere((p) => p['path'] == widget.path);
    final note = widget.annotations[selected];
    final rect = (note['rect'] as List).cast<num>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final h =
                box.maxWidth *
                (photo['height'] as num) /
                (photo['width'] as num);
            return Stack(
              children: [
                HeritagePhoto(
                  photos: widget.photos,
                  path: widget.path,
                  height: h,
                ),
                Positioned(
                  left: rect[0] * box.maxWidth,
                  top: rect[1] * h,
                  width: rect[2] * box.maxWidth,
                  height: rect[3] * h,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppPalette.ink.withValues(alpha: 0.15),
                            spreadRadius: 2,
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
        const SizedBox(height: 8),
        const AppText(
          'Look closely',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < widget.annotations.length; i++)
              ChoiceChip(
                label: AppText(widget.annotations[i]['title']),
                selected: selected == i,
                onSelected: (_) => setState(() => selected = i),
              ),
          ],
        ),
        const SizedBox(height: 10),
        AppText(
          note['text'],
          style: const TextStyle(fontSize: 14, height: 1.6),
        ),
        const SizedBox(height: 8),
        const AppText(
          'Annotations identify visible features. Open the photograph for an unobstructed view and credits.',
          style: TextStyle(fontSize: 12, color: AppPalette.muted),
        ),
      ],
    );
  }
}
