import 'language.dart';

import 'package:flutter/foundation.dart';

import 'profile_progress_store.dart';

/// Saved chapters are independent of mastery and never award practice points.
class AtlasBookmarks extends ChangeNotifier {
  AtlasBookmarks({this.storage});
  final ProfileProgressStore? storage;
  final Set<String> saved = {};
  bool saving = false;
  Future<void> restore() async {
    final prefs = storage ?? await ProfileProgressStore.guest();
    try {
      saved.addAll(prefs.getStringList('atlasSavedChapters') ?? []);
    } on TypeError {
      // A malformed local preference must not prevent the library opening.
    }
  }

  Future<void> toggle(String id) async {
    if (saving) return;
    saving = true;
    notifyListeners();
    final next = {...saved};
    if (!next.remove(id)) next.add(id);
    try {
      final ok = await (storage ?? await ProfileProgressStore.guest())
          .setStringList('atlasSavedChapters', next.toList()..sort());
      if (!ok) throw StateError('Could not save chapter');
      saved
        ..clear()
        ..addAll(next);
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}

List<Map<String, dynamic>> filterAtlasChapters({
  required List<Map<String, dynamic>> chapters,
  required Map<String, int> mastered,
  required Set<String> saved,
  required Set<String> mistakeChapters,
  String search = '',
  String? era,
  String? theme,
  String progress = 'all',
}) {
  final terms = search.trim().toLowerCase().split(RegExp(r'\s+'));
  return chapters.where((c) {
    if (c['eraId'] == null) return false;
    if (era != null && c['eraId'] != era) return false;
    if (theme != null && c['theme'] != theme) return false;
    final id = c['id'] as String;
    if (progress == 'new' && c['group'] != 'atlas') return false;
    if (progress == 'saved' && !saved.contains(id)) return false;
    if (progress == 'unfinished' &&
        (mastered[id] ?? 0) >= (c['questionCount'] as int)) {
      return false;
    }
    if (progress == 'mistakes' && !mistakeChapters.contains(id)) return false;
    final haystack = bilingualSearchText(
      [
        'name',
        'description',
        'era',
        'theme',
      ].map((key) => c[key]?.toString() ?? ''),
    );
    return terms.every(haystack.contains);
  }).toList();
}
