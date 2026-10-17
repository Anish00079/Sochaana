import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Preserve /play/ on the published website, without callback query parameters.
String googleAuthReturnUrl(Uri page, {required bool web}) => web
    ? Uri(
        scheme: page.scheme,
        host: page.host,
        port: page.hasPort ? page.port : null,
        path: page.path,
      ).toString()
    : mobileAuthRedirect;

Future<void> beginGoogleSignIn(SupabaseClient client) async {
  if (!await googleSignInEnabled()) {
    throw StateError(
      'Google sign-in is not available yet. You can continue as a guest.',
    );
  }
  final launched = await client.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: googleAuthReturnUrl(Uri.base, web: kIsWeb),
    authScreenLaunchMode: kIsWeb
        ? LaunchMode.platformDefault
        : LaunchMode.externalApplication,
    queryParams: {'prompt': 'select_account'},
  );
  if (!launched) {
    throw StateError('Could not open Google sign-in. Please try again.');
  }
}

/// Check public provider availability before navigating away from the app.
/// No user details, tokens or client secrets are sent to this endpoint.
Future<bool> googleSignInEnabled({http.Client? transport}) async {
  final client = transport ?? http.Client();
  try {
    final response = await client
        .get(
          Uri.parse('$supabaseProjectUrl/auth/v1/settings'),
          headers: {'apikey': supabasePublishableKey},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw StateError(
        'Could not connect to Google. Please check your connection or continue as a guest.',
      );
    }
    final settings = jsonDecode(response.body);
    if (settings is! Map ||
        settings['external'] is! Map ||
        settings['external']['google'] is! bool) {
      throw const FormatException('Invalid provider settings');
    }
    return settings['external']['google'] as bool;
  } finally {
    if (transport == null) client.close();
  }
}
