import 'dart:convert';

import 'language.dart';

import 'package:flutter/foundation.dart';

import 'profile_progress_store.dart';

class LearningLibrary extends ChangeNotifier {
  LearningLibrary(
    Map<String, dynamic> data, {
    this.journeys = const {},
    this.storage,
  }) : lessons = (data['lessons'] as List).cast<Map<String, dynamic>>(),
       chronicle = data['chronicle'] as Map<String, dynamic>? ?? const {},
       focus = data['focus'] as Map<String, dynamic>? ?? const {},
       paths = (data['paths'] as List).cast<Map<String, dynamic>>(),
       sources = (data['sources'] as List).cast<Map<String, dynamic>>();
  final ProfileProgressStore? storage;
  final Map<String, dynamic> journeys;
  final Map<String, dynamic> chronicle;
  final Map<String, dynamic> focus;
  List<Map<String, dynamic>> get focusLessons => [
    for (final id in focus['lessons'] as List? ?? []) ?byId(id as String),
  ];
  List<Map<String, dynamic>> get historyPeriods =>
      (chronicle['periods'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get routes =>
      (journeys['routes'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get places =>
      (journeys['places'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get timeline =>
      (journeys['timeline'] as List? ?? []).cast<Map<String, dynamic>>();
  Map<String, dynamic>? contextFor(String id) =>
      (journeys['contexts'] as Map?)?[id] as Map<String, dynamic>?;
  List<Map<String, dynamic>> routeLessons(String pathId) {
    final route = routes.where((r) => r['id'] == pathId).firstOrNull;
    if (route == null) {
      return lessons.where((l) => l['path'] == pathId).toList();
    }
    return [for (final step in route['steps']) ?byId(step['lesson'])];
  }

  Map<String, dynamic>? nextLesson(String id) {
    final courseIndex = historyPeriods.indexWhere((p) => p['lesson'] == id);
    if (courseIndex >= 0) {
      return courseIndex + 1 < historyPeriods.length
          ? byId(historyPeriods[courseIndex + 1]['lesson'])
          : null;
    }
    final lesson = byId(id);
    if (lesson == null) return null;
    final ordered = routeLessons(lesson['path']);
    final index = ordered.indexWhere((l) => l['id'] == id);
    return index >= 0 && index + 1 < ordered.length ? ordered[index + 1] : null;
  }

  Map<String, dynamic>? get suggested {
    final last = resume;
    if (last != null && !finished.contains(last['id'])) return last;
    if (last != null) {
      final ordered = routeLessons(last['path']);
      final index = ordered.indexWhere((l) => l['id'] == last['id']);
      final next = [
        ...ordered.skip(index + 1),
        ...ordered.take(index + 1),
      ].where((l) => !finished.contains(l['id'])).firstOrNull;
      if (next != null) return next;
    }
    return lessons.where((l) => !finished.contains(l['id'])).firstOrNull;
  }

  Map<String, dynamic>? lessonForChapter(String id) =>
      lessons.where((l) => (l['chapters'] as List).contains(id)).firstOrNull ??
      byId((journeys['chapterLessons'] as Map?)?[id] as String?);
  static const preferenceKey = 'learningProgressV1';
  final List<Map<String, dynamic>> lessons, paths, sources;
  Set<String> _saved = {}, _finished = {};
  Map<String, int> _positions = {};
  String? lastId;
  double textSize = 18;
  Future<void> _queue = Future.value();
  Set<String> get saved => Set.unmodifiable(_saved);
  Set<String> get finished => Set.unmodifiable(_finished);
  int position(String id) => _positions[id] ?? 0;
  Map<String, dynamic>? byId(String? id) =>
      lessons.where((l) => l['id'] == id).firstOrNull;
  Map<String, dynamic> path(String id) =>
      paths.firstWhere((p) => p['id'] == id);
  Map<String, dynamic>? get resume => byId(lastId);

  Future<void> restore() async {
    final raw = (storage ?? await ProfileProgressStore.guest()).getString(
      preferenceKey,
    );
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final valid = lessons.map((l) => l['id']).toSet();
      _saved = (data['saved'] as List)
          .whereType<String>()
          .where(valid.contains)
          .toSet();
      _finished = (data['finished'] as List)
          .whereType<String>()
          .where(valid.contains)
          .toSet();
      _positions = {};
      for (final entry in (data['positions'] as Map).entries) {
        final lesson = byId(entry.key.toString());
        if (lesson != null && entry.value is int) {
          _positions[entry.key] = (entry.value as int).clamp(
            0,
            (lesson['sections'] as List).length - 1,
          );
        }
      }
      lastId = valid.contains(data['lastId']) ? data['lastId'] as String : null;
      textSize = [16, 18, 20, 22].contains(data['textSize'])
          ? (data['textSize'] as num).toDouble()
          : 18;
    } catch (_) {
      _saved = {};
      _finished = {};
      _positions = {};
      lastId = null;
      textSize = 18;
    }
    notifyListeners();
  }

  Future<void> _change(void Function() update) {
    final result = _queue.then((_) async {
      final before = (
        _saved.toSet(),
        _finished.toSet(),
        Map<String, int>.from(_positions),
        lastId,
        textSize,
      );
      update();
      try {
        final ok = await (storage ?? await ProfileProgressStore.guest())
            .setString(
              preferenceKey,
              jsonEncode({
                'saved': _saved.toList(),
                'finished': _finished.toList(),
                'positions': _positions,
                'lastId': lastId,
                'textSize': textSize,
              }),
            );
        if (!ok) throw StateError('Reading progress could not be saved');
      } catch (_) {
        _saved = before.$1;
        _finished = before.$2;
        _positions = before.$3;
        lastId = before.$4;
        textSize = before.$5;
        rethrow;
      }
      notifyListeners();
    });
    _queue = result.catchError((Object _) {});
    return result;
  }

  Future<void> open(String id) => _change(() {
    if (byId(id) != null) lastId = id;
  });
  Future<void> toggleSaved(String id) => _change(() {
    if (byId(id) == null) return;
    if (!_saved.remove(id)) _saved.add(id);
  });
  Future<void> toggleFinished(String id) => _change(() {
    if (byId(id) == null) return;
    if (!_finished.remove(id)) _finished.add(id);
  });
  Future<void> remember(String id, int section) => _change(() {
    final lesson = byId(id);
    if (lesson != null) {
      _positions[id] = section.clamp(
        0,
        (lesson['sections'] as List).length - 1,
      );
    }
  });
  Future<void> resize() => _change(() {
    textSize = textSize >= 22 ? 16 : textSize + 2;
  });

  List<Map<String, dynamic>> search({
    String query = '',
    String? pathId,
    String shelf = 'All lessons',
  }) {
    final terms = query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty);
    return lessons.where((lesson) {
      if (pathId != null && lesson['path'] != pathId) return false;
      if (shelf == 'Saved lessons' && !_saved.contains(lesson['id'])) {
        return false;
      }
      if (shelf == 'Finished' && !_finished.contains(lesson['id'])) {
        return false;
      }
      final haystack =
          [
                lesson['title'],
                lesson['subtitle'],
                lesson['intro'],
                ...((lesson['revisionNotes'] as List? ?? []).expand(
                  (n) => [n['date'], n['text']],
                )),
                ...((lesson['sections'] as List).expand(
                  (s) => [s['title'], ...(s['paragraphs'] as List)],
                )),
                ...((lesson['glossary'] as List).expand(
                  (s) => [s['term'], s['meaning']],
                )),
              ]
              .map((s) => '$s ${translateNepali(s.toString())}')
              .join(' ')
              .toLowerCase();
      return terms.every(haystack.contains);
    }).toList();
  }
}
