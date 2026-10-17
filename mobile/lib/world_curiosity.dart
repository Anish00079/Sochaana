import 'package:flutter/material.dart';

import 'design.dart';
import 'language.dart';
import 'photos.dart';

/// Open reflection prompts never enter scoring, mastery or leaderboards.
class WorldCuriosityPage extends StatefulWidget {
  const WorldCuriosityPage({
    super.key,
    required this.topics,
    required this.questions,
    required this.photos,
    required this.onPractice,
  });
  final List<Map<String, dynamic>> topics, questions, photos;
  final ValueChanged<List<Map<String, dynamic>>> onPractice;

  @override
  State<WorldCuriosityPage> createState() => _WorldCuriosityPageState();
}

class _WorldCuriosityPageState extends State<WorldCuriosityPage> {
  final search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> prompts(Map<String, dynamic> topic) {
    final all = (topic['prompts'] as List).cast<Map<String, dynamic>>();
    if ((topic['title'] as String).toLowerCase().contains(query)) return all;
    return all
        .where((p) => (p['prompt'] as String).toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.topics.where((t) => prompts(t).isNotEmpty).toList();
    final count = visible.fold<int>(0, (n, t) => n + prompts(t).length);
    return Scaffold(
      appBar: const AppHeader(title: AppText('Questions about our world')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppText(
                        'Stay curious.',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppText(
                        '${widget.topics.fold<int>(0, (n, t) => n + (t['prompts'] as List).length)} open questions · ${widget.topics.length} topics · ${widget.questions.length} quiz questions',
                      ),
                      const SizedBox(height: 12),
                      const AppText(
                        'Explore big questions, then test the foundations. Reflection prompts have no single marked answer; companion quizzes cover established concepts.',
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: widget.questions.isEmpty
                            ? null
                            : () => widget.onPractice(widget.questions),
                        icon: const Icon(Icons.quiz_outlined),
                        label: const AppText('Play World Knowledge'),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: search,
                        onChanged: (value) =>
                            setState(() => query = value.trim().toLowerCase()),
                        decoration: InputDecoration(
                          labelText: tr(context, 'Search topics and questions'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: tr(context, 'Clear search'),
                                  onPressed: () {
                                    search.clear();
                                    setState(() => query = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppText(
                        '$count reflection ${count == 1 ? 'prompt' : 'prompts'} in ${visible.length} ${visible.length == 1 ? 'topic' : 'topics'}',
                        style: const TextStyle(color: AppPalette.muted),
                      ),
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: AppText(
                            'No matching questions. Try another word or clear your search.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final topic = visible[index];
                    final matches = prompts(topic);
                    final quiz = widget.questions
                        .where((q) => q['topicId'] == topic['id'])
                        .toList();
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Semantics(
                        button: true,
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => WorldReflectionTopicPage(
                                topic: topic,
                                prompts: matches,
                                questions: quiz,
                                photos: widget.photos,
                                onPractice: widget.onPractice,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    photoAsset(topic['image']),
                                    width: 82,
                                    height: 82,
                                    fit: BoxFit.cover,
                                    semanticLabel:
                                        '${topic['title']} illustration',
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        topic['title'],
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      AppText(
                                        '${matches.length} ${matches.length == 1 ? 'reflection' : 'reflections'} · ${quiz.length} quiz questions',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppPalette.muted,
                                        ),
                                      ),
                                      if (query.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          matches.first['prompt'],
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorldReflectionTopicPage extends StatelessWidget {
  const WorldReflectionTopicPage({
    super.key,
    required this.topic,
    required this.prompts,
    required this.questions,
    required this.photos,
    required this.onPractice,
  });
  final Map<String, dynamic> topic;
  final List<Map<String, dynamic>> prompts, questions, photos;
  final ValueChanged<List<Map<String, dynamic>>> onPractice;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AppHeader(title: AppText('Explore a question')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: prompts.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeritagePhoto(
                    photos: photos,
                    path: topic['image'],
                    height: 190,
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    topic['title'],
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const AppText(
                    'Open questions for reflection. Some premises are debated or unresolved. Consider evidence, assumptions and alternative perspectives.',
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: questions.isEmpty
                        ? null
                        : () => onPractice(questions),
                    icon: const Icon(Icons.school_outlined),
                    label: AppText(
                      'Practice ${questions.length} foundation questions',
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            }
            final prompt = prompts[index - 1];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'REFLECTION ${prompt['sourceNumber']}',
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        color: AppPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      prompt['prompt'],
                      style: const TextStyle(fontSize: 18, height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
