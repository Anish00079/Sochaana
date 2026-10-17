import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nepal_quiz/supabase_guest_session.dart';

void main() {
  test('guest session persists, refreshes once concurrently and restores the same UID', () async {
    var clock = DateTime.utc(2026, 9, 28);
    String? stored;
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      final body = jsonDecode(request.body) as Map;
      expect(request.headers['apikey'], 'test-publishable');
      expect(request.headers.containsKey('Authorization'), false);
      if (request.url.path.endsWith('/token')) {
        expect(body['refresh_token'], stored);
      }
      return http.Response(
        jsonEncode({
          'user': {'id': 'guest-id'},
          'access_token': 'access-$requests',
          'refresh_token': 'refresh-$requests',
          'expires_in': 120,
        }),
        200,
      );
    });
    final session = SupabaseGuestSession(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable',
      readRefreshToken: () async => stored,
      saveRefreshToken: (token) async {
        stored = token;
      },
      httpClient: client,
      now: () => clock,
    );
    await session.restore();
    expect(requests, 0);
    await session.signIn();
    expect(session.userId, 'guest-id');
    expect(stored, 'refresh-1');
    expect(await session.accessToken(), 'access-1');
    clock = clock.add(const Duration(seconds: 70));
    expect(await Future.wait([session.accessToken(), session.accessToken()]), [
      'access-2',
      'access-2',
    ]);
    expect(requests, 2);
    final restored = SupabaseGuestSession(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable',
      readRefreshToken: () async => stored,
      saveRefreshToken: (token) async {
        stored = token;
      },
      httpClient: client,
      now: () => clock,
    );
    await restored.restore();
    expect(restored.userId, 'guest-id');
    expect(requests, 3);
    await restored.signIn();
    expect(requests, 3);
  });
  test(
    'failed restore never silently creates a different anonymous account',
    () async {
      final paths = <String>[];
      final session = SupabaseGuestSession(
        url: 'https://example.supabase.co',
        publishableKey: 'test',
        readRefreshToken: () async => 'expired',
        saveRefreshToken: (_) async {},
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          return http.Response('{"error_code":"refresh_token_not_found"}', 400);
        }),
      );
      await expectLater(session.restore(), throwsException);
      expect(paths, ['/auth/v1/token']);
      expect(session.userId, isNull);
    },
  );
}
