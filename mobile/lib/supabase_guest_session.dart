import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

/// Isolated REST auth avoids broadcasting guest sign-ins into personal backups.
class SupabaseGuestSession {
  SupabaseGuestSession({
    required this.url,
    required this.publishableKey,
    required this.readRefreshToken,
    required this.saveRefreshToken,
    required this.httpClient,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final String url, publishableKey;
  final Future<String?> Function() readRefreshToken;
  final Future<void> Function(String) saveRefreshToken;
  final http.Client httpClient;
  final DateTime Function() now;
  String? userId, _accessToken, _refreshToken;
  DateTime? _expiresAt;
  Future<void>? _renewal;
  bool _needsPersistence = false;

  Future<void> restore() async {
    _refreshToken = await readRefreshToken();
    if (_refreshToken != null) await _refresh();
  }

  Future<void> signIn() async {
    if (userId == null) await _request('/signup', {});
  }

  Future<String> accessToken() async {
    if (userId == null) {
      throw QuizApiException(401, 'Reconnect to online play.');
    }
    if (_expiresAt == null ||
        !now().add(const Duration(seconds: 60)).isBefore(_expiresAt!)) {
      await _refresh();
    }
    if (_needsPersistence) {
      await saveRefreshToken(_refreshToken!);
      _needsPersistence = false;
    }
    return _accessToken!;
  }

  Future<void> _refresh() async {
    final operation = _renewal ??= _performRefresh();
    try {
      await operation;
    } finally {
      if (identical(_renewal, operation)) _renewal = null;
    }
  }

  Future<void> _performRefresh() async {
    // Another browser tab may already have rotated the stored credential.
    final latest = await readRefreshToken() ?? _refreshToken;
    await _request('/token?grant_type=refresh_token', {
      'refresh_token': latest,
    });
  }

  Future<void> _request(String path, Map<String, dynamic> body) async {
    final response = await httpClient
        .post(
          Uri.parse('$url/auth/v1$path'),
          headers: {
            'apikey': publishableKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw QuizApiException(
        response.statusCode,
        data['error_code'] == 'anonymous_provider_disabled'
            ? 'Guest sign-in is not enabled yet. Please try again later.'
            : 'Could not restore your guest account. Check your connection and try again.',
      );
    }
    final uid = (data['user'] as Map?)?['id'];
    if (uid is! String ||
        data['access_token'] is! String ||
        data['refresh_token'] is! String ||
        data['expires_in'] is! num) {
      throw QuizApiException(502, 'Could not read the sign-in response.');
    }
    if (userId != null && uid != userId) {
      throw QuizApiException(
        401,
        'Your account changed. Reconnect to online play.',
      );
    }
    userId = uid;
    _accessToken = data['access_token'] as String;
    _refreshToken = data['refresh_token'] as String;
    _expiresAt = now().add(
      Duration(seconds: (data['expires_in'] as num).toInt()),
    );
    _needsPersistence = true;
    await saveRefreshToken(_refreshToken!);
    _needsPersistence = false;
  }
}
