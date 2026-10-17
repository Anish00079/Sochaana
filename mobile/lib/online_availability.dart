import 'language.dart';
import 'brand.dart';
import 'firebase_quiz.dart';
import 'supabase_quiz.dart';

import 'package:flutter/material.dart';

// Enable only after a public backend is deployed and verified.
const onlineFeaturesEnabled =
    bool.fromEnvironment('ONLINE_ENABLED') ||
    firebaseLeaderboardEnabled ||
    supabaseLeaderboardEnabled;

class OnlineComingSoon extends StatelessWidget {
  const OnlineComingSoon({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppBrand(large: true),
            const SizedBox(height: 24),
            AppText(
              'Coming soon',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const AppText(
              'Online accounts, friend games and rankings are coming in a future update.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 16),
            const AppText(
              'Keep exploring with offline quizzes, timed challenges and lessons. Your practice progress is saved on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );
}
