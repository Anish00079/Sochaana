import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:nepal_quiz/main.dart';
import 'package:nepal_quiz/cloud_accounts.dart';

void main() {
  testWidgets('an auth network error never closes an offline quiz', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'welcomeGuestV1': true});
    final state = (await tester.runAsync(() async {
      final state = QuizState();
      await state.initialize();
      return state;
    }))!;
    // The SDK starts a decoding isolate; create and dispose it outside fake time.
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://example.test',
        'public-test-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
    ))!;
    final accounts = CloudAccounts(
      client: client,
      store: state.progressStore,
      switchProfile: state.switchProgressProfile,
      reloadProfile: state.reloadProgressProfile,
      canRestore: () => state.routeObserver.atHome,
    );
    state.cloud = accounts;
    accounts.start();
    await tester.pumpWidget(NepalQuizApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play now'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizPage), findsOneWidget);
    final navigation = state.navigationIdentity;
    // Exercise the SDK error stream without a network request.
    // ignore: invalid_use_of_internal_member
    client.auth.notifyException(const AuthException('Offline'));
    await tester.pumpAndSettle();
    expect(accounts.accountError, isNotNull);
    expect(state.navigationIdentity, navigation);
    expect(find.byType(QuizPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    accounts.dispose();
    await tester.runAsync(client.dispose);
  });
}
