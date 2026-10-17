import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

import 'online_player_api.dart';

const firebaseLeaderboardEnabled = bool.fromEnvironment('FIREBASE_ENABLED');

/// Configuration comes from --dart-define-from-file; never use Admin credentials.
class FirebaseQuizApi extends OnlinePlayerApi {
  FirebaseQuizApi._(this.auth, this.functions, this.catalog)
    : super('https://${auth.app.options.projectId}.firebaseapp.com');

  final FirebaseAuth auth;
  final FirebaseFunctions functions;
  final List<Map<String, dynamic>> catalog;

  static Future<FirebaseQuizApi> open(
    List<Map<String, dynamic>> categories,
  ) async {
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    if (projectId.isEmpty ||
        apiKey.isEmpty ||
        appId.isEmpty ||
        senderId.isEmpty) {
      throw QuizApiException(503, 'Online play has not been configured yet.');
    }
    final existingApp = Firebase.apps
        .where((app) => app.name == 'quiz-leaderboard')
        .firstOrNull;
    final app =
        existingApp ??
        await Firebase.initializeApp(
          name: 'quiz-leaderboard',
          options: const FirebaseOptions(
            projectId: projectId,
            apiKey: apiKey,
            appId: appId,
            messagingSenderId: senderId,
            authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
          ),
        );
    final auth = FirebaseAuth.instanceFor(app: app);
    final functions = FirebaseFunctions.instanceFor(
      app: app,
      region: const String.fromEnvironment(
        'FIREBASE_REGION',
        defaultValue: 'asia-south1',
      ),
    );
    const emulator = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    if (emulator.isNotEmpty && existingApp == null) {
      if (kReleaseMode) {
        throw StateError('Firebase emulators require a debug build.');
      }
      await auth.useAuthEmulator(emulator, 9099);
      functions.useFunctionsEmulator(emulator, 5001);
    }
    // Firebase restores the anonymous credential across app restarts.
    await auth.authStateChanges().first;
    return FirebaseQuizApi._(auth, functions, categories);
  }

  Future<dynamic> _call(
    String name, [
    Map<String, dynamic> data = const {},
  ]) async {
    try {
      final result = await functions.httpsCallable(name).call<dynamic>(data);
      return jsonDecode(jsonEncode(result.data));
    } on FirebaseFunctionsException catch (error) {
      throw QuizApiException(
        error.code == 'not-found' ? 404 : 400,
        error.message ?? 'Could not connect. Please try again.',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> connectPlayer(
    String name,
    String province,
  ) async {
    try {
      if (auth.currentUser == null) await auth.signInAnonymously();
      return Map<String, dynamic>.from(
        await _call('registerPlayer', {
          'displayName': name,
          'province': province,
        }),
      );
    } on FirebaseAuthException catch (error) {
      throw QuizApiException(
        401,
        error.code == 'operation-not-allowed'
            ? 'Guest sign-in is not enabled yet. Please try again later.'
            : 'Could not sign in. Check your connection and try again.',
      );
    }
  }

  @override
  String? get userId => auth.currentUser?.uid;
  @override
  Future<dynamic> categories() async => catalog;
  @override
  Future<dynamic> profile() => _call('playerProfile');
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
}
