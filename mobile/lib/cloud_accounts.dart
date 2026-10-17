import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud_progress_sync.dart';
import 'profile_progress_store.dart';

class CloudAccounts extends ChangeNotifier with WidgetsBindingObserver {
  CloudAccounts({
    required this.client,
    required this.store,
    required this.switchProfile,
    required this.reloadProfile,
    required this.canRestore,
  });
  final SupabaseClient client;
  ProfileProgressStore store;
  final Future<void> Function(ProfileProgressStore) switchProfile;
  final Future<void> Function() reloadProfile;
  final bool Function() canRestore;
  ProfileSync? sync;
  bool recovery = false, switching = false;
  String? accountError;
  StreamSubscription<AuthState>? _auth;
  Future<void> _queue = Future.value();
  int _generation = 0;
  String? _targetId;
  bool _disposed = false;
  User? get user => client.auth.currentUser;
  void start() {
    _targetId = store.userId;
    WidgetsBinding.instance.addObserver(this);
    _auth = client.auth.onAuthStateChange.listen(
      (event) {
        if (event.event == AuthChangeEvent.passwordRecovery) {
          recovery = true;
          notifyListeners();
        }
        if (event.session?.user.id != _targetId) {
          final generation = ++_generation;
          final id = event.session?.user.id;
          _targetId = id;
          // Do not await Supabase auth operations inside its event callback.
          _queue = _queue.then((_) async {
            await Future<void>.delayed(Duration.zero);
            if (_disposed || generation != _generation) return;
            switching = true;
            accountError = null;
            notifyListeners();
            sync?.removeListener(_syncChanged);
            sync?.dispose();
            sync = null;
            try {
              final next = ProfileProgressStore(store.prefs, userId: id);
              await switchProfile(next);
              if (_disposed || generation != _generation) return;
              store = next;
              if (id == null) recovery = false;
              _startSync();
            } catch (_) {
              accountError =
                  'Could not open this profile. Restart the app to try again.';
            } finally {
              switching = false;
              if (!_disposed) notifyListeners();
            }
          });
        } else if (event.event == AuthChangeEvent.tokenRefreshed) {
          unawaited(sync?.sync());
        }
      },
      onError: (Object error) {
        accountError =
            error is AuthException &&
                (error.code == 'access_denied' ||
                    error.code == 'user_cancelled')
            ? 'Sign-in was cancelled. You can try again or keep playing as a guest.'
            : 'Your account connection needs attention. Try signing in again.';
        if (!_disposed) notifyListeners();
      },
    );
    _startSync();
  }

  void _startSync() {
    if (store.userId == null) return;
    sync = ProfileSync(
      store: store,
      api: SupabaseProgressApi(client),
      onRestored: reloadProfile,
      canRestore: canRestore,
    )..addListener(_syncChanged);
    unawaited(sync!.sync());
  }

  void _syncChanged() {
    if (!_disposed) notifyListeners();
  }

  Future<void> importGuest() async {
    final target = store;
    if (target.userId == null || target.data.isNotEmpty || sync?.busy == true) {
      return;
    }
    final guest = ProfileProgressStore(store.prefs);
    await target.replace(
      guest.data,
      cloudRevision: target.revision,
      pending: true,
    );
    if (store == target) {
      await reloadProfile();
      await sync?.sync();
    }
  }

  void recovered() {
    recovery = false;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sync?.sync());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _auth?.cancel();
    sync?.removeListener(_syncChanged);
    sync?.dispose();
    super.dispose();
  }
}

/// Only apply an automatic cloud download while no reader/quiz is in progress.
class ProgressRouteObserver extends NavigatorObserver {
  final routes = <Route<dynamic>>[];
  VoidCallback? onHome;
  bool get atHome => routes.length <= 1;
  void _changed() {
    if (atHome) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onHome?.call());
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : routes.indexOf(oldRoute);
    if (i >= 0) {
      if (newRoute == null) {
        routes.removeAt(i);
      } else {
        routes[i] = newRoute;
      }
    }
    _changed();
  }
}
