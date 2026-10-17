import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nepal_quiz/leaderboard.dart';
import 'package:nepal_quiz/language.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> board(String period, {int count = 12}) => {
  'period': period,
  'serverNow': DateTime.now().millisecondsSinceEpoch,
  'resetsAt': DateTime.now()
      .add(const Duration(days: 7))
      .millisecondsSinceEpoch,
  'totalPlayers': 4092,
  'entries': List.generate(
    count,
    (i) => {
      'id': 'player-$i',
      'displayName': i == 0 ? '$period winner' : 'Learner ${i + 1}',
      'rank': i + 1,
      'xp': 17000 - i * 10,
      'province': 'Bagmati',
    },
  ),
  'me': {
    'id': 'me',
    'displayName': 'Anish Nepal',
    'rank': 4092,
    'xp': 1140,
    'province': 'Bagmati',
  },
};

Future<void> mount(
  WidgetTester tester,
  NepalQuizApi? api, {
  bool enabled = true,
  double width = 390,
  double scale = 1,
  AppLanguage? language,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  Widget app = MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: LeaderboardPage(
      api: () => api,
      onlineEnabled: enabled,
      onConnect: () async {},
    ),
  );
  if (language != null) app = LanguageScope(language: language, child: app);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

class ExpandedLeaderboardApi extends NepalQuizApi {
  ExpandedLeaderboardApi(super.baseUrl, {super.client});
  @override
  List<String> get leaderboardPeriods => const [
    'daily',
    'weekly',
    'monthly',
    'all',
  ];
}

void main() {
  testWidgets(
    'daily and global boards show saved statistics and no global countdown',
    (tester) async {
      final periods = <String>[];
      final api = ExpandedLeaderboardApi(
        'http://localhost:3000',
        client: MockClient((request) async {
          final period = request.url.queryParameters['period']!;
          periods.add(period);
          final result = board(period);
          if (period == 'all') result['resetsAt'] = null;
          result['me'] = {
            ...result['me'] as Map<String, dynamic>,
            'highestScore': 90,
            'quizzesPlayed': 12,
          };
          return http.Response(jsonEncode(result), 200);
        }),
      );
      addTearDown(api.close);
      await mount(tester, api, width: 320, scale: 1.5);
      expect(find.text('Highest score: 90'), findsOneWidget);
      expect(find.text('Quizzes played: 12'), findsOneWidget);
      expect(find.text('Your rank'), findsOneWidget);
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('daily winner'), 100);
      expect(find.text('daily winner'), findsOneWidget);
      await tester.tap(find.text('Global'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 1000));
      await tester.pumpAndSettle();
      expect(
        find.text('All-time rankings. Scores never reset.'),
        findsOneWidget,
      );
      expect(periods, ['monthly', 'daily', 'all']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'monthly podium, tab requests and current rank remain visible while scrolling',
    (tester) async {
      final periods = <String>[];
      final api = NepalQuizApi(
        'http://localhost:3000',
        client: MockClient((request) async {
          final period = request.url.queryParameters['period']!;
          periods.add(period);
          return http.Response(jsonEncode(board(period)), 200);
        }),
      );
      addTearDown(api.close);
      await mount(tester, api);
      expect(find.text('monthly winner'), findsOneWidget);
      expect(find.text('4092').hitTestable(), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Anish Nepal').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(periods, ['monthly', 'weekly']);
      await tester.drag(find.byType(ListView), const Offset(0, 1000));
      await tester.pumpAndSettle();
      expect(find.text('weekly winner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a late monthly response cannot replace the selected weekly board',
    (tester) async {
      final monthly = Completer<http.Response>();
      final api = NepalQuizApi(
        'http://localhost:3000',
        client: MockClient((request) async {
          if (request.url.queryParameters['period'] == 'monthly') {
            return monthly.future;
          }
          return http.Response(jsonEncode(board('weekly')), 200);
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: LeaderboardPage(
            api: () => api,
            onlineEnabled: true,
            onConnect: () async {},
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      monthly.complete(http.Response(jsonEncode(board('monthly')), 200));
      await tester.pumpAndSettle();
      expect(find.text('weekly winner'), findsOneWidget);
      expect(find.text('monthly winner'), findsNothing);
    },
  );

  testWidgets(
    'offline state has no fictional players and rules are accessible',
    (tester) async {
      await mount(tester, null, enabled: false);
      expect(find.text('Online rankings are coming soon'), findsOneWidget);
      expect(find.text('Connect online'), findsNothing);
      expect(find.text('Anish Nepal'), findsNothing);
      await tester.tap(find.text('How to earn XP'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Repeat answers and offline practice do not add leaderboard XP.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'network failure retries and empty season keeps player unranked',
    (tester) async {
      var calls = 0;
      final api = NepalQuizApi(
        'http://localhost:3000',
        client: MockClient((_) async {
          if (calls++ == 0) {
            return http.Response('{"error":"Unavailable"}', 503);
          }
          final empty = board('monthly', count: 0);
          empty['me'] = {
            ...empty['me'] as Map<String, dynamic>,
            'rank': null,
            'xp': 0,
          };
          return http.Response(jsonEncode(empty), 200);
        }),
      );
      addTearDown(api.close);
      await mount(tester, api);
      expect(find.text('Rankings could not be loaded'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('A new start'), 150);
      expect(find.text('A new start'), findsOneWidget);
      expect(
        find.text('Earn your first XP this period to get ranked.'),
        findsOneWidget,
      );
      expect(find.text('—'), findsOneWidget);
    },
  );

  for (final count in [1, 2, 3]) {
    testWidgets('$count podium players fit at 320px with large Nepali text', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final language = AppLanguage();
      await language.select('ne');
      final api = NepalQuizApi(
        'http://localhost:3000',
        client: MockClient(
          (_) async =>
              http.Response(jsonEncode(board('monthly', count: count)), 200),
        ),
      );
      addTearDown(api.close);
      await mount(tester, api, width: 320, scale: 2, language: language);
      await tester.drag(find.byType(ListView), const Offset(0, -650));
      await tester.pumpAndSettle();
      expect(find.text('Anish Nepal').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
