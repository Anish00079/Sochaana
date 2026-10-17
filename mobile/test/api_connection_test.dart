import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

void main() {
  test(
    'server URLs normalize consistently and reject credentials or API paths',
    () {
      expect(
        normalizeServerUrl(' https://quest.onrender.com/ '),
        'https://quest.onrender.com',
      );
      expect(
        normalizeServerUrl('http://192.168.1.20:3000'),
        'http://192.168.1.20:3000',
      );
      for (final invalid in [
        'ftp://example.com',
        'https://example.com/api',
        'https://u:p@example.com',
        'https://example.com?token=x',
        'not a server',
      ]) {
        expect(() => normalizeServerUrl(invalid), throwsFormatException);
      }
    },
  );

  test('connection check verifies health and service identity without submitting credentials', () async {
    final paths = <String>[];
    final api = NepalQuizApi(
      'https://quest.onrender.com',
      client: MockClient((request) async {
        paths.add(request.url.path);
        expect(request.method, 'GET');
        expect(request.body, isEmpty);
        return http.Response(
          jsonEncode(
            request.url.path == '/health'
                ? {'status': 'ok', 'database': 'ok'}
                : {'service': 'nepal-quest', 'apiVersion': 1},
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await api.checkConnection();
    expect(paths, ['/health', '/api/config']);
  });

  test('HTML proxy failures become useful errors and never trigger automatic POST retries', () async {
    var requests = 0;
    final api = NepalQuizApi(
      'https://quest.onrender.com',
      client: MockClient((_) async {
        requests++;
        return http.Response('<html>Bad gateway</html>', 502);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.login('a@example.com', 'example-password'),
      throwsA(
        isA<QuizApiException>().having(
          (e) => e.message,
          'message',
          contains('temporarily unavailable'),
        ),
      ),
    );
    expect(requests, 1);
  });

  test('a healthy unrelated website is rejected as a quiz server', () async {
    final api = NepalQuizApi(
      'https://other.example.com',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path == '/health'
                ? {'status': 'ok'}
                : {'service': 'other'},
          ),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    await expectLater(api.checkConnection(), throwsA(isA<QuizApiException>()));
  });
}
