import 'package:flutter/material.dart';

import 'language.dart';

/// Same defaults as the database. Unknown historical details stay null.
Map<String, dynamic> withQuestionMetadata(
  Map<String, dynamic> question, [
  Map<String, dynamic> reviewed = const {},
]) => {
  'difficulty': 1,
  'interestingFact': (question['facts'] as List?)?.firstOrNull?['text'],
  'yearDate': null,
  'relatedPerson': null,
  'relatedPlace': null,
  'hint': null,
  'xpReward': 10,
  ...question,
  ...reviewed,
  if (question['category'] == 'custom') 'xpReward': 0,
};

class QuestionHint extends StatelessWidget {
  const QuestionHint({super.key, required this.question});
  final Map<String, dynamic> question;
  @override
  Widget build(BuildContext context) {
    final hint = question['hint'] as String?;
    if (hint == null || hint.trim().isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      key: ValueKey('hint-${question['id']}'),
      tilePadding: EdgeInsets.zero,
      leading: const Icon(Icons.lightbulb_outline),
      title: const AppText('Show hint'),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Align(alignment: Alignment.centerLeft, child: AppText(hint)),
        ),
      ],
    );
  }
}

/// These details can reveal an answer, so mount only after grading.
class QuestionContext extends StatelessWidget {
  const QuestionContext({super.key, required this.question});
  final Map<String, dynamic> question;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final entry in const {
        'yearDate': 'Year / date',
        'relatedPerson': 'Related person',
        'relatedPlace': 'Related place',
      }.entries)
        if ((question[entry.key] as String?)?.trim().isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AppText(
              '${tr(context, entry.value)}: ${tr(context, question[entry.key])}',
            ),
          ),
      if ((question['interestingFact'] as String?)?.trim().isNotEmpty == true &&
          !(question['facts'] as List? ?? []).any(
            (f) => f['text'] == question['interestingFact'],
          ))
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AppText(
            '${tr(context, 'Interesting fact')}: ${tr(context, question['interestingFact'])}',
          ),
        ),
    ],
  );
}
