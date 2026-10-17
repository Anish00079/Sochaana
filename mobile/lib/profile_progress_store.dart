import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guest keys remain compatible. Each signed-in account has one atomic local
/// envelope: its progress, acknowledged cloud revision and pending-write flag.
class ProfileProgressStore extends ChangeNotifier {
  ProfileProgressStore(this.prefs, {this.userId}) {
    if (userId != null) {
      final raw = prefs.getString(_key);
      if (raw != null) {
        final value = jsonDecode(raw) as Map<String, dynamic>;
        _data = validateBundle(value['data']);
        revision = (value['revision'] as num?)?.toInt() ?? 0;
        dirty = value['dirty'] == true;
      }
    }
  }
  static const keys = {
    'practiceProgress',
    'learningProgressV1',
    'atlasSavedChapters',
    'discoverySavedFacts',
  };
  final SharedPreferences prefs;
  final String? userId;
  String get _key => 'cloudProgressV1:$userId';
  Map<String, dynamic> _data = {};
  int revision = 0;
  bool dirty = false;
  Future<void>? _queue;
  static Future<ProfileProgressStore> guest() async =>
      ProfileProgressStore(await SharedPreferences.getInstance());
  Map<String, dynamic> get data => userId == null
      ? {
          for (final key in keys)
            if (prefs.containsKey(key)) key: prefs.get(key),
        }
      : jsonDecode(jsonEncode(_data)) as Map<String, dynamic>;
  String? getString(String key) => data[key] as String?;
  List<String>? getStringList(String key) =>
      (data[key] as List?)?.cast<String>();
  static Map<String, dynamic> validateBundle(dynamic raw) {
    if (raw is! Map) throw const FormatException('Invalid progress document');
    final result = Map<String, dynamic>.from(raw);
    if (result.keys.any((k) => !keys.contains(k))) {
      throw const FormatException('Unknown progress field');
    }
    if (utf8.encode(jsonEncode(result)).length > 1048576) {
      throw const FormatException('Progress document is too large');
    }
    for (final key in result.keys) {
      final value = result[key];
      if (key == 'practiceProgress' || key == 'learningProgressV1') {
        if (value is! String || jsonDecode(value) is! Map) {
          throw const FormatException('Invalid saved progress');
        }
        final d = jsonDecode(value) as Map;
        final listKeys = key == 'practiceProgress'
            ? ['mastered', 'mistakes']
            : ['saved', 'finished'];
        for (final k in listKeys) {
          if (d[k] is! List || (d[k] as List).any((v) => v is! String)) {
            throw const FormatException('Invalid saved identifiers');
          }
        }
        if (key == 'learningProgressV1') {
          if (d['positions'] is! Map ||
              (d['positions'] as Map).values.any((v) => v is! int || v < 0) ||
              (d['lastId'] != null && d['lastId'] is! String)) {
            throw const FormatException('Invalid reading position');
          }
        } else {
          for (final k in ['streak', 'todayAnswers']) {
            if (d[k] is! int || d[k] < 0) {
              throw const FormatException('Invalid practice count');
            }
          }
          if (d['lastDay'] is! String ||
              (d['timedBests'] != null &&
                  (d['timedBests'] is! Map ||
                      (d['timedBests'] as Map).values.any(
                        (v) => v is! int || v < 0,
                      )))) {
            throw const FormatException('Invalid practice record');
          }
        }
      } else if (value is! List || value.any((v) => v is! String)) {
        throw const FormatException('Invalid saved bookmarks');
      }
    }
    return jsonDecode(jsonEncode(result)) as Map<String, dynamic>;
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue == null ? action() : _queue!.then((_) => action());
    final tail = result.then<void>((_) {}, onError: (Object _) {});
    _queue = tail;
    unawaited(
      tail.then((_) {
        if (identical(_queue, tail)) _queue = null;
      }),
    );
    return result;
  }

  Future<void> _persist(
    Map<String, dynamic> next,
    int nextRevision,
    bool nextDirty,
  ) async {
    if (!await prefs.setString(
      _key,
      jsonEncode({'data': next, 'revision': nextRevision, 'dirty': nextDirty}),
    )) {
      throw StateError('Progress could not be saved');
    }
    _data = next;
    revision = nextRevision;
    dirty = nextDirty;
    notifyListeners();
  }

  Future<bool> setString(String key, String value) => _write(key, value);
  Future<bool> setStringList(String key, List<String> value) =>
      _write(key, value);
  Future<bool> _write(String key, dynamic value) => _serial(() async {
    if (!keys.contains(key)) throw ArgumentError.value(key);
    if (userId == null) {
      final ok = value is String
          ? await prefs.setString(key, value)
          : await prefs.setStringList(key, List<String>.from(value));
      if (ok) notifyListeners();
      return ok;
    }
    await _persist({..._data, key: value}, revision, true);
    return true;
  });
  Future<void> replace(
    Map<String, dynamic> next, {
    required int cloudRevision,
    required bool pending,
  }) => _serial(() async {
    if (userId == null) {
      throw StateError('Guest progress is not a cloud profile');
    }
    await _persist(validateBundle(next), cloudRevision, pending);
  });
  Future<bool> restoreIfClean(Map<String, dynamic> next, int cloudRevision) =>
      _serial(() async {
        if (dirty) return false;
        await _persist(validateBundle(next), cloudRevision, false);
        return true;
      });
  Future<void> acknowledge(int newRevision, Map<String, dynamic> uploaded) =>
      _serial(() async {
        // Local answers written during a request remain pending for the next upload.
        await _persist(_data, newRevision, !sameBundle(_data, uploaded));
      });
}

bool sameBundle(Map<String, dynamic> a, Map<String, dynamic> b) =>
    a.length == b.length &&
    a.keys.every(
      (key) =>
          b.containsKey(key) &&
          (a[key] is List && b[key] is List
              ? listEquals(a[key] as List, b[key] as List)
              : a[key] == b[key]),
    );
