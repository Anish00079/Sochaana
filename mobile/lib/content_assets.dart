import 'package:flutter/services.dart';

/// Fetch independent content together instead of paying network latency per file.
Future<Map<String, String>> loadContentAssets({AssetBundle? bundle}) async {
  final source = bundle ?? rootBundle;
  const names = <String>[
    'nepali-translations.json',
    'questions.json',
    'world-history.json',
    'history-reading-questions.json',
    'question-metadata.json',
    'world-knowledge.json',
    'world-reflections.json',
    'history-categories.json',
    'history-explorer.json',
    'chapters.json',
    'photos.json',
    'world-history-photos.json',
    'mythology-guides.json',
    'world-knowledge-photos.json',
    'history-atlas.json',
    'learning-library.json',
    'journeys.json',
  ];
  final entries = await Future.wait(
    names.map(
      (name) async => MapEntry(name, await source.loadString('assets/$name')),
    ),
  );
  return Map.fromEntries(entries);
}
