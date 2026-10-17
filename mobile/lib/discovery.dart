import 'language.dart';

import 'package:flutter/foundation.dart';

import 'profile_progress_store.dart';

class DiscoveryEntry {
  const DiscoveryEntry(this.question, this.fact, this.subject, this.chapter);
  final Map<String, dynamic> question, fact;
  final String subject, chapter;
  String get id => question['id'] as String;
  String get text => fact['text'] as String;
  String get title => fact['title'] as String;
  bool matches(String query) =>
      bilingualSearchText([title, text, chapter, question['prompt'] as String])
          .contains(query.trim().toLowerCase());
}

class DiscoveryLibrary extends ChangeNotifier {
  DiscoveryLibrary(
    List<Map<String, dynamic>> questions,
    List<Map<String, dynamic>> categories, {
    this.storage,
  }) {
    final byId = {for (final c in categories) c['id']: c};
    final seen = <String>{};
    for (final question in questions) {
      for (final raw in (question['facts'] as List? ?? [])) {
        final fact = Map<String, dynamic>.from(raw as Map);
        final text = (fact['text'] as String? ?? '').trim();
        if (text.isEmpty || !seen.add('${fact['url']}|$text')) continue;
        final category = byId[question['category']];
        entries.add(
          DiscoveryEntry(
            question,
            fact,
            (category?['parent_id'] ?? question['category']) as String,
            (category?['name'] ?? 'Nepal discoveries') as String,
          ),
        );
      }
    }
    entries.sort((a, b) => a.id.compareTo(b.id));
  }
  final ProfileProgressStore? storage;
  final List<DiscoveryEntry> entries = [];
  final Set<String> _saved = {};
  final Set<String> _saving = {};
  static const storageKey = 'discoverySavedFacts';
  bool isSaved(String id) => _saved.contains(id);
  bool isSaving(String id) => _saving.contains(id);
  int get savedCount => entries.where((e) => isSaved(e.id)).length;
  Future<void> restore() async {
    final prefs = storage ?? await ProfileProgressStore.guest();
    _saved.addAll(prefs.getStringList(storageKey) ?? []);
    notifyListeners();
  }

  // Serialize writes, including rapid taps on different facts.
  Future<void> _pending = Future<void>.value();
  Future<void> toggle(String id) async {
    if (_saving.contains(id)) return;
    _saving.add(id);
    notifyListeners();
    final operation = _pending.then((_) async {
      final next = Set<String>.of(_saved);
      if (!next.add(id)) next.remove(id);
      final prefs = storage ?? await ProfileProgressStore.guest();
      if (!await prefs.setStringList(storageKey, next.toList()..sort())) {
        throw StateError('Could not save this fact.');
      }
      _saved
        ..clear()
        ..addAll(next);
    });
    _pending = operation.catchError((Object _) {});
    try {
      await operation;
    } finally {
      _saving.remove(id);
      notifyListeners();
    }
  }

  DiscoveryEntry? daily(DateTime now) {
    if (entries.isEmpty) return null;
    final day = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(2026)).inDays;
    return entries[day % entries.length];
  }

  List<DiscoveryEntry> filter({
    String query = '',
    String? subject,
    bool savedOnly = false,
  }) => entries
      .where(
        (entry) =>
            (!savedOnly || isSaved(entry.id)) &&
            (subject == null || subject == entry.subject) &&
            entry.matches(query),
      )
      .toList();
}
