import 'design.dart';
import 'language.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'photos.dart';
import 'quiz_rules.dart';

const adventureColors = [
  Color(0xFFDAF0DF),
  Color(0xFFFFE5CB),
  Color(0xFFE8E0FA),
  Color(0xFFDDF1F4),
];

class ExploreHero extends StatelessWidget {
  const ExploreHero({super.key, required this.photos, required this.greeting});
  final List<Map<String, dynamic>> photos;
  final String greeting;

  Widget postcard(String path, String label, double angle) => Transform.rotate(
    angle: angle,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x25254130),
            blurRadius: 12,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeritagePhoto(
            photos: photos,
            path: path,
            height: 125,
            showCaption: false,
          ),
          const SizedBox(height: 8),
          AppText(
            label,
            style: const TextStyle(
              color: AppPalette.ink,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: const LinearGradient(
        colors: [Color(0xFFDAEED7), Color(0xFFF3E8B5)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: CustomPaint(
      painter: const CelebrationPainter(subtle: true),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final words = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  greeting,
                  style: const TextStyle(
                    color: Color(0xFF536A6D),
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                const AppText(
                  'A little curious?\nLet’s explore Nepal.',
                  style: TextStyle(
                    fontSize: 33,
                    height: 1.08,
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                const AppText(
                  'Royal stories. Mountain magic.\nA new discovery with every answer.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Color(0xFF536A6D),
                  ),
                ),
                const SizedBox(height: 16),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AdventureBadge(
                      icon: Icons.bolt_rounded,
                      text: 'Up to 10 questions',
                      color: Color(0xFFFFF5C1),
                    ),
                    AdventureBadge(
                      icon: Icons.flag_rounded,
                      text: '60% to pass',
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            );
            final pictures = Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 3),
              child: Row(
                children: [
                  Expanded(
                    child: postcard(
                      '/media/photos/everest-sunset.jpg',
                      'Himalayan highs',
                      -.055,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: postcard(
                      '/media/photos/patan-evening.jpg',
                      'Timeless towns',
                      .055,
                    ),
                  ),
                ],
              ),
            );
            if (constraints.maxWidth > 700) {
              return Row(
                children: [
                  Expanded(child: words),
                  const SizedBox(width: 28),
                  Expanded(child: pictures),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [words, const SizedBox(height: 10), pictures],
            );
          },
        ),
      ),
    ),
  );
}

class AdventureBadge extends StatelessWidget {
  const AdventureBadge({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF536A6D)),
        const SizedBox(width: 5),
        AppText(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 11,
            color: AppPalette.ink,
          ),
        ),
      ],
    ),
  );
}

class ChapterAdventures extends StatefulWidget {
  const ChapterAdventures({
    super.key,
    required this.chapters,
    required this.photos,
    required this.mastered,
    required this.count,
    required this.onOpen,
  });
  final List<Map<String, dynamic>> chapters, photos;
  final int Function(String) mastered, count;
  final void Function(Map<String, dynamic>)? onOpen;

  @override
  State<ChapterAdventures> createState() => _ChapterAdventuresState();
}

class _ChapterAdventuresState extends State<ChapterAdventures> {
  int visibleCount = 12;
  List<Map<String, dynamic>> get chapters => widget.chapters;
  List<Map<String, dynamic>> get photos => widget.photos;
  int Function(String) get mastered => widget.mastered;
  int Function(String) get count => widget.count;
  void Function(Map<String, dynamic>)? get onOpen => widget.onOpen;
  @override
  void didUpdateWidget(covariant ChapterAdventures oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chapters.map((c) => c['id']).join('|') !=
        chapters.map((c) => c['id']).join('|')) {
      visibleCount = 12;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 720 ? 2 : 1;
      final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (var i = 0; i < math.min(chapters.length, visibleCount); i++)
                SizedBox(
                  width: width,
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onOpen == null ? null : () => onOpen!(chapters[i]),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 94,
                                  child: ExcludeSemantics(
                                    child: HeritagePhoto(
                                      photos: photos,
                                      path: chapters[i]['image'],
                                      height: 110,
                                      showCaption: false,
                                      interactive: false,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        chapters[i]['group'] == 'atlas'
                                            ? 'HISTORY ATLAS'
                                            : chapters[i]['group'] == 'trails'
                                            ? 'HISTORY TRAIL'
                                            : chapters[i]['group'] ==
                                                  'dynasties'
                                            ? 'DYNASTIES'
                                            : 'CHAPTER',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 1,
                                          color: Color(0xFF536A6D),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      AppText(
                                        chapters[i]['name'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 18,
                                          height: 1.2,
                                          color: AppPalette.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      AppText(
                                        chapters[i]['era'] ??
                                            chapters[i]['description'],
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF44594C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 13),
                            Row(
                              children: [
                                Expanded(
                                  child: AppText(
                                    '${count(chapters[i]['id'])} questions · ${mastered(chapters[i]['id'])} mastered',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF44594C),
                                    ),
                                  ),
                                ),
                                const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Colors.white,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: AppPalette.ink,
                                  ),
                                ),
                              ],
                            ),
                            if (mastered(chapters[i]['id']) > 0) ...[
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value:
                                    (mastered(chapters[i]['id']) /
                                            count(chapters[i]['id']))
                                        .clamp(0, 1),
                                minHeight: 5,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (visibleCount < chapters.length)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: OutlinedButton.icon(
                onPressed: () => setState(() => visibleCount += 12),
                icon: const Icon(Icons.expand_more),
                label: AppText(
                  'Show more chapters (${chapters.length - visibleCount} remaining)',
                ),
              ),
            ),
        ],
      );
    },
  );
}

class RoundScoreCard extends StatelessWidget {
  const RoundScoreCard({super.key, required this.result});
  final RoundResult result;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: result.passed ? const Color(0xFFDAF0DF) : const Color(0xFFFFE5CB),
      borderRadius: BorderRadius.circular(12),
    ),
    child: CustomPaint(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              result.passed
                  ? Icons.emoji_events_rounded
                  : Icons.explore_rounded,
              color: const Color(0xFFA66C17),
              size: 64,
            ),
            const SizedBox(height: 12),
            AppText(
              '${result.label}%',
              style: const TextStyle(
                fontSize: 56,
                height: 1,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
            ),
            const SizedBox(height: 10),
            AppText(
              result.passed
                  ? 'PASSED — great exploring!'
                  : 'Not passed yet — keep exploring!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppPalette.ink,
              ),
            ),
            const SizedBox(height: 8),
            AppText(
              'Pass mark: 60% · ${result.needed} of ${result.total} correct',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF44594C)),
            ),
          ],
        ),
      ),
    ),
  );
}

class CelebrationPainter extends CustomPainter {
  const CelebrationPainter({this.subtle = false});
  final bool subtle;
  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      const Color(0xFFDC755A),
      const Color(0xFF8B78C9),
      const Color(0xFFE6BA39),
      const Color(0xFF64B7B2),
    ];
    for (var i = 0; i < 22; i++) {
      final x = ((i * 67 + 17) % 101) / 100 * size.width;
      final y = ((i * 31 + 7) % 103) / 102 * size.height;
      if (x > size.width * .12 && x < size.width * .88) continue;
      final paint = Paint()
        ..color = colors[i % 4].withValues(alpha: subtle ? .32 : .65);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i * math.pi / 7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3, -6, 6, 12),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CelebrationPainter oldDelegate) =>
      subtle != oldDelegate.subtle;
}
