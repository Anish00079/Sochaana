import 'design.dart';
import 'language.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'atlas_library.dart';
import 'photos.dart';

const _forest = AppPalette.primary;
const _ink = AppPalette.ink;
const _muted = Color(0xFF59685F);

class HistoryAtlasPage extends StatefulWidget {
  const HistoryAtlasPage({
    super.key,
    required this.manifest,
    required this.chapters,
    required this.questions,
    required this.photos,
    required this.bookmarks,
    required this.progress,
    required this.mastered,
    required this.mistakes,
    required this.onStudy,
    required this.onPractice,
  });
  final Map<String, dynamic> manifest;
  final List<Map<String, dynamic>> chapters, questions, photos;
  final AtlasBookmarks bookmarks;
  final Listenable progress;
  final Set<String> Function() mastered, mistakes;
  final Future<void> Function(Map<String, dynamic>) onStudy;
  final Future<void> Function(List<Map<String, dynamic>>) onPractice;
  @override
  State<HistoryAtlasPage> createState() => _HistoryAtlasPageState();
}

class _HistoryAtlasPageState extends State<HistoryAtlasPage> {
  final _search = TextEditingController();
  String? _era, _theme;
  String _filter = 'all', _view = 'chapters';
  bool _busy = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _era = null;
    _theme = null;
    _filter = 'all';
    _search.clear();
  });

  Future<void> _save(String id) async {
    try {
      await widget.bookmarks.toggle(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Could not save this chapter. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _practice(List<Map<String, dynamic>> questions) async {
    if (_busy || questions.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.onPractice(questions);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _source(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      /* A reading link is optional; content stays available offline. */
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText('Could not open the source. Check your connection.'),
        ),
      );
    }
  }

  Widget _label(String text) => AppText(
    text,
    style: const TextStyle(
      color: _muted,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.4,
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([widget.progress, widget.bookmarks]),
    builder: (context, _) {
      final mastered = widget.mastered(), mistakes = widget.mistakes();
      final counts = <String, int>{};
      final mistakeChapters = <String>{};
      for (final q in widget.questions) {
        final cid = q['category'] as String;
        if (mastered.contains(q['id'])) {
          counts.update(cid, (n) => n + 1, ifAbsent: () => 1);
        }
        if (mistakes.contains(q['id'])) mistakeChapters.add(cid);
      }
      final visible = filterAtlasChapters(
        chapters: widget.chapters,
        mastered: counts,
        saved: widget.bookmarks.saved,
        mistakeChapters: mistakeChapters,
        search: _search.text,
        era: _era,
        theme: _theme,
        progress: _filter,
      );
      // Put the newly researched chapters first without changing historical era assignments.
      final chapterOrder = {
        for (var i = 0; i < widget.chapters.length; i++)
          widget.chapters[i]['id']: i,
      };
      visible.sort((a, b) {
        final priority = (a['group'] == 'atlas' ? 0 : 1).compareTo(
          b['group'] == 'atlas' ? 0 : 1,
        );
        return priority != 0
            ? priority
            : chapterOrder[a['id']]!.compareTo(chapterOrder[b['id']]!);
      });
      final ids = visible.map((c) => c['id']).toSet();
      final selection = widget.questions
          .where(
            (q) =>
                ids.contains(q['category']) &&
                (_filter != 'mistakes' || mistakes.contains(q['id'])) &&
                (_filter != 'unfinished' || !mastered.contains(q['id'])),
          )
          .toList();
      final eras = (widget.manifest['eras'] as List)
          .cast<Map<String, dynamic>>();
      final eraChips = <Widget>[
        ChoiceChip(
          label: const AppText('All eras'),
          selected: _era == null,
          onSelected: (_) => setState(() => _era = null),
        ),
        for (final era in eras)
          ChoiceChip(
            label: AppText(era['name']),
            selected: _era == era['id'],
            onSelected: (_) => setState(
              () => _era = _era == era['id'] ? null : era['id'] as String,
            ),
          ),
      ];
      final events = (widget.manifest['timeline'] as List)
          .cast<Map<String, dynamic>>()
          .where((e) => _era == null || e['eraId'] == _era)
          .toList();
      final atlasPhotos = widget.photos
          .where((p) => p['id'].toString().startsWith('atlas-'))
          .toList();
      return Scaffold(
        appBar: AppHeader(
          title: const AppText('History Atlas'),
          actions: [
            IconButton(
              tooltip: tr(context, 'About this history collection'),
              icon: const Icon(Icons.info_outline),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const AppText('A history worth exploring'),
                  content: SingleChildScrollView(
                    child: AppText(
                      '${widget.manifest['note']}\n\nNew Atlas questions link to public references from UNESCO, Nepal’s Department of Archaeology, the Foreign Ministry, Nepal Tourism Board and the United Nations.\n\nPhotographs show places as photographed, not reconstructions of historical events. Reading links need internet; the collection works offline.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const AppText('Got it'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth > 1140
                  ? (constraints.maxWidth - 1080) / 2
                  : 20.0;
              final wide =
                  constraints.maxWidth - horizontal * 2 >= 760 &&
                  MediaQuery.textScalerOf(context).scale(1) < 1.4;
              return CustomScrollView(
                key: const PageStorageKey('history-atlas'),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AtlasIntro(photos: widget.photos),
                          const SizedBox(height: 24),
                          _label('FOLLOW A PERIOD'),
                          const SizedBox(height: 10),
                          if (wide)
                            Wrap(spacing: 8, runSpacing: 4, children: eraChips)
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final chip in eraChips)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: chip,
                                    ),
                                ],
                              ),
                            ),
                          if (_era != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: AppText(
                                eras.firstWhere(
                                  (e) => e['id'] == _era,
                                )['summary'],
                                style: const TextStyle(
                                  color: _muted,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<String>(
                              direction:
                                  MediaQuery.textScalerOf(context).scale(1) >
                                          1.25 &&
                                      constraints.maxWidth < 500
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              segments: [
                                ButtonSegment(
                                  value: 'chapters',
                                  label: const AppText('Chapters'),
                                  icon: constraints.maxWidth < 360
                                      ? null
                                      : const Icon(Icons.menu_book_outlined),
                                ),
                                ButtonSegment(
                                  value: 'timeline',
                                  label: const AppText('Timeline'),
                                  icon: constraints.maxWidth < 360
                                      ? null
                                      : const Icon(Icons.timeline),
                                ),
                                ButtonSegment(
                                  value: 'places',
                                  label: const AppText('Places'),
                                  icon: constraints.maxWidth < 360
                                      ? null
                                      : const Icon(Icons.photo_outlined),
                                ),
                              ],
                              selected: {_view},
                              showSelectedIcon: false,
                              onSelectionChanged: (value) =>
                                  setState(() => _view = value.first),
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_view == 'chapters') ...[
                            TextField(
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: tr(context, 'Search history'),
                                hintText: tr(
                                  context,
                                  'A place, period or idea',
                                ),
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: tr(
                                          context,
                                          'Clear history search',
                                        ),
                                        icon: const Icon(Icons.close),
                                        onPressed: () =>
                                            setState(_search.clear),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ExpansionTile(
                              key: const PageStorageKey('atlas-filters'),
                              initiallyExpanded: wide,
                              maintainState: true,
                              tilePadding: EdgeInsets.zero,
                              childrenPadding: const EdgeInsets.only(bottom: 8),
                              leading: const Icon(Icons.tune_rounded),
                              title: const AppText(
                                'Filter chapters',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: AppText(
                                '${_theme ?? 'Every topic'} · ${const {'all': 'All chapters', 'new': 'New discoveries', 'saved': 'Saved chapters', 'unfinished': 'To master', 'mistakes': 'My mistakes'}[_filter]}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _muted,
                                ),
                              ),
                              children: [
                                DropdownButtonFormField<String>(
                                  initialValue: _theme ?? 'all',
                                  key: ValueKey(_theme),
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: tr(context, 'Topic'),
                                    prefixIcon: Icon(Icons.category_outlined),
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'all',
                                      child: AppText('Every topic'),
                                    ),
                                    for (final theme
                                        in widget.manifest['themes'] as List)
                                      DropdownMenuItem(
                                        value: theme as String,
                                        child: AppText(theme),
                                      ),
                                  ],
                                  onChanged: (value) => setState(
                                    () =>
                                        _theme = value == 'all' ? null : value,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final filter in const [
                                      ('all', 'All chapters'),
                                      ('new', 'New discoveries'),
                                      ('saved', 'Saved chapters'),
                                      ('unfinished', 'To master'),
                                      ('mistakes', 'My mistakes'),
                                    ])
                                      ChoiceChip(
                                        label: AppText(filter.$2),
                                        selected: _filter == filter.$1,
                                        onSelected: (_) =>
                                            setState(() => _filter = filter.$1),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 16,
                              runSpacing: 12,
                              children: [
                                AppText(
                                  '${visible.length} ${visible.length == 1 ? 'chapter' : 'chapters'} · ${selection.length} questions',
                                  style: const TextStyle(color: _muted),
                                ),
                                FilledButton.icon(
                                  onPressed: _busy || selection.isEmpty
                                      ? null
                                      : () => _practice(selection),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: AppText(
                                    _busy
                                        ? 'Getting ready…'
                                        : 'Quiz this selection',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            if (visible.isEmpty) _EmptyAtlas(onClear: _clear),
                          ],
                          if (_view == 'timeline') ...[
                            const AppText(
                              'A trail through time',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const AppText(
                              'Selected milestones, with a chapter to explore at every stop. All dates use CE/BCE.',
                              style: TextStyle(color: _muted, height: 1.5),
                            ),
                            const SizedBox(height: 18),
                            if (events.isEmpty) _EmptyAtlas(onClear: _clear),
                          ],
                          if (_view == 'places') ...[
                            const AppText(
                              'Places that hold the past',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const AppText(
                              'Six new views from across Nepal. Tap a photograph to zoom and see its credits. This gallery includes all eras.',
                              style: TextStyle(color: _muted, height: 1.5),
                            ),
                            const SizedBox(height: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: horizontal),
                    sliver: _view == 'chapters'
                        ? SliverList.builder(
                            itemCount: (visible.length / (wide ? 2 : 1)).ceil(),
                            itemBuilder: (context, row) {
                              final start = row * (wide ? 2 : 1);
                              Widget card(Map<String, dynamic> c) =>
                                  _AtlasChapterCard(
                                    chapter: c,
                                    photos: widget.photos,
                                    mastered: counts[c['id']] ?? 0,
                                    saved: widget.bookmarks.saved.contains(
                                      c['id'],
                                    ),
                                    onSave: widget.bookmarks.saving
                                        ? null
                                        : () => unawaited(_save(c['id'])),
                                    onStudy: () => widget.onStudy(c),
                                    onQuiz: _busy
                                        ? null
                                        : () => _practice(
                                            selection
                                                .where(
                                                  (q) =>
                                                      q['category'] == c['id'],
                                                )
                                                .toList(),
                                          ),
                                  );
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: wide
                                    ? Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(child: card(visible[start])),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: start + 1 < visible.length
                                                ? card(visible[start + 1])
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      )
                                    : card(visible[start]),
                              );
                            },
                          )
                        : _view == 'timeline'
                        ? SliverList.builder(
                            itemCount: events.length,
                            itemBuilder: (context, index) {
                              final event = events[index];
                              final chapter = widget.chapters.firstWhere(
                                (c) => c['id'] == event['chapter'],
                              );
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(22),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _label(
                                          event['year']
                                              .toString()
                                              .toUpperCase(),
                                        ),
                                        const SizedBox(height: 8),
                                        AppText(
                                          event['title'],
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w600,
                                            color: _ink,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        AppText(
                                          event['text'],
                                          style: const TextStyle(
                                            height: 1.5,
                                            color: _muted,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 12,
                                          runSpacing: 4,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () =>
                                                  widget.onStudy(chapter),
                                              icon: const Icon(
                                                Icons.auto_stories_outlined,
                                              ),
                                              label: const AppText(
                                                'Explore this chapter',
                                              ),
                                            ),
                                            TextButton.icon(
                                              onPressed: () =>
                                                  _source(event['source']),
                                              icon: const Icon(
                                                Icons.open_in_new,
                                                size: 17,
                                              ),
                                              label: const AppText(
                                                'Read source',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                        : SliverList.builder(
                            itemCount: atlasPhotos.length,
                            itemBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Card(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: HeritagePhoto(
                                    photos: widget.photos,
                                    path: atlasPhotos[index]['path'],
                                    height: wide ? 380 : 220,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

class _AtlasIntro extends StatelessWidget {
  const _AtlasIntro({required this.photos});
  final List<Map<String, dynamic>> photos;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AppText(
        'Nepal through time',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: _ink,
        ),
      ),
      const SizedBox(height: 8),
      const AppText(
        'Explore historical periods, places and sources.',
        style: TextStyle(fontSize: 15, height: 1.5, color: _muted),
      ),
      const SizedBox(height: 18),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 3.2,
          child: Image.asset(
            photoAsset('/media/photos/atlas-tansen.jpg'),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: _muted,
        ),
        onPressed: () {
          final photo = photos
              .where((p) => p['id'] == 'atlas-tansen')
              .firstOrNull;
          if (photo != null) showPhoto(context, photo);
        },
        icon: const Icon(Icons.photo_camera_outlined, size: 14),
        label: const AppText(
          'An evening in Tansen',
          style: TextStyle(fontSize: 11),
        ),
      ),
    ],
  );
}

class _AtlasChapterCard extends StatelessWidget {
  const _AtlasChapterCard({
    required this.chapter,
    required this.photos,
    required this.mastered,
    required this.saved,
    required this.onSave,
    required this.onStudy,
    required this.onQuiz,
  });
  final Map<String, dynamic> chapter;
  final List<Map<String, dynamic>> photos;
  final int mastered;
  final bool saved;
  final VoidCallback? onSave, onQuiz;
  final VoidCallback onStudy;
  @override
  Widget build(BuildContext context) {
    final total = chapter['questionCount'] as int;
    return Card(
      semanticContainer: false,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              HeritagePhoto(
                photos: photos,
                path: chapter['image'],
                height: 155,
                showCaption: false,
              ),
              Positioned(
                top: 10,
                right: 10,
                child: IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _forest,
                  ),
                  tooltip:
                      '${tr(context, saved ? 'Unsave' : 'Save')} ${chapter['name']}',
                  onPressed: onSave,
                  isSelected: saved,
                  icon: const Icon(Icons.bookmark_border),
                  selectedIcon: const Icon(Icons.bookmark),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  chapter['theme'].toString().toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                    color: _forest,
                  ),
                ),
                const SizedBox(height: 7),
                AppText(
                  chapter['name'],
                  style: const TextStyle(
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 8),
                AppText(
                  chapter['era'] ?? chapter['description'],
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 14),
                AppText(
                  '$mastered / $total mastered',
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 7),
                LinearProgressIndicator(
                  value: total == 0 ? 0 : (mastered / total).clamp(0, 1),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: const Color(0xFFEDF0E6),
                  semanticsLabel: 'Chapter mastery',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onStudy,
                        icon: MediaQuery.textScalerOf(context).scale(1) > 1.25
                            ? null
                            : const Icon(Icons.menu_book_outlined, size: 18),
                        label: const AppText('Study'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onQuiz,
                        icon: MediaQuery.textScalerOf(context).scale(1) > 1.25
                            ? null
                            : const Icon(Icons.play_arrow, size: 19),
                        label: const AppText('Quiz'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAtlas extends StatelessWidget {
  const _EmptyAtlas({required this.onClear});
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Column(
        children: [
          const Icon(Icons.travel_explore, size: 42, color: _forest),
          const SizedBox(height: 12),
          const AppText(
            'No chapters in this selection',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const AppText(
            'Save a chapter or try another filter.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onClear,
            child: const AppText('Reset history filters'),
          ),
        ],
      ),
    ),
  );
}
