import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as io;

/// Use the same public HTTPS backend URL on every player's device.
/// Tokens stay in memory; add platform-appropriate secure storage in the app.
class NepalQuizApi {
  NepalQuizApi(String baseUrl, {http.Client? client})
    : baseUrl = normalizeServerUrl(baseUrl),
      _http = client ?? http.Client();

  final String baseUrl;
  final http.Client _http;
  String? token;
  String? _guestKey;
  Future<void>? _guestRenewal;
  io.Socket? _socket;

  Future<dynamic> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
    bool renewGuest = true,
  ]) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers['Content-Type'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);
    final response = await _http
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 30));
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw QuizApiException(
        response.statusCode,
        response.statusCode >= 500
            ? 'The server is temporarily unavailable. Please try again shortly.'
            : 'This address did not return quiz data. Check the server address.',
      );
    }
    if (response.statusCode == 401 &&
        renewGuest &&
        _guestKey != null &&
        !path.startsWith('/api/auth/')) {
      await _renewGuestSession();
      return _request(method, path, body, false);
    }
    if (response.statusCode >= 400) {
      throw QuizApiException(
        response.statusCode,
        decoded is Map && decoded['error'] is String
            ? decoded['error'] as String
            : 'Request failed. Please try again.',
      );
    }
    return decoded;
  }

  /// Checks the service before account details are submitted.
  Future<void> checkConnection() async {
    final health = await _request('GET', '/health');
    final config = await _request('GET', '/api/config');
    if (health is! Map ||
        health['status'] != 'ok' ||
        config is! Map ||
        config['service'] != 'nepal-quest' ||
        config['apiVersion'] != 1) {
      throw QuizApiException(
        502,
        'This address is not a compatible Nepal Quest server.',
      );
    }
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String displayName,
    required String province,
  }) async {
    final result = await _request('POST', '/api/auth/register', {
      'email': email,
      'password': password,
      'displayName': displayName,
      'province': province,
    });
    token = result['token'] as String;
    _guestKey = null;
    return Map<String, dynamic>.from(result['player']);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final result = await _request('POST', '/api/auth/login', {
      'email': email,
      'password': password,
    });
    token = result['token'] as String;
    _guestKey = null;
    return Map<String, dynamic>.from(result['player']);
  }

  Future<Map<String, dynamic>> joinGuest({
    required String guestKey,
    required String displayName,
    required String province,
  }) async {
    final result = await _request('POST', '/api/auth/guest', {
      'guestKey': guestKey,
      'displayName': displayName,
      'province': province,
    }, false);
    _guestKey = guestKey;
    token = result['token'] as String;
    return Map<String, dynamic>.from(result['player']);
  }

  Future<Map<String, dynamic>> resumeGuest(String guestKey) async {
    final result = await _request('POST', '/api/auth/guest/session', {
      'guestKey': guestKey,
    }, false);
    _guestKey = guestKey;
    token = result['token'] as String;
    return Map<String, dynamic>.from(result['player']);
  }

  Future<void> _renewGuestSession() async {
    final key = _guestKey!;
    final renewal = _guestRenewal ??= (() async {
      final result = await _request('POST', '/api/auth/guest/session', {
        'guestKey': key,
      }, false);
      if (_guestKey == key) token = result['token'] as String;
    })();
    try {
      await renewal;
    } finally {
      if (identical(_guestRenewal, renewal)) _guestRenewal = null;
    }
  }

  List<String> get leaderboardPeriods => const ['weekly', 'monthly'];

  Future<dynamic> categories() => _request('GET', '/api/categories');
  Future<dynamic> profile() => _request('GET', '/api/me');
  Future<dynamic> lessons(String category) =>
      _request('GET', '/api/lessons/${Uri.encodeComponent(category)}');
  Future<dynamic> leaderboard({String? province}) => _request(
    'GET',
    '/api/leaderboard?country=NP${province == null ? '' : '&province=${Uri.encodeQueryComponent(province)}'}',
  );
  Future<Map<String, dynamic>> seasonalLeaderboard({
    String period = 'monthly',
    String? province,
  }) async => Map<String, dynamic>.from(
    await _request(
      'GET',
      '/api/leaderboard/season?period=${Uri.encodeQueryComponent(period)}${province == null ? '' : '&province=${Uri.encodeQueryComponent(province)}'}',
    ),
  );
  Future<dynamic> startQuiz({String? category, int count = 10}) => _request(
    'POST',
    '/api/quizzes',
    {'count': count, if (category != null) 'category': category},
  );
  Future<dynamic> quiz(String id) =>
      _request('GET', '/api/quizzes/${Uri.encodeComponent(id)}');
  Future<dynamic> answer(String quizId, String questionId, int choice) =>
      _request('POST', '/api/quizzes/${Uri.encodeComponent(quizId)}/answers', {
        'questionId': questionId,
        'choice': choice,
      });
  Future<dynamic> results(String id) =>
      _request('GET', '/api/quizzes/${Uri.encodeComponent(id)}/results');
  Future<dynamic> createRoom({String? category}) => _request(
    'POST',
    '/api/rooms',
    {if (category != null) 'category': category},
  );
  Future<dynamic> joinRoom(String code) =>
      _request('POST', '/api/rooms/${Uri.encodeComponent(code)}/join', {});
  Future<dynamic> room(String code) =>
      _request('GET', '/api/rooms/${Uri.encodeComponent(code)}');
  Future<dynamic> startRoom(String code, {int count = 10}) => _request(
    'POST',
    '/api/rooms/${Uri.encodeComponent(code)}/start',
    {'count': count},
  );
  Uri imageUri(String path) => Uri.parse(baseUrl).resolve(path);

  /// Re-subscribes after connection loss; REST [room] can also refresh state.
  void watchRoom(
    String code,
    void Function(Map<String, dynamic>) onUpdate, {
    required void Function(String) onError,
  }) {
    if (token == null) throw StateError('Sign in before watching a room');
    _socket?.dispose();
    final socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );
    _socket = socket;
    socket.onConnect((_) {
      socket.emitWithAck(
        'room:watch',
        code,
        ack: (dynamic result) {
          if (result is Map && result['ok'] == true) {
            onUpdate(Map<String, dynamic>.from(result['room']));
          } else {
            onError('Unable to watch room');
          }
        },
      );
    });
    socket.on(
      'room:update',
      (dynamic value) => onUpdate(Map<String, dynamic>.from(value as Map)),
    );
    socket.onConnectError((dynamic error) => onError(error.toString()));
    socket.connect();
  }

  void stopWatchingRoom() {
    _socket?.dispose();
    _socket = null;
  }

  void logout() {
    token = null;
    _guestKey = null;
    stopWatchingRoom();
  }

  void close() {
    logout();
    _http.close();
  }
}

String normalizeServerUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.userInfo.isNotEmpty ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    throw const FormatException(
      'Enter the server’s http:// or https:// address',
    );
  }
  return uri.origin;
}

class QuizApiException implements Exception {
  QuizApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => 'QuizApiException($status): $message';
}
