import 'language.dart';

import 'package:flutter/material.dart';

import 'discovery.dart';
import 'facts.dart';

class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({
    super.key,
    required this.library,
    required this.subjects,
    required this.onPractice,
  });
  final DiscoveryLibrary library;
  final List<(String, String)> subjects;
  final Future<void> Function(List<Map<String, dynamic>>) onPractice;
  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  final search = TextEditingController();
  final scroll = ScrollController();
  String? subject;
  bool savedOnly = false, playing = false;
  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void change(VoidCallback update) {
    setState(update);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> save(String id) async {
    try {
      await widget.library.toggle(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Could not save this fact. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> practice(List<DiscoveryEntry> visible) async {
    if (playing || visible.isEmpty) return;
    setState(() => playing = true);
    try {
      await widget.onPractice(visible.map((e) => e.question).toList());
    } finally {
      if (mounted) setState(() => playing = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.library,
    builder: (context, _) {
      final visible = widget.library.filter(
        query: search.text,
        subject: subject,
        savedOnly: savedOnly,
      );
      return Scaffold(
        appBar: AppHeader(title: const AppText('Fact Explorer')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            'Follow your curiosity.',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          const AppText(
                            'Read offline, save favourites, then quiz yourself. Source links open online.',
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: tr(context, 'Search facts'),
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: tr(context, 'Clear fact search'),
                                      icon: const Icon(Icons.close),
                                      onPressed: () => change(search.clear),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              FilterChip(
                                label: AppText(
                                  'Saved (${widget.library.savedCount})',
                                ),
                                avatar: const Icon(
                                  Icons.bookmark_outline,
                                  size: 18,
                                ),
                                selected: savedOnly,
                                onSelected: (v) => change(() => savedOnly = v),
                              ),
                              ChoiceChip(
                                label: const AppText('All topics'),
                                selected: subject == null,
                                onSelected: (_) => change(() => subject = null),
                              ),
                              for (final item in widget.subjects.where(
                                (s) => widget.library.entries.any(
                                  (e) => e.subject == s.$1,
                                ),
                              ))
                                ChoiceChip(
                                  label: AppText(item.$2),
                                  selected: subject == item.$1,
                                  onSelected: (_) =>
                                      change(() => subject = item.$1),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          AppText(
                            '${visible.length} ${visible.length == 1 ? 'fact' : 'facts'} to explore',
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: visible.isEmpty || playing
                                ? null
                                : () => practice(visible),
                            icon: const Icon(Icons.quiz_outlined),
                            label: AppText(
                              playing ? 'Opening quiz...' : 'Quiz these facts',
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (visible.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: AppText(
                                savedOnly && widget.library.savedCount == 0
                                    ? 'No saved facts yet. Browse all topics and tap a bookmark to start your collection.'
                                    : 'No facts match these filters. Try another word or topic.',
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
                        final entry = visible[index];
                        final saved = widget.library.isSaved(entry.id);
                        return Padding(
                          key: ValueKey(entry.id),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: AppText(
                                        entry.chapter,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: saved
                                        ? 'Remove saved fact'
                                        : 'Save fact',
                                    onPressed: widget.library.isSaving(entry.id)
                                        ? null
                                        : () => save(entry.id),
                                    icon: Icon(
                                      saved
                                          ? Icons.bookmark
                                          : Icons.bookmark_outline,
                                    ),
                                  ),
                                ],
                              ),
                              QuestionFacts(facts: [entry.fact]),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
