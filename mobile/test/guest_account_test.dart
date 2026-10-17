import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nepal_quiz/guest_account.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

class MemoryGuests extends GuestIdentityStore {
  final values = <String, GuestIdentity>{};
  bool failWrites = false;
  @override
  Future<GuestIdentity?> read(String origin) async =>
      values[normalizeServerUrl(origin)];
  @override
  Future<void> save(String origin, GuestIdentity identity) async {
    if (failWrites) throw StateError('Storage unavailable');
    values[normalizeServerUrl(origin)] = identity;
  }
}

void main() {
  test('guest secrets are 256-bit, unique and server-scoped', () async {
    final first = GuestIdentity.create('First', 'Bagmati');
    final second = GuestIdentity.create('Second', 'Koshi');
    expect(first.key, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(first.key, isNot(second.key));
    final store = MemoryGuests();
    await store.save('https://one.example/', first);
    expect((await store.read('https://one.example'))?.key, first.key);
    expect(await store.read('https://two.example'), isNull);
    expect(GuestIdentity.fromJson(first.toJson()).key, first.key);
  });

  test('expired guest token renews before retrying, without retrying server failures', () async {
    final calls = <String>[];
    var reads = 0;
    final api = NepalQuizApi(
      'https://quiz.example',
      client: MockClient((req) async {
        calls.add(req.url.path);
        if (req.url.path == '/api/auth/guest') {
          return http.Response(
            jsonEncode({
              'token': 'initial',
              'player': {'id': 'guest', 'isGuest': true},
            }),
            201,
          );
        }
        if (req.url.path == '/api/auth/guest/session') {
          expect(jsonDecode(req.body)['guestKey'], 'a' * 64);
          return http.Response(
            jsonEncode({
              'token': 'renewed',
              'player': {'id': 'guest'},
            }),
            200,
          );
        }
        if (reads++ == 0 || req.headers['Authorization'] == null) {
          return http.Response('{"error":"Sign in required"}', 401);
        }
        expect(req.headers['Authorization'], 'Bearer renewed');
        return http.Response('{"id":"guest","xp":10}', 200);
      }),
    );
    addTearDown(api.close);
    await api.joinGuest(
      guestKey: 'a' * 64,
      displayName: 'Guest',
      province: 'Bagmati',
    );
    expect((await api.profile())['xp'], 10);
    expect(calls, [
      '/api/auth/guest',
      '/api/me',
      '/api/auth/guest/session',
      '/api/me',
    ]);
    api.logout();
    expect(api.token, isNull);
    await expectLater(api.profile(), throwsA(isA<QuizApiException>()));
    expect(calls.last, '/api/me');
    expect(calls.where((path) => path == '/api/auth/guest/session').length, 1);
  });

  test('regular accounts and guest 503 failures do not auto-renew or replay requests', () async {
    var calls = 0;
    final api = NepalQuizApi(
      'https://quiz.example',
      client: MockClient((_) async {
        calls++;
        return http.Response('{"error":"Unavailable"}', 503);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.joinGuest(
        guestKey: 'a' * 64,
        displayName: 'Guest',
        province: 'Bagmati',
      ),
      throwsA(isA<QuizApiException>()),
    );
    expect(calls, 1);
    expect(api.token, isNull);
  });

  Future<void> launch(
    WidgetTester tester,
    MemoryGuests store,
    MockClient client,
    void Function(Map<String, dynamic>) connected,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GuestAccountPage(
                    serverUrl: 'https://quiz.example',
                    store: store,
                    createApi: (url) => NepalQuizApi(url, client: client),
                    onConnected: (api, player) async {
                      connected(player);
                      api.close();
                    },
                    onEmailSignIn: () async => false,
                  ),
                ),
              ),
              child: const Text('Open guest'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open guest'));
    await tester.pumpAndSettle();
  }

  http.Response service(http.Request request) => http.Response(
    jsonEncode(
      request.url.path == '/health'
          ? {'status': 'ok'}
          : {'service': 'nepal-quest', 'apiVersion': 1},
    ),
    200,
  );

  testWidgets(
    'nickname guest needs no email and persists identity before submitting',
    (tester) async {
      final store = MemoryGuests();
      Map<String, dynamic>? joined;
      final client = MockClient((request) async {
        if (request.url.path != '/api/auth/guest') return service(request);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(store.values['https://quiz.example']?.key, body['guestKey']);
        expect(body.containsKey('email'), isFalse);
        expect(body.containsKey('password'), isFalse);
        return http.Response(
          jsonEncode({
            'token': 'guest-token',
            'player': {
              'id': 'guest',
              'displayName': body['displayName'],
              'isGuest': true,
            },
          }),
          201,
        );
      });
      await launch(tester, store, client, (player) => joined = player);
      expect(find.text('Email'), findsNothing);
      await tester.enterText(find.byType(TextFormField), 'Anish');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bagmati').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue as guest'));
      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();
      expect(joined?['displayName'], 'Anish');
      expect(find.text('Open guest'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'saved guest reuses identity after a failed request and on reopening',
    (tester) async {
      final store = MemoryGuests();
      final identity = GuestIdentity.create('Returning learner', 'Koshi');
      await store.save('https://quiz.example', identity);
      var attempts = 0;
      final client = MockClient((request) async {
        if (request.url.path != '/api/auth/guest') return service(request);
        expect(jsonDecode(request.body)['guestKey'], identity.key);
        if (attempts++ == 0) {
          return http.Response('{"error":"Please try again"}', 503);
        }
        return http.Response(
          '{"token":"guest-token","player":{"id":"same-guest","xp":120}}',
          200,
        );
      });
      Map<String, dynamic>? joined;
      await launch(tester, store, client, (player) => joined = player);
      expect(find.text('Returning learner'), findsOneWidget);
      await tester.ensureVisible(find.text('Rejoin as guest'));
      await tester.tap(find.text('Rejoin as guest'));
      await tester.pumpAndSettle();
      expect(store.values['https://quiz.example']?.key, identity.key);
      await tester.ensureVisible(find.text('Rejoin as guest'));
      await tester.tap(find.text('Rejoin as guest'));
      await tester.pumpAndSettle();
      expect(joined?['xp'], 120);
      expect(attempts, 2);
    },
  );
}
