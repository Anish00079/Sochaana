import 'dart:convert';
import 'dart:io';

import 'package:nepal_quiz/supabase_config.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nepal_quiz/google_sign_in.dart';

void main() {
  test(
    'Google returns to the deployed app path without callback parameters',
    () {
      expect(
        googleAuthReturnUrl(
          Uri.parse(
            'https://sochaanaa.netlify.app/play/?code=old#error=cancelled',
          ),
          web: true,
        ),
        'https://sochaanaa.netlify.app/play/',
      );
      expect(
        googleAuthReturnUrl(Uri.parse('http://localhost:5173/'), web: true),
        'http://localhost:5173/',
      );
      expect(
        googleAuthReturnUrl(Uri.parse('http://localhost/'), web: false),
        mobileAuthRedirect,
      );
    },
  );
  test(
    'Android auth return URI is valid and matches the installed intent filter',
    () {
      final callback = Uri.parse(mobileAuthRedirect);
      expect(callback.isAbsolute, isTrue);
      expect(callback.host, 'login-callback');
      expect(callback.path, '/');
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:scheme="${callback.scheme}"'));
      expect(manifest, contains('android:host="${callback.host}"'));
    },
  );
  for (final enabled in [true, false]) {
    test('Google availability follows project settings: $enabled', () async {
      final transport = MockClient((request) async {
        expect(request.url.path, '/auth/v1/settings');
        expect(request.headers['apikey'], startsWith('sb_publishable_'));
        expect(request.headers.containsKey('authorization'), isFalse);
        expect(request.body, isEmpty);
        return http.Response(
          jsonEncode({
            'external': {'google': enabled},
          }),
          200,
        );
      });
      expect(await googleSignInEnabled(transport: transport), enabled);
      transport.close();
    });
  }
  test('a failed settings request does not authorize navigation', () async {
    final transport = MockClient((_) async => http.Response('{}', 503));
    await expectLater(
      googleSignInEnabled(transport: transport),
      throwsStateError,
    );
    transport.close();
  });
  test('malformed settings are not treated as enabled', () async {
    final transport = MockClient(
      (_) async => http.Response('{"external":{"google":"true"}}', 200),
    );
    await expectLater(
      googleSignInEnabled(transport: transport),
      throwsFormatException,
    );
    transport.close();
  });
}
