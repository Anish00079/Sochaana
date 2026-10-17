import 'language.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Facts appear after grading or in optional study and discovery screens.
class QuestionFacts extends StatelessWidget {
  const QuestionFacts({
    super.key,
    required this.facts,
    this.heading = 'Did you know?',
    this.onDismiss,
  });
  final List<dynamic> facts;
  final String heading;
  final VoidCallback? onDismiss;

  Future<void> open(BuildContext context, String link) async {
    try {
      if (await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      )) {
        return;
      }
    } catch (_) {
      // Some devices have no browser; the source remains available to copy.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const AppText('Could not open your browser.'),
        action: SnackBarAction(
          label: 'Copy link',
          onPressed: () => Clipboard.setData(ClipboardData(text: link)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final fact in facts)
        Card(
          semanticContainer: false,
          color: const Color(0xFFFFF3D6),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFF836000),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppText(
                        heading,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 19,
                        ),
                      ),
                    ),
                    if (onDismiss != null)
                      IconButton(
                        tooltip: tr(context, 'Dismiss discovery'),
                        onPressed: onDismiss,
                        icon: const Icon(Icons.close, size: 20),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                AppText(
                  fact['text'],
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => open(context, fact['url']),
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: AppText('Read ${fact['publisher'] ?? 'Wikipedia'}'),
                ),
                AppText(
                  [fact['attribution'], fact['license']]
                      .whereType<String>()
                      .where((value) => value.isNotEmpty)
                      .join(' · '),
                  style: const TextStyle(fontSize: 11),
                ),
                ExpansionTile(
                  internalAddSemanticForOnTap: true,
                  tilePadding: EdgeInsets.zero,
                  title: AppText(
                    fact['licenseUrl'] == null
                        ? 'About this source'
                        : 'Article & license',
                    style: const TextStyle(fontSize: 12),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(fact['title']),
                    if (fact['section'] != null) AppText(fact['section']),
                    SelectableText(
                      fact['revisionUrl'] ?? fact['url'],
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (fact['licenseUrl'] != null)
                      TextButton(
                        onPressed: () => open(context, fact['licenseUrl']),
                        child: AppText(fact['license']),
                      ),
                    AppText(
                      fact['sourceNote'] ?? 'Shortened and adapted for SochaaNaa! Facts are available offline; reading links need internet.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// A related fact appears after every third graded answer, without covering
/// the choices or Next button. There is no timer, focus trap or extra audio.
class AnswerDiscovery extends StatelessWidget {
  const AnswerDiscovery({
    super.key,
    required this.fact,
    required this.onDismiss,
  });
  final Map<String, dynamic> fact;
  final VoidCallback onDismiss;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, (1 - value) * 14),
        child: child,
      ),
    ),
    child: QuestionFacts(
      facts: [
        {...fact, 'text': fact['surprise'] ?? fact['text']},
      ],
      heading: 'A little discovery',
      onDismiss: onDismiss,
    ),
  );
}
