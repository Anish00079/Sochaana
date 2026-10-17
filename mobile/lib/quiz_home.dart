import 'package:flutter/material.dart';

import 'design.dart';
import 'language.dart';
import 'learning_library.dart';
import 'photos.dart';
import 'progress.dart';

class QuizHome extends StatelessWidget {
  const QuizHome({
    super.key,
    required this.library,
    required this.progress,
    required this.busy,
    required this.onPlay,
    required this.onTimed,
    required this.onReview,
    required this.onTopic,
    required this.onLearn,
    required this.onOpen,
    required this.count,
    this.sponsored,
    this.onRooms,
  });
  final LearningLibrary library;
  final PracticeProgress progress;
  final bool busy;
  final VoidCallback onPlay, onTimed, onReview, onLearn;
  final ValueChanged<String> onTopic;
  final ValueChanged<Map<String, dynamic>> onOpen;
  final int Function(String) count;
  final Widget? sponsored;
  final VoidCallback? onRooms;

  @override
  Widget build(BuildContext context) {
    final today = progress.answersToday(DateTime.now());
    final streak = progress.visibleStreak(DateTime.now());
    final next = library.suggested;
    final continuing =
        next != null &&
        next['id'] == library.lastId &&
        !library.finished.contains(next['id']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    _stat(
                      Icons.local_fire_department_rounded,
                      '$streak',
                      'Day streak',
                      const Color(0xFFB44627),
                    ),
                    _stat(
                      Icons.check_circle_outline,
                      '${progress.mastered.length}',
                      'Correct answers',
                      AppPalette.ink,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppPalette.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppText(
                                  'QUIZ TIME',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                    color: Color(0xFFE4EAFF),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Semantics(
                                  header: true,
                                  child: const AppText(
                                    'Think you know Nepal?',
                                    style: TextStyle(
                                      fontSize: 29,
                                      height: 1.15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.asset(
                                'assets/logo.png',
                                width: 66,
                                height: 66,
                                cacheWidth:
                                    (66 *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .ceil(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      const AppText(
                        'A little history. A little surprise. Your next 10 questions are ready.',
                        style: TextStyle(color: Color(0xFFE4EAFF), height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppPalette.primary,
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                              horizontal: 20,
                            ),
                          ),
                          onPressed: busy ? null : onPlay,
                          icon: const Icon(Icons.play_arrow_rounded, size: 26),
                          label: AppText(
                            busy ? 'Getting ready…' : 'Play now',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Center(
                        child: AppText(
                          '10 questions · 60% to pass',
                          style: TextStyle(
                            color: Color(0xFFE4EAFF),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: today >= 10 ? const Color(0xFFE4EEE5) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppPalette.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            today >= 10 ? Icons.task_alt : Icons.flag_outlined,
                            size: 19,
                            color: AppPalette.ink,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AppText(
                              today >= 10
                                  ? 'Daily goal complete!'
                                  : 'Today’s play goal',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          AppText(
                            '${today.clamp(0, 10)} / 10',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Semantics(
                        container: true,
                        label: tr(context, 'Answer 10 questions today'),
                        child: LinearProgressIndicator(
                          value: (today / 10).clamp(0, 1),
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 7),
                      AppText(
                        today >= 10
                            ? 'Keep playing or come back for tomorrow’s goal.'
                            : 'Answer 10 questions today',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, box) {
                    final cards = [
                      _mode(
                        'Timed challenge',
                        '30 seconds to 5 minutes',
                        Icons.timer_outlined,
                        AppPalette.soft,
                        busy ? null : onTimed,
                      ),
                      _mode(
                        'Review my mistakes',
                        'Retry the questions you missed',
                        Icons.replay_rounded,
                        AppPalette.soft,
                        busy ? null : onReview,
                      ),
                    ];
                    if (box.maxWidth < 400 ||
                        MediaQuery.textScalerOf(context).scale(14) > 19) {
                      return Column(
                        children: [
                          cards[0],
                          const SizedBox(height: 10),
                          cards[1],
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 10),
                          Expanded(child: cards[1]),
                        ],
                      ),
                    );
                  },
                ),
                if (onRooms != null) ...[
                  const SizedBox(height: 12),
                  _mode(
                    'Friends & classroom',
                    '1v1 challenges and teacher-hosted quizzes',
                    Icons.groups_rounded,
                    AppPalette.soft,
                    busy ? null : onRooms,
                  ),
                ],
                const SizedBox(height: 26),
                _heading('Pick your challenge'),
                const SizedBox(height: 5),
                const AppText(
                  'One topic. Ten chances to surprise yourself.',
                  style: TextStyle(color: AppPalette.muted),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, box) {
                    final columns = box.maxWidth >= 680
                        ? 4
                        : MediaQuery.textScalerOf(context).scale(14) > 19
                        ? 1
                        : 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final topic in const [
                          (
                            'history',
                            'History',
                            '/media/photos/patan-evening.jpg',
                          ),
                          (
                            'world-history',
                            'World History',
                            '/media/photos/world-apollo.jpg',
                          ),
                          (
                            'geography',
                            'Geography',
                            '/media/photos/everest-sunset.jpg',
                          ),
                          (
                            'mythology',
                            'Mythology & folklore',
                            '/media/photos/myth-vishnu.jpg',
                          ),
                          (
                            'nature',
                            'Nature & wildlife',
                            '/media/photos/myth-gosaikunda.jpg',
                          ),
                        ])
                          if (count(topic.$1) > 0)
                            SizedBox(
                              width:
                                  (box.maxWidth - (columns - 1) * 12) / columns,
                              child: Semantics(
                                button: true,
                                label:
                                    '${tr(context, 'Play topic')}: ${tr(context, topic.$2)}',
                                onTap: busy ? null : () => onTopic(topic.$1),
                                child: ExcludeSemantics(
                                  child: Material(
                                    color: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      side: const BorderSide(
                                        color: AppPalette.line,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: busy
                                          ? null
                                          : () => onTopic(topic.$1),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Image.asset(
                                            photoAsset(topic.$3),
                                            height: 86,
                                            cacheWidth:
                                                (((box.maxWidth -
                                                                (columns - 1) *
                                                                    12) /
                                                            columns) *
                                                        MediaQuery.devicePixelRatioOf(
                                                          context,
                                                        ))
                                                    .ceil(),
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            excludeFromSemantics: true,
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: AppText(
                                                    topic.$2,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.arrow_forward,
                                                  size: 18,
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
                            ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Divider(),
                ?sponsored,
                const SizedBox(height: 12),
                _heading(continuing ? 'Continue learning' : 'Between rounds'),
                if (next != null) ...[
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        photoAsset(next['image']),
                        width: 56,
                        height: 64,
                        cacheHeight:
                            (64 * MediaQuery.devicePixelRatioOf(context))
                                .ceil(),
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                    title: AppText(
                      next['title'],
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: AppText(
                      continuing
                          ? 'Section ${library.position(next['id']) + 1} of ${(next['sections'] as List).length}'
                          : next['subtitle'],
                    ),
                    onTap: () => onOpen(next),
                  ),
                  if (continuing)
                    Semantics(
                      container: true,
                      child: LinearProgressIndicator(
                        value:
                            library.position(next['id']) /
                            (next['sections'] as List).length,
                        minHeight: 3,
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => onOpen(next),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: AppText(
                      continuing ? 'Resume lesson' : 'Read the next lesson',
                    ),
                  ),
                ],
                TextButton(
                  onPressed: onLearn,
                  child: const AppText('Explore learning paths'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heading(String text) => Semantics(
    header: true,
    child: AppText(
      text,
      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
    ),
  );
  Widget _stat(IconData icon, String value, String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 6),
      AppText(
        value,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: AppText(
          label,
          style: const TextStyle(fontSize: 12, color: AppPalette.muted),
        ),
      ),
    ],
  );
  Widget _mode(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback? onTap,
  ) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppPalette.line),
      borderRadius: BorderRadius.circular(10),
    ),
    // The whole row is a touch target.
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 23, color: AppPalette.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AppText(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20, color: AppPalette.muted),
          ],
        ),
      ),
    ),
  );
}
