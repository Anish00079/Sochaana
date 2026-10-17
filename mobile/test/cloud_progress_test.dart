import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nepal_quiz/profile_progress_store.dart';
import 'package:nepal_quiz/cloud_progress_sync.dart';
import 'package:nepal_quiz/main.dart';

class FakeCloud implements ProgressCloudApi {
  CloudProgress? row;
  bool offline = false;
  Completer<void>? saving, reading;
  int writes = 0;
  @override
  Future<CloudProgress?> read(String userId) async {
    if (reading != null) await reading!.future;
    if (offline) throw StateError('Offline');
    return row;
  }

  @override
  Future<int?> save(
    String userId,
    int revision,
    Map<String, dynamic> data,
  ) async {
    writes++;
    if (saving != null) await saving!.future;
    if (offline) throw StateError('Offline');
    if ((row?.revision ?? 0) != revision) return null;
    row = CloudProgress(data, revision + 1);
    return revision + 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  test('guest and two accounts remain isolated across restart and simultaneous writes', () async {
    final guest = ProfileProgressStore(prefs),
        a = ProfileProgressStore(prefs, userId: 'a'),
        b = ProfileProgressStore(prefs, userId: 'b');
    await guest.setStringList('atlasSavedChapters', ['guest']);
    await Future.wait([
      a.setStringList('atlasSavedChapters', ['a']),
      a.setStringList('discoverySavedFacts', ['fact']),
    ]);
    await b.setStringList('atlasSavedChapters', ['b']);
    expect(ProfileProgressStore(prefs, userId: 'a').data, {
      'atlasSavedChapters': ['a'],
      'discoverySavedFacts': ['fact'],
    });
    expect(ProfileProgressStore(prefs, userId: 'a').dirty, isTrue);
    expect(guest.getStringList('atlasSavedChapters'), ['guest']);
    expect(b.getStringList('atlasSavedChapters'), ['b']);
  });
  test(
    'queued answer prevents a clean cloud restore from overwriting local work',
    () async {
      final store = ProfileProgressStore(prefs, userId: 'a');
      final writing = store.setStringList('atlasSavedChapters', ['local']);
      final restoring = store.restoreIfClean({
        'atlasSavedChapters': ['remote'],
      }, 2);
      await writing;
      expect(await restoring, isFalse);
      expect(store.getStringList('atlasSavedChapters'), ['local']);
    },
  );
  test('a cloud document cannot inject settings or invalid progress', () {
    expect(
      () => ProfileProgressStore.validateBundle({'serverUrl': 'bad'}),
      throwsFormatException,
    );
    expect(
      () => ProfileProgressStore.validateBundle({'practiceProgress': '{}'}),
      throwsFormatException,
    );
    expect(
      () => ProfileProgressStore.validateBundle({
        'atlasSavedChapters': [1],
      }),
      throwsFormatException,
    );
  });
  test(
    'upload acknowledges revision and a new device restores the same data',
    () async {
      final api = FakeCloud(), store = ProfileProgressStore(prefs, userId: 'a');
      int restores = 0;
      final sync = ProfileSync(
        store: store,
        api: api,
        onRestored: () async {
          restores++;
        },
        canRestore: () => true,
      );
      addTearDown(sync.dispose);
      await store.setStringList('atlasSavedChapters', ['local']);
      await sync.sync();
      expect(store.dirty, isFalse);
      expect(store.revision, 1);
      final other = ProfileProgressStore(prefs, userId: 'other-cache');
      final download = ProfileSync(
        store: other,
        api: api,
        onRestored: () async {
          restores++;
        },
        canRestore: () => true,
      );
      addTearDown(download.dispose);
      await download.sync();
      expect(other.data, store.data);
      expect(restores, 1);
    },
  );
  test('offline changes survive restart and can be uploaded later', () async {
    final api = FakeCloud()..offline = true,
        store = ProfileProgressStore(prefs, userId: 'a');
    final sync = ProfileSync(
      store: store,
      api: api,
      onRestored: () async {},
      canRestore: () => true,
    );
    addTearDown(sync.dispose);
    await store.setStringList('atlasSavedChapters', ['offline']);
    await sync.sync();
    expect(sync.error, isNotNull);
    expect(ProfileProgressStore(prefs, userId: 'a').dirty, isTrue);
    api.offline = false;
    await sync.sync();
    expect(store.dirty, isFalse);
    expect(api.row!.data, store.data);
  });
  for (final useCloud in [true, false]) {
    test('two device conflict needs a choice: useCloud=$useCloud', () async {
      final api = FakeCloud()
        ..row = CloudProgress({
          'atlasSavedChapters': ['remote'],
        }, 2);
      final store = ProfileProgressStore(prefs, userId: 'a');
      await store.replace(
        {
          'atlasSavedChapters': ['old'],
        },
        cloudRevision: 1,
        pending: false,
      );
      await store.setStringList('atlasSavedChapters', ['local']);
      final sync = ProfileSync(
        store: store,
        api: api,
        onRestored: () async {},
        canRestore: () => true,
      );
      addTearDown(sync.dispose);
      await sync.sync();
      expect(sync.conflict, isNotNull);
      expect(api.writes, 0);
      await sync.resolve(useCloud: useCloud);
      expect(sync.conflict, isNull);
      expect(store.dirty, isFalse);
      expect(store.getStringList('atlasSavedChapters'), [
        useCloud ? 'remote' : 'local',
      ]);
      expect(jsonDecode(prefs.getString('cloudConflictBackupV1:a')!), {
        'atlasSavedChapters': ['local'],
      });
    });
  }
  test(
    'local edits made during upload stay dirty for the next request',
    () async {
      final api = FakeCloud()..saving = Completer<void>();
      final store = ProfileProgressStore(prefs, userId: 'a');
      final sync = ProfileSync(
        store: store,
        api: api,
        onRestored: () async {},
        canRestore: () => true,
      );
      addTearDown(sync.dispose);
      await store.setStringList('atlasSavedChapters', ['first']);
      final pending = sync.sync();
      await Future<void>.delayed(Duration.zero);
      await store.setStringList('atlasSavedChapters', ['second']);
      api.saving!.complete();
      await pending;
      expect(store.dirty, isTrue);
      expect(store.revision, 1);
      expect(api.row!.data['atlasSavedChapters'], ['first']);
      api.saving = null;
      await sync.sync();
      expect(api.row!.data['atlasSavedChapters'], ['second']);
      expect(store.dirty, isFalse);
    },
  );
  test(
    'automatic restore waits until an open quiz or reader is closed',
    () async {
      var atHome = false;
      int restores = 0;
      final store = ProfileProgressStore(prefs, userId: 'a');
      final api = FakeCloud()
        ..row = CloudProgress({
          'atlasSavedChapters': ['remote'],
        }, 1);
      final sync = ProfileSync(
        store: store,
        api: api,
        onRestored: () async {
          restores++;
        },
        canRestore: () => atHome,
      );
      addTearDown(sync.dispose);
      await sync.sync();
      expect(sync.remoteWaiting, isTrue);
      expect(store.data, isEmpty);
      expect(restores, 0);
      atHome = true;
      await sync.sync();
      expect(restores, 1);
      expect(sync.remoteWaiting, isFalse);
    },
  );
  test(
    'signing out while a download is pending cannot restore the old profile',
    () async {
      final api = FakeCloud()
        ..reading = Completer<void>()
        ..row = CloudProgress({
          'atlasSavedChapters': ['remote'],
        }, 1);
      final store = ProfileProgressStore(prefs, userId: 'a');
      int restores = 0;
      final sync = ProfileSync(
        store: store,
        api: api,
        onRestored: () async {
          restores++;
        },
        canRestore: () => true,
      );
      final pending = sync.sync();
      sync.dispose();
      api.reading!.complete();
      await pending;
      expect(store.data, isEmpty);
      expect(restores, 0);
    },
  );
  test('switching profiles replaces all displayed progress and restores guest play', () async {
    final state = QuizState();
    await state.initialize();
    await state.recordPractice('guest-question', true);
    await state.switchProgressProfile(ProfileProgressStore(prefs, userId: 'a'));
    expect(state.progress.mastered, isEmpty);
    await state.recordPractice('account-question', false);
    await state.switchProgressProfile(ProfileProgressStore(prefs));
    expect(state.progress.mastered, {'guest-question'});
    expect(state.progress.mistakes, isEmpty);
    await state.switchProgressProfile(ProfileProgressStore(prefs, userId: 'a'));
    expect(state.progress.mistakes, {'account-question'});
    expect(state.progress.mastered, isEmpty);
  });
}
