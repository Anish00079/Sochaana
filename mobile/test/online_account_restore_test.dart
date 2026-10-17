import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/cloud_accounts.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/online_player_api.dart';
import 'package:nepal_quiz/profile_progress_store.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExistingPlayerApi extends OnlinePlayerApi {
  ExistingPlayerApi(this.userId, this.result) : super('https://example.test');
  @override
  final String userId;
  final Future<Map<String, dynamic>> result;
  int reads = 0;
  bool closed = false;
  @override
  bool get isGuest => false;
  @override
  Future<Map<String, dynamic>> profile() {
    reads++;
    return result;
  }

  @override
  Future<List<Map<String, dynamic>>> categories() async => [];
  @override
  Future<Map<String, dynamic>> connectPlayer(String name, String province) =>
      throw StateError('Restoring a session must not register another player');
  @override
  void close() {
    closed = true;
    super.close();
  }
}

class TestAccounts extends CloudAccounts {
  TestAccounts(SupabaseClient client, ProfileProgressStore store)
    : super(
        client: client,
        store: store,
        switchProfile: (_) async {},
        reloadProfile: () async {},
        canRestore: () => true,
      );
  User? identity;
  @override
  User? get user => identity;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const userId = '11111111-1111-4111-8111-111111111111';
  late QuizState state;
  late TestAccounts accounts;
  late SupabaseClient auth;
  late ExistingPlayerApi player;
  late Completer<Map<String, dynamic>> response;
  var opens = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
    final prefs = await SharedPreferences.getInstance();
    response = Completer();
    player = ExistingPlayerApi(userId, response.future);
    opens = 0;
    state = QuizState(
      progressStore: ProfileProgressStore(prefs, userId: userId),
      openOnlineApi: (_) async {
        opens++;
        return player;
      },
    );
    await state.initialize();
    auth = SupabaseClient(
      'https://example.test',
      'public-test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    accounts = TestAccounts(auth, state.progressStore)
      ..identity = User(
        id: userId,
        appMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
        userMetadata: {},
      );
    state.cloud = accounts;
  });
  tearDown(() async {
    state.signOut();
    accounts.dispose();
    await auth.dispose();
  });

  test(
    'signed-in player connects once, without another registration',
    () async {
      final first = state.restoreSignedInOnline();
      final second = state.restoreSignedInOnline();
      response.complete({'id': userId, 'displayName': 'Learner'});
      await Future.wait([first, second]);
      expect(opens, 1);
      expect(player.reads, 1);
      expect(state.api, same(player));
      expect(state.player?['id'], userId);
      expect(player.closed, isFalse);
      await state.restoreSignedInOnline();
      expect(opens, 1);
    },
  );

  test('a late restore cannot reconnect a signed-out account', () async {
    final pending = state.restoreSignedInOnline();
    await Future<void>.delayed(Duration.zero);
    accounts.identity = null;
    state.signOut();
    response.complete({'id': userId});
    await pending;
    expect(state.api, isNull);
    expect(state.player, isNull);
    expect(player.closed, isTrue);
  });

  test(
    'a new account needs profile setup, not another authentication',
    () async {
      final pending = state.restoreSignedInOnline();
      await Future<void>.delayed(Duration.zero);
      response.completeError(
        QuizApiException(404, 'Create your player profile first.'),
      );
      await pending;
      expect(accounts.user?.id, userId);
      expect(state.api, isNull);
      expect(player.closed, isTrue);
    },
  );

  test(
    'connection errors can be retried with the same signed-in account',
    () async {
      final pending = state.restoreSignedInOnline();
      await Future<void>.delayed(Duration.zero);
      response.completeError(QuizApiException(503, 'Unavailable'));
      await expectLater(pending, throwsA(isA<QuizApiException>()));
      expect(player.closed, isTrue);
      player = ExistingPlayerApi(userId, Future.value({'id': userId}));
      await state.restoreSignedInOnline();
      expect(opens, 2);
      expect(state.api, same(player));
    },
  );

  test('guest browsing does not open a signed-in online connection', () async {
    accounts.identity = null;
    await state.restoreSignedInOnline();
    expect(opens, 0);
    expect(state.api, isNull);
    response.complete({});
  });
}
