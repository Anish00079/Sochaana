import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'online_player_api.dart';
import 'online_room_api.dart';
import 'supabase_config.dart';
import 'supabase_guest_session.dart';

const supabaseLeaderboardEnabled = bool.fromEnvironment(
  'SUPABASE_LEADERBOARD_ENABLED',
);

/// Database functions grade answers; the client never supplies a score or UID.
class SupabaseQuizApi extends OnlinePlayerApi implements OnlineRoomApi {
  SupabaseQuizApi._(this.catalog, this._shared, this._guest, this._http)
    : _boundUserId = _shared?.auth.currentUser?.id ?? _guest?.userId,
      super(supabaseProjectUrl);
  final List<Map<String, dynamic>> catalog;
  final SupabaseClient? _shared;
  final SupabaseGuestSession? _guest;
  final http.Client _http;
  String? _boundUserId;
  static const _storage = FlutterSecureStorage();
  static final _storageKey =
      'supabaseLeaderboardRefreshToken:$supabaseProjectUrl';
  static Future<SupabaseGuestSession>? _guestSession;

  static Future<SupabaseQuizApi> open(
    List<Map<String, dynamic>> categories,
  ) async {
    final shared = Supabase.instance.client;
    final httpClient = http.Client();
    if (shared.auth.currentUser != null) {
      return SupabaseQuizApi._(categories, shared, null, httpClient);
    }
    try {
      final operation = _guestSession ??= _restoreGuest();
      try {
        return SupabaseQuizApi._(categories, null, await operation, httpClient);
      } catch (_) {
        if (identical(_guestSession, operation)) _guestSession = null;
        rethrow;
      }
    } catch (_) {
      httpClient.close();
      rethrow;
    }
  }

  // Share one refresh chain across account/profile pages in the running app.
  static Future<SupabaseGuestSession> _restoreGuest() async {
    final authHttp = http.Client();
    final guest = SupabaseGuestSession(
      url: supabaseProjectUrl,
      publishableKey: supabasePublishableKey,
      readRefreshToken: () => _storage.read(key: _storageKey),
      saveRefreshToken: (token) =>
          _storage.write(key: _storageKey, value: token),
      httpClient: authHttp,
    );
    try {
      await guest.restore();
      return guest;
    } catch (_) {
      authHttp.close();
      rethrow;
    }
  }

  @override
  String? get userId => _shared?.auth.currentUser?.id ?? _guest?.userId;
  @override
  bool get isGuest =>
      _guest != null || (_shared?.auth.currentUser?.isAnonymous ?? true);
  @override
  List<String> get leaderboardPeriods => const [
    'daily',
    'weekly',
    'monthly',
    'all',
  ];

  Future<dynamic> _call(
    String action, [
    Map<String, dynamic> data = const {},
  ]) => _rpc('quiz_api', action, data);

  @override
  Future<Map<String, dynamic>> roomAction(
    String action, [
    Map<String, dynamic> data = const {},
  ]) async => Map<String, dynamic>.from(await _rpc('room_api', action, data));

  Future<dynamic> _rpc(
    String rpc,
    String action,
    Map<String, dynamic> data,
  ) async {
    if (userId == null || userId != _boundUserId) {
      throw QuizApiException(
        401,
        'Your account changed. Reconnect to online play.',
      );
    }
    if (_shared != null) {
      try {
        final result = await _shared.rpc(
          rpc,
          params: {'action': action, 'data': data},
        );
        if (userId != _boundUserId) {
          throw QuizApiException(
            401,
            'Your account changed. Reconnect to online play.',
          );
        }
        return result;
      } on PostgrestException catch (error) {
        throw _apiError(error.code, error.message);
      }
    }
    final token = await _guest!.accessToken();
    final response = await _http
        .post(
          Uri.parse('$supabaseProjectUrl/rest/v1/rpc/$rpc'),
          headers: {
            'apikey': supabasePublishableKey,
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'action': action, 'data': data}),
        )
        .timeout(const Duration(seconds: 30));
    final result = jsonDecode(response.body);
    if (response.statusCode >= 400) {
      throw _apiError(
        result is Map ? result['code'] as String? : null,
        result is Map
            ? (result['message'] as String? ?? 'Please try again.')
            : 'Please try again.',
      );
    }
    return result;
  }

  QuizApiException _apiError(String? code, String message) =>
      code == 'PGRST202' || code == '42P01'
      ? QuizApiException(
          503,
          'Online play is being set up. Please try again later.',
        )
      : QuizApiException(code == 'P0002' ? 404 : 400, message);

  @override
  Future<Map<String, dynamic>> connectPlayer(
    String name,
    String province,
  ) async {
    if (_guest != null) {
      if (userId == null) await _guest.signIn();
      _boundUserId ??= userId;
    }
    return {
      ...Map<String, dynamic>.from(
        await _call('registerPlayer', {
          'displayName': name,
          'province': province,
        }),
      ),
      'isGuest': isGuest,
    };
  }

  @override
  Future<dynamic> categories() async => catalog;
  @override
  Future<dynamic> profile() async => {
    ...Map<String, dynamic>.from(await _call('playerProfile')),
    'isGuest': isGuest,
  };
  @override
  Future<dynamic> startQuiz({String? category, int count = 10}) =>
      _call('startQuiz', {'count': count, 'category': ?category});
  @override
  Future<dynamic> quiz(String id) => _call('getQuiz', {'quizId': id});
  @override
  Future<dynamic> answer(String quizId, String questionId, int choice) => _call(
    'submitAnswer',
    {'quizId': quizId, 'questionId': questionId, 'choice': choice},
  );
  @override
  Future<dynamic> results(String id) => _call('quizResults', {'quizId': id});
  @override
  Future<dynamic> leaderboard({String? province}) async => (await _call(
    'getLeaderboard',
    {'period': 'all', 'province': ?province},
  ))['entries'];
  @override
  Future<Map<String, dynamic>> seasonalLeaderboard({
    String period = 'monthly',
    String? province,
  }) async => Map<String, dynamic>.from(
    await _call('getLeaderboard', {'period': period, 'province': ?province}),
  );
  @override
  void close() {
    _http.close();
    super.close();
  }
}
