import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design.dart';
import 'language.dart';
import 'nepal_focus.dart';
import 'learning_library.dart';
import 'journey_pages.dart';
import 'history_journey.dart';
import 'photos.dart';

const _ink = AppPalette.ink;
const _accent = AppPalette.accent;
const _paper = AppPalette.paper;
const _pathLabels = {
  'history': 'History',
  'mythology': 'Mythology',
  'culture': 'Culture',
  'land': 'Land & nature',
};
typedef LessonPractice = Future<void> Function(List<String> chapters);

class LearningHub extends StatefulWidget {
  const LearningHub({
    super.key,
    required this.library,
    required this.photos,
    required this.onPractice,
    this.initialPath,
    this.onHistory,
    this.onMythology,
    this.onFacts,
    this.onHistoryExplorer,
    this.sponsored,
  });
  final LearningLibrary library;
  final List<Map<String, dynamic>> photos;
  final LessonPractice onPractice;
  final String? initialPath;
  final VoidCallback? onHistory, onMythology, onFacts;
  final VoidCallback? onHistoryExplorer;
  final Widget? sponsored;
  @override
  State<LearningHub> createState() => _LearningHubState();
}

class _LearningHubState extends State<LearningHub> {
  final search = TextEditingController();
  String? pathId;
  String shelf = 'All lessons';
  @override
  void initState() {
    super.initState();
    pathId = widget.initialPath;
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void open(Map<String, dynamic> lesson) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LearningReader(
        library: widget.library,
        lesson: lesson,
        photos: widget.photos,
        onPractice: widget.onPractice,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.library,
    builder: (context, _) {
      final library = widget.library,
          results = library.search(
            query: search.text,
            pathId: pathId,
            shelf: shelf,
          );
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: const AppText(
                      'Reading room',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const AppText(
                    'History, belief, culture and landscapes. Read at your own pace.',
                    style: TextStyle(
                      color: AppPalette.muted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const TranslationNote(),
                  const SizedBox(height: 20),
                  if (library.historyPeriods.isNotEmpty) ...[
                    Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      color: AppPalette.soft,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: const Icon(
                          Icons.auto_stories_outlined,
                          color: AppPalette.primary,
                        ),
                        title: const AppText(
                          'From beginnings to today',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const AppText(
                          'A chronological journey with quizzes and revision notes.',
                        ),
                        trailing: const Icon(Icons.arrow_forward),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HistoryJourneyPage(
                              library: library,
                              photos: widget.photos,
                              onPractice: widget.onPractice,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (library.focusLessons.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: const Icon(
                          Icons.travel_explore,
                          color: AppPalette.primary,
                        ),
                        title: const AppText(
                          'Nepal in focus · through 2026',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const AppText(
                          'More places, people and discoveries, with photos and quizzes.',
                        ),
                        trailing: const Icon(Icons.arrow_forward),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NepalFocusPage(
                              library: library,
                              photos: widget.photos,
                              onPractice: widget.onPractice,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (library.routes.isNotEmpty)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      initiallyExpanded: true,
                      title: const AppText(
                        'Learning paths',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      children: [
                        for (final route in library.routes)
                          PathSummary(
                            library: library,
                            route: route,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LearningPathPage(
                                  library: library,
                                  pathId: route['id'],
                                  photos: widget.photos,
                                  onPractice: widget.onPractice,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ?widget.sponsored,
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (widget.onFacts != null)
                        TextButton.icon(
                          onPressed: widget.onFacts,
                          icon: const Icon(Icons.lightbulb_outline),
                          label: const AppText('Fact Explorer'),
                        ),
                      if (widget.onHistory != null)
                        OutlinedButton.icon(
                          onPressed: widget.onHistory,
                          icon: const Icon(Icons.history_edu_outlined),
                          label: const AppText('History Atlas'),
                        ),
                      if (widget.onHistoryExplorer != null)
                        OutlinedButton.icon(
                          onPressed: widget.onHistoryExplorer,
                          icon: const Icon(Icons.timeline),
                          label: const AppText('Interactive timeline'),
                        ),
                      if (widget.onMythology != null)
                        OutlinedButton.icon(
                          onPressed: widget.onMythology,
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: const AppText('Nepal Mythology'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    '${library.finished.length} of ${library.lessons.length} lessons read',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppPalette.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: library.finished.length / library.lessons.length,
                    minHeight: 2,
                    backgroundColor: AppPalette.line,
                  ),
                  if (library.resume != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => open(library.resume!),
                        icon: const Icon(Icons.history, size: 18),
                        label: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Return to your last lesson',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppPalette.muted,
                              ),
                            ),
                            AppText(
                              library.resume!['title'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: tr(context, 'Search lessons'),
                      hintText: tr(context, 'Try Lumbini, rain, festivals…'),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: tr(context, 'Clear lesson search'),
                              onPressed: () {
                                search.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        showCheckmark: false,
                        label: const AppText('All topics'),
                        selected: pathId == null,
                        onSelected: (_) => setState(() => pathId = null),
                      ),
                      for (final path in library.paths)
                        ChoiceChip(
                          showCheckmark: false,
                          label: AppText(_pathLabels[path['id']]!),
                          selected: pathId == path['id'],
                          onSelected: (_) =>
                              setState(() => pathId = path['id']),
                        ),
                    ],
                  ),
                  if (pathId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AppText(
                        library.path(pathId!)['subtitle'],
                        style: const TextStyle(
                          color: AppPalette.muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final value in [
                        'All lessons',
                        'Saved lessons',
                        'Finished',
                      ])
                        FilterChip(
                          showCheckmark: false,
                          label: AppText(value),
                          selected: shelf == value,
                          onSelected: (_) => setState(() => shelf = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppText(
                    '${results.length} lessons',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppPalette.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  if (results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppText(
                            'No lessons here yet. Try another search or save a lesson to read later.',
                          ),
                          TextButton(
                            onPressed: () {
                              search.clear();
                              setState(() {
                                pathId = null;
                                shelf = 'All lessons';
                              });
                            },
                            child: const AppText('Show all lessons'),
                          ),
                        ],
                      ),
                    ),
                  for (final lesson in results) ...[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => open(lesson),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.asset(
                                  photoAsset(lesson['image']),
                                  width: 86,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppText(
                                            library.path(
                                              lesson['path'],
                                            )['title'],
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: _accent,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (library.saved.contains(
                                          lesson['id'],
                                        ))
                                          Icon(
                                            Icons.bookmark,
                                            size: 16,
                                            semanticLabel: tr(
                                              context,
                                              'Saved lesson',
                                            ),
                                          ),
                                        if (library.finished.contains(
                                          lesson['id'],
                                        ))
                                          Icon(
                                            Icons.check_circle_outline,
                                            size: 16,
                                            semanticLabel: tr(
                                              context,
                                              'Finished',
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    AppText(
                                      lesson['title'],
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        height: 1.3,
                                        color: _ink,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    AppText(
                                      lesson['subtitle'],
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1.45,
                                        color: AppPalette.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        AppText(
                                          '${lesson['minutes']} min read',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppPalette.muted,
                                          ),
                                        ),
                                        const AppText(
                                          'Read lesson',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  const SizedBox(height: 24),
                  const AppText(
                    'Every lesson is available offline. Sources open online. Historical evidence and traditional beliefs are identified separately.',
                    style: TextStyle(
                      color: AppPalette.muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class LearningReader extends StatefulWidget {
  const LearningReader({
    super.key,
    required this.library,
    required this.lesson,
    required this.photos,
    required this.onPractice,
    this.resumeAtSavedPosition = false,
  });
  final LearningLibrary library;
  final Map<String, dynamic> lesson;
  final List<Map<String, dynamic>> photos;
  final LessonPractice onPractice;
  final bool resumeAtSavedPosition;
  @override
  State<LearningReader> createState() => _LearningReaderState();
}

class _LearningReaderState extends State<LearningReader> {
  final scroll = ScrollController();
  late final List<GlobalKey> sections;
  Timer? debounce;
  late int section;
  late final int initialSection;
  bool tracking = false;
  String get id => widget.lesson['id'];
  Future<void> save(Future<void> action) async {
    try {
      await action;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'Could not save reading progress. Please try again.',
            ),
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    sections = List.generate(
      (widget.lesson['sections'] as List).length,
      (_) => GlobalKey(),
    );
    section = widget.library.position(id);
    initialSection = section;
    unawaited(save(widget.library.open(id)));
    scroll.addListener(track);
    if (widget.resumeAtSavedPosition && initialSection > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(jump(initialSection));
      });
    }
  }

  void track() {
    if (!tracking) return;
    var visible = 0;
    for (var i = 0; i < sections.length; i++) {
      final box = sections[i].currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.localToGlobal(Offset.zero).dy < 230) visible = i;
    }
    if (visible == section) return;
    section = visible;
    debounce?.cancel();
    debounce = Timer(
      const Duration(milliseconds: 650),
      () => save(widget.library.remember(id, section)),
    );
  }

  Future<void> jump(int index) async {
    final target = sections[index].currentContext;
    if (target == null) return;
    tracking = false;
    await Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      alignment: 0.05,
    );
    section = index;
    await save(widget.library.remember(id, index));
    tracking = true;
  }

  @override
  void dispose() {
    debounce?.cancel();
    if (tracking) {
      unawaited(widget.library.remember(id, section).catchError((Object _) {}));
    }
    scroll.dispose();
    super.dispose();
  }

  Future<void> source(Map<String, dynamic> item) async {
    try {
      if (!await launchUrl(
        Uri.parse(item['url']),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('unavailable');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'Could not open source. Check your connection and try again.',
            ),
          ),
        );
      }
    }
  }

  Widget heading(String label) => Padding(
    padding: const EdgeInsets.only(top: 30, bottom: 12),
    child: Semantics(
      header: true,
      child: AppText(
        label,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: _ink,
          height: 1.3,
        ),
      ),
    ),
  );
  Widget panel(Widget child, {Color color = const Color(0xFFF0F2EE)}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.library,
    builder: (context, _) {
      final lesson = widget.lesson, library = widget.library;
      final complete = library.finished.contains(id),
          saved = library.saved.contains(id);
      final next = library.nextLesson(id);
      final paragraph = TextStyle(
        fontSize: library.textSize,
        height: 1.75,
        color: const Color(0xFF314239),
      );
      return Scaffold(
        backgroundColor: _paper,
        appBar: AppHeader(
          title: const AppText('Reading room'),
          actions: [
            IconButton(
              tooltip: tr(context, 'Change text size'),
              onPressed: () => save(library.resize()),
              icon: const Icon(Icons.text_fields),
            ),
            IconButton(
              tooltip: tr(context, saved ? 'Unsave lesson' : 'Save lesson'),
              onPressed: () => save(library.toggleSaved(id)),
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: NotificationListener<UserScrollNotification>(
          onNotification: (n) {
            if (n.direction != ScrollDirection.idle) tracking = true;
            return false;
          },
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          AppText(
                            library.path(lesson['path'])['title'],
                            style: const TextStyle(
                              color: _accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          AppText('${lesson['minutes']} min read'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AppText(
                        lesson['title'],
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppText(
                        lesson['subtitle'],
                        style: const TextStyle(
                          fontSize: 19,
                          height: 1.5,
                          color: _accent,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child:
                            (library.journeys['annotations'] as Map?)?[id] !=
                                null
                            ? PhotoStudy(
                                photos: widget.photos,
                                path: lesson['image'],
                                annotations:
                                    (library.journeys['annotations'][id]
                                            as List)
                                        .cast<Map<String, dynamic>>(),
                              )
                            : HeritagePhoto(
                                photos: widget.photos,
                                path: lesson['image'],
                                height: 260,
                              ),
                      ),
                      const SizedBox(height: 24),
                      AppText(lesson['intro'], style: paragraph),
                      if (library.contextFor(id) case final contextData?)
                        LessonContext(data: contextData),
                      if ((lesson['note'] as String).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: panel(
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  color: _accent,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: AppText(
                                    lesson['note'],
                                    style: const TextStyle(height: 1.6),
                                  ),
                                ),
                              ],
                            ),
                            color: const Color(0xFFF2EFE8),
                          ),
                        ),
                      const TranslationNote(),
                      if (lesson['revisionNotes'] case final List notes)
                        ExpansionTile(
                          title: const AppText('Quick revision notes'),
                          tilePadding: EdgeInsets.zero,
                          children: [
                            RevisionNotes(notes: notes, library: library),
                          ],
                        ),
                      heading('What you will learn'),
                      panel(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final goal in lesson['goals'])
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.check, size: 19),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AppText(
                                        goal,
                                        style: const TextStyle(height: 1.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      heading('In this lesson'),
                      for (var i = 0; i < sections.length; i++)
                        TextButton(
                          onPressed: () => jump(i),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AppText(
                              '${i + 1}. ${lesson['sections'][i]['title']}',
                              style: const TextStyle(height: 1.5),
                            ),
                          ),
                        ),
                      if (initialSection > 0)
                        OutlinedButton.icon(
                          onPressed: () => jump(initialSection),
                          icon: const Icon(Icons.history),
                          label: const AppText('Resume where you left off'),
                        ),
                      for (var i = 0; i < sections.length; i++)
                        Container(
                          key: sections[i],
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading(
                                '${i + 1}. ${lesson['sections'][i]['title']}',
                              ),
                              if (lesson['sections'][i]['image']
                                  case final String image)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: HeritagePhoto(
                                    photos: widget.photos,
                                    path: image,
                                    height: 260,
                                  ),
                                ),
                              for (final text
                                  in lesson['sections'][i]['paragraphs'])
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: AppText(text, style: paragraph),
                                ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  for (final sourceId
                                      in lesson['sections'][i]['sources'])
                                    Builder(
                                      builder: (context) {
                                        final item = library.sources.firstWhere(
                                          (s) => s['id'] == sourceId,
                                        );
                                        return TextButton.icon(
                                          onPressed: () => source(item),
                                          icon: const Icon(
                                            Icons.open_in_new,
                                            size: 13,
                                          ),
                                          label: AppText(
                                            item['publisher'],
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                              const Divider(height: 26),
                            ],
                          ),
                        ),
                      heading('Words to know'),
                      for (final term in lesson['glossary'])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${tr(context, term['term'])}  ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(text: tr(context, term['meaning'])),
                              ],
                            ),
                            style: paragraph,
                          ),
                        ),
                      heading('Ideas to take with you'),
                      panel(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final idea in lesson['takeaways'])
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.arrow_forward, size: 18),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: AppText(
                                        idea,
                                        style: paragraph.copyWith(
                                          fontSize: library.textSize - 1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      heading('Pause & reflect'),
                      panel(
                        AppText(lesson['reflection'], style: paragraph),
                        color: const Color(0xFFF2EFE8),
                      ),
                      const SizedBox(height: 26),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: () => save(library.toggleFinished(id)),
                            icon: Icon(
                              complete ? Icons.check_circle : Icons.done,
                            ),
                            label: AppText(
                              complete
                                  ? 'Read · mark as unread'
                                  : 'Mark as read',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => widget.onPractice(
                              (lesson['chapters'] as List).cast<String>(),
                            ),
                            icon: const Icon(Icons.quiz_outlined),
                            label: const AppText('Practise this topic'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const AppText(
                        'Practice is optional. Take time to think before moving on.',
                        style: TextStyle(fontSize: 13, height: 1.5),
                      ),
                      if (next != null) ...[
                        heading('Continue your learning'),
                        Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(18),
                            title: AppText(
                              next['title'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: AppText(next['subtitle']),
                            trailing: const Icon(Icons.arrow_forward),
                            onTap: () => Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => LearningReader(
                                  library: library,
                                  lesson: next,
                                  photos: widget.photos,
                                  onPractice: widget.onPractice,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      heading('Sources & further reading'),
                      if (lesson['deeperLessons'] case final List deeper)
                        for (final relatedId in deeper)
                          if (library.byId(relatedId) case final related?)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.menu_book_outlined),
                              title: AppText(related['title']),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => LearningReader(
                                    library: library,
                                    lesson: related,
                                    photos: widget.photos,
                                    onPractice: widget.onPractice,
                                  ),
                                ),
                              ),
                            ),
                      const AppText(
                        'Source references support the factual background. Reflection prompts and learning activities are editorial additions.',
                        style: TextStyle(fontSize: 13, height: 1.6),
                      ),
                      const SizedBox(height: 10),
                      for (final sourceId in lesson['sourceIds'])
                        Builder(
                          builder: (context) {
                            final item = library.sources.firstWhere(
                              (s) => s['id'] == sourceId,
                            );
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: AppText(
                                item['title'],
                                style: const TextStyle(fontSize: 14),
                              ),
                              subtitle: AppText(item['publisher']),
                              trailing: const Icon(Icons.open_in_new, size: 18),
                              onTap: () => source(item),
                            );
                          },
                        ),
                      const SizedBox(height: 16),
                      const AppText(
                        'Reviewed September 2026 · Introductory reading',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
