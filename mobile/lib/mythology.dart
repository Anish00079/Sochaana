import 'design.dart';
import 'language.dart';

import 'package:flutter/material.dart';

import 'facts.dart';
import 'photos.dart';

const _plum = AppPalette.primary;
const _groups = {
  'gods': 'Gods & guardians',
  'goddesses': 'Goddesses',
  'stories': 'Sacred stories',
  'living': 'Living traditions',
};

class MythologyPage extends StatefulWidget {
  const MythologyPage({
    super.key,
    required this.guides,
    required this.photos,
    required this.onQuiz,
    required this.onPractice,
    this.loading = false,
  });

  final List<Map<String, dynamic>> guides, photos;
  final VoidCallback onQuiz;
  final void Function(String topic) onPractice;
  final bool loading;

  @override
  State<MythologyPage> createState() => _MythologyPageState();
}

class _MythologyPageState extends State<MythologyPage> {
  String? group;
  String search = '';
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void openGuide(Map<String, dynamic> guide) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MythologyGuidePage(
          guide: guide,
          photos: widget.photos,
          onPractice: () => widget.onPractice(guide['id'] as String),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.guides.where((g) {
      return (group == null || g['group'] == group) &&
          bilingualSearchText(
            [
              'name',
              'subtitle',
              'tradition',
              'place',
              'story',
            ].map((key) => g[key]?.toString() ?? ''),
          ).contains(search.trim().toLowerCase());
    }).toList();
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            key: const PageStorageKey('mythology-scroll'),
            padding: const EdgeInsets.all(20),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'Nepal Mythology',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: _plum,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const AppText(
                    'Sacred stories and living traditions.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: AppPalette.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  HeritagePhoto(
                    photos: widget.photos,
                    path: '/media/photos/myth-vishnu.jpg',
                    height: 190,
                    showCaption: false,
                  ),
                  const SizedBox(height: 8),
                  const AppText(
                    'Vishnu at Budhanilkantha · Tap the photograph for credits',
                    style: TextStyle(fontSize: 11, color: AppPalette.muted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.loading ? null : widget.onQuiz,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: AppText(
                      widget.loading
                          ? 'Getting ready…'
                          : 'Play a mythology quiz',
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    '${widget.guides.length} illustrated guides · Read and play offline',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppPalette.muted,
                    ),
                  ),
                ],
              ),
              const Divider(height: 36),
              const AppText(
                'Many communities, many tellings',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: _plum,
                ),
              ),
              const SizedBox(height: 6),
              const AppText(
                'Explore Hindu, Buddhist, Newar and Kirat traditions. Sacred accounts are presented as beliefs and folklore; versions vary by community. This is a starting collection, with more stories to discover.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: searchController,
                onChanged: (value) => setState(() => search = value),
                decoration: InputDecoration(
                  labelText: tr(context, 'Find a deity, story or place'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: tr(context, 'Clear search'),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            search = '';
                            searchController.clear();
                          }),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const AppText('All stories'),
                    selected: group == null,
                    onSelected: (_) => setState(() => group = null),
                  ),
                  for (final entry in _groups.entries)
                    ChoiceChip(
                      label: AppText(entry.value),
                      selected: group == entry.key,
                      onSelected: (_) => setState(() => group = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppText(
                '${visible.length} ${visible.length == 1 ? 'guide' : 'guides'}',
                style: const TextStyle(
                  color: _plum,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: AppText(
                    'No stories found. Try another name or choose All stories.',
                  ),
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 850
                      ? 3
                      : constraints.maxWidth >= 550
                      ? 2
                      : 1;
                  final width =
                      (constraints.maxWidth - (columns - 1) * 16) / columns;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final guide in visible)
                        SizedBox(
                          width: width,
                          child: Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  HeritagePhoto(
                                    photos: widget.photos,
                                    path: guide['image'],
                                    height: 190,
                                    showCaption: false,
                                    interactive: false,
                                  ),
                                  const SizedBox(height: 12),
                                  AppText(
                                    _groups[guide['group']]!.toUpperCase(),
                                    style: const TextStyle(
                                      color: _plum,
                                      fontSize: 10,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AppText(
                                    guide['name'],
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  AppText(
                                    guide['subtitle'],
                                    style: const TextStyle(height: 1.4),
                                  ),
                                  const SizedBox(height: 12),
                                  TextButton.icon(
                                    onPressed: () => openGuide(guide),
                                    icon: const Icon(
                                      Icons.menu_book_outlined,
                                      size: 18,
                                    ),
                                    label: AppText(
                                      'Discover ${guide['name'].toString().split(' · ').first}',
                                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}

class MythologyGuidePage extends StatelessWidget {
  const MythologyGuidePage({
    super.key,
    required this.guide,
    required this.photos,
    required this.onPractice,
  });
  final Map<String, dynamic> guide;
  final List<Map<String, dynamic>> photos;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: const AppText('Sacred stories')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppText(
                guide['tradition'],
                style: const TextStyle(
                  color: _plum,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              AppText(
                guide['name'],
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: _plum,
                ),
              ),
              const SizedBox(height: 8),
              AppText(guide['subtitle'], style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 18),
              HeritagePhoto(photos: photos, path: guide['image'], height: 300),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined, color: _plum),
                title: AppText(guide['place']),
                subtitle: const AppText('Places connected with this tradition'),
              ),
              const SizedBox(height: 10),
              const AppText(
                'The story & tradition',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              QuestionFacts(facts: [guide['fact']]),
              const SizedBox(height: 18),
              const AppText(
                'A living connection',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              AppText(
                guide['connection'],
                style: const TextStyle(fontSize: 16, height: 1.6),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onPractice,
                icon: const Icon(Icons.quiz_outlined),
                label: const AppText('Practice this story'),
              ),
              const SizedBox(height: 8),
              const AppText(
                '2 practice questions · Saved to your learning progress',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    ),
  );
}
