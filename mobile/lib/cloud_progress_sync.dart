import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_progress_store.dart';

class CloudProgress {
  CloudProgress(this.data, this.revision);
  final Map<String, dynamic> data;
  final int revision;
}

abstract interface class ProgressCloudApi {
  Future<CloudProgress?> read(String userId);
  Future<int?> save(String userId, int revision, Map<String, dynamic> data);
}

class SupabaseProgressApi implements ProgressCloudApi {
  SupabaseProgressApi(this.client);
  final SupabaseClient client;
  @override
  Future<CloudProgress?> read(String userId) async {
    final row = await client
        .from('sochaanaa_progress')
        .select('data,revision')
        .eq('user_id', userId)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
    if (row == null) return null;
    final revision = row['revision'];
    if (revision is! int || revision < 1) {
      throw const FormatException('Invalid revision');
    }
    return CloudProgress(
      ProfileProgressStore.validateBundle(row['data']),
      revision,
    );
  }

  @override
  Future<int?> save(
    String userId,
    int revision,
    Map<String, dynamic> data,
  ) async {
    final row = await client
        .rpc(
          'save_sochaanaa_progress',
          params: {
            'p_user_id': userId,
            'p_expected_revision': revision,
            'p_data': data,
          },
        )
        .timeout(const Duration(seconds: 15));
    return row['conflict'] == true ? null : row['revision'] as int;
  }
}

class ProfileSync extends ChangeNotifier {
  ProfileSync({
    required this.store,
    required this.api,
    required this.onRestored,
    required this.canRestore,
  }) {
    store.addListener(_changed);
  }
  final ProfileProgressStore store;
  final ProgressCloudApi api;
  final Future<void> Function() onRestored;
  final bool Function() canRestore;
  bool busy = false, _disposed = false, _again = false, remoteWaiting = false;
  String? error;
  CloudProgress? conflict;
  DateTime? lastSynced;
  Timer? _timer;
  String get status =>
      error ??
      (conflict != null
          ? 'Changes on both devices need your choice.'
          : remoteWaiting
          ? 'Cloud progress is ready. Return Home to load it.'
          : busy
          ? 'Syncing progress…'
          : store.dirty
          ? 'Progress saved here. Waiting to sync.'
          : lastSynced != null
          ? 'Progress is synced.'
          : 'Progress is saved on this device.');
  void _changed() {
    if (_disposed) return;
    notifyListeners();
    if (!store.dirty || conflict != null) return;
    if (busy) {
      _again = true;
      return;
    }
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), sync);
  }

  Future<void> _restore(CloudProgress remote, {bool force = false}) async {
    if (force) {
      await store.replace(
        remote.data,
        cloudRevision: remote.revision,
        pending: false,
      );
    } else if (!await store.restoreIfClean(remote.data, remote.revision)) {
      _again = true;
      return;
    }
    if (!_disposed) await onRestored();
  }

  Future<void> sync() async {
    if (_disposed || store.userId == null || conflict != null) return;
    if (busy) {
      _again = true;
      return;
    }
    _timer?.cancel();
    busy = true;
    error = null;
    _again = false;
    notifyListeners();
    try {
      final remote = await api.read(store.userId!);
      if (_disposed) return;
      final remoteRevision = remote?.revision ?? 0;
      if (remote != null && sameBundle(store.data, remote.data)) {
        await store.acknowledge(remoteRevision, remote.data);
      } else if (store.dirty) {
        if (store.revision != remoteRevision) {
          conflict = remote ?? CloudProgress({}, 0);
          return;
        }
        final sent = store.data;
        final revision = await api.save(store.userId!, remoteRevision, sent);
        if (_disposed) return;
        if (revision == null) {
          _again = true;
          return;
        }
        await store.acknowledge(revision, sent);
      } else if (remote != null &&
          (remoteRevision != store.revision ||
              !sameBundle(store.data, remote.data))) {
        if (!canRestore()) {
          remoteWaiting = true;
          return;
        }
        await _restore(remote);
      } else if (remote == null && store.revision != 0) {
        // A reset remote row must not erase a surviving local copy.
        await store.replace(
          store.data,
          cloudRevision: 0,
          pending: store.data.isNotEmpty,
        );
        _again = store.dirty;
      }
      remoteWaiting = false;
      lastSynced = DateTime.now();
    } on PostgrestException catch (e) {
      error = ['PGRST205', 'PGRST202', '42P01', '42501'].contains(e.code)
          ? 'Cloud sync needs project setup. Progress is saved here.'
          : 'Cloud sync could not finish. Your progress is saved here.';
    } on FormatException {
      error = 'Cloud progress could not be read. Your local copy is safe.';
    } catch (_) {
      error = 'Could not reach cloud sync. Progress is saved here.';
      if (!_disposed) _timer = Timer(const Duration(seconds: 30), sync);
    } finally {
      busy = false;
      if (!_disposed) {
        notifyListeners();
        if (error == null && conflict == null && (_again || store.dirty)) {
          _timer = Timer(const Duration(seconds: 1), sync);
        }
      }
    }
  }

  Future<void> resolve({required bool useCloud}) async {
    final selected = conflict;
    if (selected == null || busy || _disposed) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      // Keep the displaced device copy locally for support/recovery.
      if (!await store.prefs.setString(
        'cloudConflictBackupV1:${store.userId}',
        jsonEncode(store.data),
      )) {
        throw StateError('Backup failed');
      }
      if (useCloud) {
        await _restore(selected, force: true);
      } else {
        // Rebase without changing the local data; CAS still rejects any newer cloud edit.
        await store.replace(
          store.data,
          cloudRevision: selected.revision,
          pending: true,
        );
      }
      conflict = null;
    } catch (_) {
      error = 'Could not save this choice. Please try again.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
    if (conflict == null && !_disposed) await sync();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    store.removeListener(_changed);
    super.dispose();
  }
}
