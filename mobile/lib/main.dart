import 'cloud_accounts.dart';
import 'account_center.dart';
import 'online_rooms_page.dart';
import 'profile_progress_store.dart';
import 'supabase_config.dart';
import 'welcome_page.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'language.dart';
import 'calendar_dates.dart';
import 'content_assets.dart';
import 'brand.dart';
import 'app_audio.dart';
import 'design.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'progress.dart';
import 'photos.dart';
import 'facts.dart';
import 'adventure.dart';
import 'mythology.dart';
import 'timed_challenge.dart';
import 'timed_round.dart';
import 'quiz_rules.dart';
import 'source_links.dart';
import 'online_availability.dart';
import 'discovery.dart';
import 'discovery_page.dart';
import 'atlas_library.dart';
import 'history_atlas.dart';
import 'history_categories.dart';
import 'history_explorer.dart';
import 'custom_quizzes.dart';
import 'question_metadata.dart';
import 'learning_library.dart';
import 'learning_pages.dart';
import 'journey_pages.dart';
import 'quiz_home.dart';
import 'leaderboard.dart';
import 'guest_account.dart';
import 'firebase_quiz.dart';
import 'online_player_page.dart';
import 'online_player_api.dart';
import 'supabase_quiz.dart';
import 'mobile_ads.dart';
import 'web_ads.dart';
import 'world_history_hub.dart';
import 'world_curiosity.dart';

const green = AppPalette.primary,
    ink = AppPalette.ink,
    cream = AppPalette.paper;
const provinces = [
  'Koshi',
  'Madhesh',
  'Bagmati',
  'Gandaki',
  'Lumbini',
  'Karnali',
  'Sudurpashchim',
];
const subjects = <(String, String, IconData)>[
  ('geography', 'Geography', Icons.landscape_rounded),
  ('history', 'History', Icons.account_balance_rounded),
  ('world-history', 'World History', Icons.public_rounded),
  ('world-knowledge', 'World Knowledge', Icons.lightbulb_outline_rounded),
  ('traditions', 'Traditions & festivals', Icons.celebration_rounded),
  ('mythology', 'Mythology & folklore', Icons.auto_awesome_rounded),
  ('religion', 'Gods & sacred places', Icons.temple_hindu_rounded),
  ('languages', 'Languages & literature', Icons.menu_book_rounded),
  ('arts', 'Art & architecture', Icons.palette_rounded),
  ('food', 'Food & everyday life', Icons.restaurant_rounded),
  ('nature', 'Nature & wildlife', Icons.forest_rounded),
  ('people', 'People & achievements', Icons.people_rounded),
  ('civics', 'Civics & society', Icons.public_rounded),
  ('science', 'Science & subjects', Icons.science_rounded),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SupabaseClient? client;
  try {
    client = await initializeSupabase();
  } catch (_) {
    /* Guest play remains available. */
  }
  final prefs = await SharedPreferences.getInstance();
  final state = QuizState(
    progressStore: ProfileProgressStore(
      prefs,
      userId: client?.auth.currentUser?.id,
    ),
  );
  await state.initialize();
  state.ads = AdsController.android();
  if (client != null) {
    state.cloud = CloudAccounts(
      client: client,
      store: state.progressStore,
      switchProfile: state.switchProgressProfile,
      reloadProfile: state.reloadProgressProfile,
      canRestore: () => state.routeObserver.atHome,
    );
    state.resetRouteObserver();
    state.cloud!.start();
  }
  runApp(NepalQuizApp(state: state, audio: AppAudio(prefs)));
}

class QuizState extends ChangeNotifier {
  QuizState({
    this._progressStore,
    Future<OnlinePlayerApi> Function(List<Map<String, dynamic>>)? openOnlineApi,
  }) : _openOnlineApi =
           openOnlineApi ??
           (supabaseLeaderboardEnabled ? SupabaseQuizApi.open : null);
  final Future<OnlinePlayerApi> Function(List<Map<String, dynamic>>)?
  _openOnlineApi;
  Future<void>? _onlineRestore;
  int _onlineGeneration = 0;

  bool get hasSignedInOnlineAccount =>
      _openOnlineApi != null &&
      cloud?.user != null &&
      !cloud!.user!.isAnonymous &&
      progressStore.userId == cloud!.user!.id;

  /// Reuse the Google session and existing player profile without a second login.
  Future<void> restoreSignedInOnline() {
    if (!hasSignedInOnlineAccount) return Future.value();
    final existing = api;
    if (existing is OnlinePlayerApi &&
        !existing.isGuest &&
        existing.userId == cloud!.user!.id &&
        player?['id'] == cloud!.user!.id) {
      return Future.value();
    }
    return _onlineRestore ??= _restoreOnlineAccount(
      cloud!.user!.id,
      _onlineGeneration,
    );
  }

  Future<void> _restoreOnlineAccount(String userId, int generation) async {
    OnlinePlayerApi? client;
    bool current() =>
        generation == _onlineGeneration &&
        cloud?.user?.id == userId &&
        progressStore.userId == userId;
    try {
      client = await _openOnlineApi!(categories);
      if (!current() || client.userId != userId || client.isGuest) return;
      final profile = Map<String, dynamic>.from(await client.profile());
      if (!current()) return;
      if (profile['id'] != userId) {
        throw StateError('Player profile does not match this account');
      }
      await connect(client, profile);
    } on QuizApiException catch (error) {
      // A new account still chooses its public nickname and province once.
      if (error.status != 404) rethrow;
    } finally {
      if (client != null && !identical(api, client)) client.close();
      if (generation == _onlineGeneration) _onlineRestore = null;
    }
  }

  AdsController? ads;
  final homeRequests = ValueNotifier<int>(0);
  ProfileProgressStore? _progressStore;
  ProfileProgressStore get progressStore => _progressStore!;
  CloudAccounts? cloud;
  final profileEpoch = ValueNotifier<int>(0);
  String _navigatorIdentity = '';
  bool get profileUnavailable =>
      cloud != null &&
      cloud!.accountError != null &&
      cloud!.user?.id != progressStore.userId;
  String get navigationIdentity =>
      '${profileEpoch.value}:${cloud?.recovery}:$profileUnavailable';
  List<NavigatorObserver> get navigationObservers {
    if (_navigatorIdentity != navigationIdentity) {
      _navigatorIdentity = navigationIdentity;
      resetRouteObserver();
    }
    return [routeObserver];
  }

  bool profileLoading = false;
  String? profileError;
  ProgressRouteObserver routeObserver = ProgressRouteObserver();
  Map<String, dynamic> _learningData = {}, _journeyData = {};
  void resetRouteObserver() {
    routeObserver = ProgressRouteObserver()
      ..onHome = () {
        final sync = cloud?.sync;
        if (sync != null && (sync.remoteWaiting || sync.store.dirty)) {
          unawaited(sync.sync());
        }
      };
  }

  Future<void> switchProgressProfile(ProfileProgressStore next) async {
    if (next.userId != progressStore.userId) signOut();
    _progressStore = next;
    await reloadProgressProfile();
  }

  Future<void> reloadProgressProfile() async {
    profileLoading = true;
    profileError = null;
    resetRouteObserver();
    profileEpoch.value++;
    try {
      await _loadProgressModels();
    } catch (_) {
      profileError =
          'Could not open this profile. Restart the app to try again.';
      rethrow;
    } finally {
      profileLoading = false;
      resetRouteObserver();
      profileEpoch.value++;
      notifyListeners();
    }
  }

  Future<void> _loadProgressModels() async {
    learning = LearningLibrary(
      _learningData,
      journeys: _journeyData,
      storage: progressStore,
    );
    atlasBookmarks = AtlasBookmarks(storage: progressStore);
    discoveries = DiscoveryLibrary(samples, categories, storage: progressStore);
    await learning.restore();
    await atlasBookmarks.restore();
    await discoveries.restore();
    progress = PracticeProgress();
    final saved = progressStore.getString('practiceProgress');
    if (saved != null) {
      try {
        progress = PracticeProgress.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
      } on FormatException {
        progress = PracticeProgress();
      } on TypeError {
        progress = PracticeProgress();
      }
    }
  }

  List<Map<String, dynamic>> samples = [], categories = [];
  List<Map<String, dynamic>> chapters = [];
  List<Map<String, dynamic>> photos = [];
  List<Map<String, dynamic>> mythologyGuides = [];
  final Map<String, String> _parentByCategory = {};
  Map<String, dynamic> historyAtlas = {};
  List<Map<String, dynamic>> historyCategories = [];
  Map<String, dynamic> historyExplorer = {};
  List<Map<String, dynamic>> worldReflectionTopics = [];
  AtlasBookmarks atlasBookmarks = AtlasBookmarks();
  final language = AppLanguage();
  PracticeProgress progress = PracticeProgress();
  late DiscoveryLibrary discoveries;
  late LearningLibrary learning;
  NepalQuizApi? api;
  Map<String, dynamic>? player;
  String serverUrl = '';
  bool get online => onlineFeaturesEnabled && api != null && player != null;
  Future<void> initialize() async {
    final content = await loadContentAssets();
    final translated = jsonDecode(
      content['nepali-translations.json']!,
    ) as Map<String, dynamic>;
    AppLanguage.contentTranslations = Map<String, String>.from(
      translated['entries'] as Map,
    );
    samples = (jsonDecode(content['questions.json']!) as List)
        .cast<Map<String, dynamic>>();
    // Nepal keeps dual-calendar formatting; the separate world bank uses AD.
    CalendarDates.registerQuestions(samples, AppLanguage.contentTranslations);
    samples.addAll(
      (jsonDecode(content['world-history.json']!) as List)
          .cast<Map<String, dynamic>>(),
    );
    samples.addAll(
      (jsonDecode(content['history-reading-questions.json']!) as List)
          .cast<Map<String, dynamic>>(),
    );
    final questionMetadata =
        jsonDecode(content['question-metadata.json']!) as Map<String, dynamic>;
    samples.addAll(
      (jsonDecode(content['world-knowledge.json']!) as List)
          .cast<Map<String, dynamic>>(),
    );
    worldReflectionTopics =
        ((jsonDecode(content['world-reflections.json']!)
                    as Map<String, dynamic>)['topics']
                as List)
            .cast<Map<String, dynamic>>();
    samples = samples
        .map(
          (q) => withQuestionMetadata(
            q,
            Map<String, dynamic>.from(questionMetadata[q['id']] ?? {}),
          ),
        )
        .toList();
    historyCategories = (jsonDecode(
      content['history-categories.json']!,
    ) as List).cast<Map<String, dynamic>>();
    historyExplorer =
        jsonDecode(content['history-explorer.json']!) as Map<String, dynamic>;
    chapters = (jsonDecode(content['chapters.json']!) as List)
        .cast<Map<String, dynamic>>();
    photos = (jsonDecode(content['photos.json']!) as List)
        .cast<Map<String, dynamic>>();
    photos.addAll(
      (jsonDecode(content['world-history-photos.json']!) as List)
          .cast<Map<String, dynamic>>(),
    );
    mythologyGuides = (jsonDecode(content['mythology-guides.json']!) as List)
        .cast<Map<String, dynamic>>();
    photos.addAll(
      (jsonDecode(content['world-knowledge-photos.json']!) as List)
          .cast<Map<String, dynamic>>(),
    );
    historyAtlas =
        jsonDecode(content['history-atlas.json']!) as Map<String, dynamic>;
    _progressStore ??= await ProfileProgressStore.guest();
    _learningData =
        jsonDecode(content['learning-library.json']!) as Map<String, dynamic>;
    _journeyData =
        jsonDecode(content['journeys.json']!) as Map<String, dynamic>;
    await language.restore();
    serverUrl =
        (await SharedPreferences.getInstance()).getString('serverUrl') ??
        const String.fromEnvironment('API_BASE_URL');
    offlineCategories();
    await _loadProgressModels();
  }

  void offlineCategories() {
    _parentByCategory
      ..clear()
      ..addEntries(
        chapters
            .where((c) => c['parent_id'] != null)
            .map((c) => MapEntry(c['id'] as String, c['parent_id'] as String)),
      );
    categories = subjects
        .map(
          (s) => <String, dynamic>{
            'id': s.$1,
            'name': s.$2,
            'questionCount': samples
                .where((q) => matchesCategory(q, s.$1))
                .length,
          },
        )
        .toList();
    categories.addAll(
      chapters.map(
        (c) => <String, dynamic>{
          ...c,
          'questionCount': samples
              .where((q) => q['category'] == c['id'])
              .length,
        },
      ),
    );
  }

  bool matchesCategory(Map<String, dynamic> question, String? category) =>
      category == null ||
      question['category'] == category ||
      _parentByCategory[question['category']] == category;

  int count(String category) =>
      categories.firstWhere(
            (c) => c['id'] == category,
            orElse: () => {'questionCount': 0},
          )['questionCount']
          as int;
  int get questionCount => categories
      .where((c) => c['parent_id'] == null)
      .fold(0, (sum, c) => sum + (c['questionCount'] as int));

  Future<void> recordPractice(String id, bool correct) async {
    final owner = progressStore;
    final next = progress.answer(id, correct, DateTime.now());
    final saved = await owner.setString(
      'practiceProgress',
      jsonEncode(next.toJson()),
    );
    if (!saved) throw StateError('Could not save practice progress');
    if (owner != progressStore) return;
    progress = next;
    notifyListeners();
  }

  Future<void> recordTimedRound(TimedResult result) async {
    final owner = progressStore;
    var next = progress;
    for (final answer in result.answers.where((a) => !a.skipped)) {
      next = next.answer(
        answer.question['id'] as String,
        answer.correct,
        answer.at,
      );
    }
    next = next.withTimedBest(result.bestKey, result.correct);
    final saved = await owner.setString(
      'practiceProgress',
      jsonEncode(next.toJson()),
    );
    if (!saved) throw StateError('Could not save timed progress');
    if (owner != progressStore) return;
    progress = next;
    notifyListeners();
  }

  Map<String, dynamic> practiceQuiz(
    Iterable<Map<String, dynamic>> source, {
    bool shuffle = true,
  }) {
    final list = source
        .map(
          (q) => <String, dynamic>{
            ...q,
            'imageUrl': q['image'],
            'imageAlt': q['alt'],
            'imageCredit': q['credit'],
          },
        )
        .toList();
    if (shuffle) list.shuffle();
    // Prefer discoveries over already mastered questions, without locking any topic.
    final fresh = list.where((q) => !progress.mastered.contains(q['id']));
    final known = list.where((q) => progress.mastered.contains(q['id']));
    return {
      'id': 'offline',
      'personal': list.any((q) => q['category'] == 'custom'),
      'questions': [...fresh, ...known].take(maxRoundQuestions).toList(),
    };
  }

  Map<String, dynamic> reviewMistakes() =>
      practiceQuiz(samples.where((q) => progress.mistakes.contains(q['id'])));

  Future<void> connect(
    NepalQuizApi client,
    Map<String, dynamic> profile,
  ) async {
    final generation = _onlineGeneration;
    final ownerId = cloud?.user?.id;
    final loaded = (await client.categories() as List)
        .cast<Map<String, dynamic>>();
    await (await SharedPreferences.getInstance()).setString(
      'serverUrl',
      client.baseUrl,
    );
    if (generation != _onlineGeneration || ownerId != cloud?.user?.id) {
      throw StateError('Your account changed. Please try again.');
    }
    api?.close();
    api = client;
    player = profile;
    serverUrl = client.baseUrl;
    categories = loaded;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!online) return;
    player = Map<String, dynamic>.from(await api!.profile());
    notifyListeners();
  }

  void signOut() {
    _onlineGeneration++;
    _onlineRestore = null;
    api?.close();
    api = null;
    player = null;
    offlineCategories();
    notifyListeners();
  }

  Future<Map<String, dynamic>> startQuiz(String? category) async {
    if (online) {
      return Map<String, dynamic>.from(
        await api!.startQuiz(category: category, count: maxRoundQuestions),
      );
    }
    return practiceQuiz(samples.where((q) => matchesCategory(q, category)));
  }
}

class NepalQuizApp extends StatelessWidget {
  const NepalQuizApp({super.key, required this.state, this.audio});
  final QuizState state;
  final AppAudio? audio;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      state.language,
      state.profileEpoch,
      if (state.cloud != null) state.cloud!,
    ]),
    builder: (context, _) => MaterialApp(
      key: ValueKey(state.navigationIdentity),
      navigatorObservers: state.navigationObservers,
      locale: state.language.locale,
      supportedLocales: const [Locale("en"), Locale("ne")],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => LanguageScope(
        language: state.language,
        child: HomeNavigationScope(
          onHome: () => state.homeRequests.value++,
          child: audio == null
              ? child!
              : AudioScope(audio: audio!, child: child!),
        ),
      ),
      title: 'SochaaNaa!',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: state.profileLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : state.profileError != null
          ? Scaffold(body: Center(child: AppText(state.profileError!)))
          : state.profileUnavailable
          ? Scaffold(body: Center(child: AppText(state.cloud!.accountError!)))
          : WelcomeGate(
              prefs: state.progressStore.prefs,
              cloud: state.cloud,
              child: HomePage(state: state),
            ),
    ),
  );
}

String friendlyError(Object error) {
  if (error is QuizApiException) return error.message;
  if (error is TimeoutException) {
    return 'The server took too long. Check your connection and try again.';
  }
  return 'Could not reach the quiz server. Check the server address and your connection.';
}

void showError(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: AppText(friendlyError(error))));
Widget heading(String text) => AppText(
  text,
  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: ink),
);
Widget pageBody(
  List<Widget> children, {
  ScrollController? controller,
  double maxWidth = 680,
  Key? scrollKey,
}) => SafeArea(
  child: Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: ListView(
        key: scrollKey,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        controller: controller,
        padding: const EdgeInsets.all(24),
        children: children,
      ),
    ),
  ),
);

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});
  final QuizState state;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    state.homeRequests.addListener(returnHome);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(state.ads?.start());
        // Offline home remains usable; an online page offers a retry if needed.
        unawaited(state.restoreSignedInOnline().catchError((Object _) {}));
      }
    });
  }

  int tab = 0;
  final pages = PageController();
  bool loading = false;
  bool dynastiesOnly = false;
  String? subject;
  String search = '';
  final searchController = TextEditingController();
  @override
  void dispose() {
    state.homeRequests.removeListener(returnHome);
    pages.dispose();
    searchController.dispose();
    super.dispose();
  }

  QuizState get state => widget.state;

  Widget? pageAdvertisement(int page, String placement) {
    final active = tab == page && (ModalRoute.of(context)?.isCurrent ?? true);
    final key = ValueKey('ad-$placement');
    if (kIsWeb) {
      return WebAdPanel(key: key, active: active, placement: placement);
    }
    final ads = state.ads;
    return ads == null
        ? null
        : NativeAdPanel(key: key, controller: ads, active: active);
  }

  void returnHome() => selectTab(0);

  void selectTab(int value) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!pages.hasClients) return;
    // Web tab clicks should not build and animate through unrelated pages.
    if (kIsWeb || MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(value);
    } else {
      unawaited(
        pages.animateToPage(
          value,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  Future<void> signIn() async {
    if (firebaseLeaderboardEnabled || supabaseLeaderboardEnabled) {
      await joinAsGuest();
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => AccountPage(state: state)));
    if (mounted) setState(() {});
  }

  Future<void> openWelcome({bool signOut = false}) async {
    final prefs = state.progressStore.prefs;
    final wasGuest = prefs.getBool(guestWelcomeKey) == true;
    if (!await prefs.remove(guestWelcomeKey)) {
      throw StateError('Could not update sign-in preference');
    }
    try {
      if (signOut) {
        await state.cloud!.client.auth.signOut();
        state.signOut();
      }
      state.profileEpoch.value++;
    } catch (_) {
      if (wasGuest) await prefs.setBool(guestWelcomeKey, true);
      rethrow;
    }
  }

  void openLeaderboard() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LeaderboardPage(
        api: () => state.online ? state.api : null,
        onlineEnabled: onlineFeaturesEnabled,
        signedIn: state.hasSignedInOnlineAccount,
        ensureConnected: state.restoreSignedInOnline,
        onConnect: joinAsGuest,
      ),
    ),
  );

  Future<void> joinAsGuest() async {
    if (state.hasSignedInOnlineAccount) {
      try {
        await state.restoreSignedInOnline();
      } catch (error) {
        if (mounted) showError(context, error);
        return;
      }
      if (!mounted || state.online) return;
    }
    if (firebaseLeaderboardEnabled || supabaseLeaderboardEnabled) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OnlinePlayerPage(
            openApi: () => supabaseLeaderboardEnabled
                ? SupabaseQuizApi.open(state.categories)
                : FirebaseQuizApi.open(state.categories),
            player: state.player,
            onConnected: state.connect,
            onDisconnect: state.signOut,
          ),
        ),
      );
      if (mounted) setState(() {});
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GuestAccountPage(
          serverUrl: state.serverUrl,
          onConnected: state.connect,
          onEmailSignIn: () async {
            await signIn();
            return state.online;
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> play([String? category, bool review = false]) async {
    if (loading) return;
    setState(() => loading = true);
    try {
      final quiz = review
          ? state.reviewMistakes()
          : await state.startQuiz(category);
      if (!mounted) return;
      if ((quiz['questions'] as List).isEmpty) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuizPage(state: state, quiz: quiz),
        ),
      );
      if (state.online) await state.refreshProfile();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> practiceLesson(List<String> chapters) async {
    final questions = state.samples
        .where((q) => chapters.any((id) => state.matchesCategory(q, id)))
        .toList();
    if (questions.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            QuizPage(state: state, quiz: state.practiceQuiz(questions)),
      ),
    );
  }

  Future<void> learn(Map<String, dynamic> chapter) async {
    final related = state.learning.lessons
        .where((l) => (l['chapters'] as List).contains(chapter['id']))
        .firstOrNull;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => related == null
            ? Scaffold(
                appBar: AppHeader(title: const AppText('Reading room')),
                body: LearningHub(
                  library: state.learning,
                  photos: state.photos,
                  onPractice: practiceLesson,
                  initialPath: 'history',
                ),
              )
            : LearningReader(
                library: state.learning,
                lesson: related,
                photos: state.photos,
                onPractice: practiceLesson,
              ),
      ),
    );
  }

  void timedChallenge() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TimedSetupPage(
        questions: state.samples,
        photos: state.photos,
        subjects: subjects
            .where(
              (s) => state.samples.any((q) => state.matchesCategory(q, s.$1)),
            )
            .map((s) => (s.$1, s.$2))
            .toList(),
        matchesCategory: state.matchesCategory,
        bestFor: (seconds, subject) =>
            state.progress.timedBests[timedBestKey(seconds, subject)] ?? 0,
        onComplete: state.recordTimedRound,
      ),
    ),
  );

  void exploreFacts() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DiscoveryPage(
        library: state.discoveries,
        subjects: subjects.map((s) => (s.$1, s.$2)).toList(),
        onPractice: (questions) async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  QuizPage(state: state, quiz: state.practiceQuiz(questions)),
            ),
          );
        },
      ),
    ),
  );

  Future<void> friends() async {
    if (supabaseLeaderboardEnabled) {
      if (!state.online) await joinAsGuest();
      if (!mounted || !state.online || state.api is! SupabaseQuizApi) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OnlineRoomsPage(
            api: state.api as SupabaseQuizApi,
            categories: state.categories,
          ),
        ),
      );
      return;
    }
    if (firebaseLeaderboardEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Friend rooms are not available with this leaderboard yet.',
          ),
        ),
      );
      return;
    }
    if (!state.online) await signIn();
    if (!mounted || !state.online) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => FriendsPage(state: state)));
    try {
      await state.refreshProfile();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void practiceMythology(String topic) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => QuizPage(
        state: state,
        quiz: state.practiceQuiz(
          state.samples.where(
            (q) =>
                q['id'].toString().startsWith('np-myth-') &&
                q['topic'] == topic,
          ),
        ),
      ),
    ),
  );

  void openLesson(Map<String, dynamic> lesson) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LearningReader(
        library: state.learning,
        resumeAtSavedPosition: true,
        lesson: lesson,
        photos: state.photos,
        onPractice: practiceLesson,
      ),
    ),
  );
  void openPath(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LearningPathPage(
        library: state.learning,
        pathId: id,
        photos: state.photos,
        onPractice: practiceLesson,
      ),
    ),
  );
  void openHistoryCategories() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => HistoryCategoriesPage(
        topics: state.historyCategories,
        questions: state.samples,
        chapters: state.chapters,
        photos: state.photos,
        onNepalAtlas: openHistory,
        onTimeline: () => openHistoryExplorer('Timeline'),
        onMaps: () => openHistoryExplorer('Historical maps'),
        onCreateQuiz: openCustomQuiz,
        onPractice: (questions) async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  QuizPage(state: state, quiz: state.practiceQuiz(questions)),
            ),
          );
        },
      ),
    ),
  );

  void openHistoryExplorer(String view, {String region = 'nepal'}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HistoryExplorerPage(
            initialView: view,
            initialRegion: region,
            library: state.learning,
            data: state.historyExplorer,
            questions: state.samples,
            onRead: (id) {
              final lesson = state.learning.byId(id);
              if (lesson != null) openLesson(lesson);
            },
            onPractice: (questions) async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizPage(
                    state: state,
                    quiz: state.practiceQuiz(questions),
                  ),
                ),
              );
            },
          ),
        ),
      );

  void openCustomQuiz({bool scan = false}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CustomQuizCreator(
        startWithScan: scan,
        store: CustomQuizStore(
          state.progressStore.prefs,
          profile: state.progressStore.userId,
        ),
        topics: state.historyCategories,
        questions: state.samples,
        chapters: state.chapters,
        onPlay: (quiz, questions) async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuizPage(
                state: state,
                quiz: {
                  'id': 'offline',
                  'personal': questions.any((q) => q['category'] == 'custom'),
                  'questions': [
                    for (final q in questions)
                      {
                        ...q,
                        'imageUrl': q['image'],
                        'imageAlt': q['alt'],
                        'imageCredit': q['credit'],
                      },
                  ],
                },
              ),
            ),
          );
        },
      ),
    ),
  );

  void openHistory() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => HistoryAtlasPage(
        manifest: state.historyAtlas,
        chapters: state.chapters,
        questions: state.samples,
        photos: state.photos,
        bookmarks: state.atlasBookmarks,
        progress: state,
        mastered: () => state.progress.mastered,
        mistakes: () => state.progress.mistakes,
        onStudy: learn,
        onPractice: (questions) async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  QuizPage(state: state, quiz: state.practiceQuiz(questions)),
            ),
          );
        },
      ),
    ),
  );
  void openMythology() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: const AppHeader(title: AppText('Nepal Mythology')),
        body: MythologyPage(
          guides: state.mythologyGuides,
          photos: state.photos,
          loading: loading,
          onQuiz: () => play('mythology'),
          onPractice: practiceMythology,
        ),
      ),
    ),
  );
  void openMistakes() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MistakeReviewPage(
        questions: state.samples,
        progress: () => state.progress,
        changes: state,
        library: state.learning,
        onLesson: openLesson,
        onPractice: () => play(null, true),
      ),
    ),
  );

  Widget stat(IconData icon, String value, String label) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: AppPalette.muted, size: 23),
        const SizedBox(height: 5),
        AppText(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: ink,
          ),
        ),
        AppText(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      state,
      state.learning,
      if (state.ads != null) state.ads!,
    ]),
    builder: (context, _) {
      final masteryCounts = <String, int>{};
      for (final q in state.samples) {
        if (state.progress.mastered.contains(q['id'])) {
          masteryCounts.update(
            q['category'] as String,
            (n) => n + 1,
            ifAbsent: () => 1,
          );
        }
      }
      final visible = state.chapters
          .where(
            (c) =>
                state.count(c['id']) > 0 &&
                (subject == null || c['parent_id'] == subject) &&
                (!dynastiesOnly || c['group'] == 'dynasties') &&
                '${c['name']} ${c['description']} ${translateNepali(c['name'])} ${translateNepali(c['description'])}'
                    .toLowerCase()
                    .contains(search.toLowerCase()),
          )
          .toList();
      return Scaffold(
        appBar: AppHeader(
          title: const AppBrand(),
          titleIsHomeLink: true,
          actions: [
            IconButton(
              tooltip: tr(context, 'Scan to quiz'),
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: loading ? null : () => openCustomQuiz(scan: true),
            ),
            if (MediaQuery.sizeOf(context).width >= 600)
              IconButton(
                tooltip: tr(context, 'Leaderboard'),
                icon: const Icon(Icons.emoji_events_outlined),
                onPressed: openLeaderboard,
              ),
            PopupMenuButton<String>(
              tooltip: tr(context, 'More'),
              icon: const Icon(Icons.more_vert),
              onSelected: (value) async {
                if (value == 'welcome-login' || value == 'welcome-signout') {
                  try {
                    await openWelcome(signOut: value == 'welcome-signout');
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Could not update your sign-in. Please try again.',
                          ),
                        ),
                      );
                    }
                  }
                } else if (value == 'leaderboard') {
                  openLeaderboard();
                } else if (value == 'privacy-policy') {
                  unawaited(
                    launchUrl(
                      kIsWeb
                          ? Uri.base.resolve('/privacy/')
                          : Uri.parse('https://sochaanaa.netlify.app/privacy/'),
                      mode: LaunchMode.externalApplication,
                    ),
                  );
                } else if (value == 'ad-privacy') {
                  unawaited(
                    state.ads!.openPrivacyOptions().then((_) {
                      if (context.mounted && state.ads!.error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: AppText(
                              'Could not update ad privacy choices. Please try again.',
                            ),
                          ),
                        );
                      }
                    }),
                  );
                } else if (value == 'photos') {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PhotoCreditsPage(photos: state.photos),
                    ),
                  );
                } else {
                  signIn();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'leaderboard',
                  child: AppText('Leaderboard'),
                ),
                PopupMenuItem(
                  value: state.cloud?.user != null
                      ? 'welcome-signout'
                      : 'welcome-login',
                  child: Text(
                    state.cloud?.user != null
                        ? 'Sign out'
                        : 'Sign in with Google',
                  ),
                ),
                PopupMenuItem(value: 'photos', child: AppText('Photo credits')),
                PopupMenuItem(
                  value: 'privacy-policy',
                  child: AppText('Privacy & ads'),
                ),
                if (state.ads?.privacyRequired == true)
                  PopupMenuItem(
                    value: 'ad-privacy',
                    enabled: state.ads?.busy != true,
                    child: AppText('Ad privacy choices'),
                  ),
                if (onlineFeaturesEnabled)
                  PopupMenuItem(
                    value: 'account',
                    child: AppText(
                      onlineFeaturesEnabled
                          ? 'Account & server'
                          : 'Online - Coming soon',
                    ),
                  ),
              ],
            ),
            AccountCenterButton(
              cloud: state.cloud,
              onSignIn: () => openWelcome(),
              onSignOut: () => openWelcome(signOut: true),
            ),
          ],
        ),
        body: PageView.builder(
          key: const ValueKey('main-pages'),
          controller: pages,
          itemCount: 5,
          scrollBehavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          onPageChanged: (value) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => tab = value);
          },
          itemBuilder: (context, page) => _KeepHomeTab(
            key: ValueKey(page),
            child: page == 0
                ? QuizHome(
                    library: state.learning,
                    progress: state.progress,
                    busy: loading,
                    onPlay: () => play(),
                    onTimed: timedChallenge,
                    onRooms: supabaseLeaderboardEnabled ? friends : null,
                    onReview: openMistakes,
                    onTopic: (id) => id == 'history'
                        ? openHistoryCategories()
                        : id == 'world-history'
                        ? selectTab(1)
                        : play(id),
                    count: state.count,
                    onOpen: openLesson,
                    onLearn: () => selectTab(2),
                    sponsored: pageAdvertisement(0, 'home'),
                  )
                : page == 1
                ? WorldHistoryHub(
                    sponsored: pageAdvertisement(1, 'world'),
                    questions: state.samples,
                    topics: state.historyCategories,
                    photos: state.photos,
                    busy: loading,
                    onPlay: () => play('world-history'),
                    onCuriosity: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WorldCuriosityPage(
                          topics: state.worldReflectionTopics,
                          questions: state.samples
                              .where((q) => q['category'] == 'world-knowledge')
                              .toList(),
                          photos: state.photos,
                          onPractice: (questions) => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => QuizPage(
                                state: state,
                                quiz: state.practiceQuiz(questions),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    onPractice: (questions) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuizPage(
                          state: state,
                          quiz: state.practiceQuiz(questions),
                        ),
                      ),
                    ),
                    onTimeline: () =>
                        openHistoryExplorer('Timeline', region: 'world'),
                    onMaps: () =>
                        openHistoryExplorer('Historical maps', region: 'world'),
                  )
                : page == 2
                ? LearningHub(
                    sponsored: pageAdvertisement(2, 'learn'),
                    library: state.learning,
                    photos: state.photos,
                    onPractice: practiceLesson,
                    onHistory: openHistory,
                    onHistoryExplorer: () => openHistoryExplorer('Timeline'),
                    onMythology: openMythology,
                    onFacts: exploreFacts,
                  )
                : page == 4
                ? ProgressHub(
                    onLeaderboard: openLeaderboard,
                    library: state.learning,
                    progress: state.progress,
                    topics: subjects.map((s) => (s.$1, s.$2)).toList(),
                    questions: state.samples,
                    matchesCategory: state.matchesCategory,
                    onReview: openMistakes,
                    onLearn: () => selectTab(2),
                    onTopic: (id) => play(id),
                  )
                : pageBody(
                    [
                      heading('Practice'),
                      FilledButton.icon(
                        onPressed: openCustomQuiz,
                        icon: const Icon(Icons.edit_note),
                        label: const AppText('Custom quiz creator'),
                      ),
                      OutlinedButton.icon(
                        onPressed: openHistoryCategories,
                        icon: const Icon(Icons.account_balance_outlined),
                        label: const AppText('History categories'),
                      ),
                      const TranslationNote(),
                      const SizedBox(height: 8),
                      const AppText(
                        'Build understanding, one question at a time.',
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: loading ? null : () => play(),
                        icon: const Icon(Icons.quiz_outlined),
                        label: const AppText('Start a 10-question quiz'),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: timedChallenge,
                            icon: const Icon(Icons.timer_outlined),
                            label: const AppText('Timed challenge'),
                          ),
                          OutlinedButton.icon(
                            onPressed: openMistakes,
                            icon: const Icon(Icons.replay),
                            label: const AppText('Review my mistakes'),
                          ),
                        ],
                      ),
                      ?pageAdvertisement(3, 'practice'),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Expanded(child: heading('Browse chapters')),
                          if (search.isNotEmpty ||
                              subject != null ||
                              dynastiesOnly)
                            TextButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() {
                                  search = '';
                                  subject = null;
                                  dynastiesOnly = false;
                                });
                              },
                              child: const AppText('Reset filters'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: searchController,
                        onChanged: (value) => setState(() => search = value),
                        decoration: InputDecoration(
                          suffixIcon: search.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: tr(context, 'Clear chapter search'),
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    searchController.clear();
                                    setState(() => search = '');
                                  },
                                ),
                          labelText: tr(context, 'Search chapters'),
                          hintText: tr(context, 'Find a dynasty or chapter…'),
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 7,
                        runSpacing: 4,
                        children: [
                          ChoiceChip(
                            label: const AppText('All'),
                            selected: subject == null && !dynastiesOnly,
                            onSelected: (_) => setState(() {
                              subject = null;
                              dynastiesOnly = false;
                            }),
                          ),
                          ChoiceChip(
                            avatar: const Icon(Icons.castle_outlined, size: 17),
                            label: const AppText('Dynasties'),
                            selected: dynastiesOnly,
                            onSelected: (_) => setState(() {
                              subject = null;
                              dynastiesOnly = true;
                            }),
                          ),
                          for (final item in subjects.where(
                            (s) => state.count(s.$1) > 0,
                          ))
                            ChoiceChip(
                              label: AppText(item.$2),
                              selected: subject == item.$1 && !dynastiesOnly,
                              onSelected: (_) => setState(() {
                                subject = item.$1;
                                dynastiesOnly = false;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: AppText(
                            'No chapters found. Try another word or subject.',
                          ),
                        ),
                      ChapterAdventures(
                        chapters: visible,
                        photos: state.photos,
                        count: state.count,
                        mastered: (id) => masteryCounts[id] ?? 0,
                        onOpen: loading
                            ? null
                            : (chapter) => play(chapter['id']),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: AppText(
                          'All chapters are available offline.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                    maxWidth: 1100,
                    scrollKey: const PageStorageKey('practice'),
                  ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: selectTab,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: tr(context, 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.public_outlined),
              selectedIcon: const Icon(Icons.public),
              label: tr(context, 'World'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: tr(context, 'Learn'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.quiz_outlined),
              selectedIcon: const Icon(Icons.quiz),
              label: tr(context, 'Practice'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights),
              label: tr(context, 'Progress'),
            ),
          ],
        ),
      );
    },
  );
}

class _KeepHomeTab extends StatefulWidget {
  const _KeepHomeTab({super.key, required this.child});
  final Widget child;

  @override
  State<_KeepHomeTab> createState() => _KeepHomeTabState();
}

class _KeepHomeTabState extends State<_KeepHomeTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.state});
  final QuizState state;
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final form = GlobalKey<FormState>();
  late final url = TextEditingController(text: widget.state.serverUrl);
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  bool register = true, busy = false, checking = false;
  String? connectionStatus;
  final serverField = GlobalKey<FormFieldState<String>>();
  String province = 'Bagmati';
  String? error;
  @override
  void dispose() {
    url.dispose();
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    final client = NepalQuizApi(url.text.trim());
    try {
      await client.checkConnection();
      final profile = register
          ? await client.register(
              email: email.text.trim(),
              password: password.text,
              displayName: name.text.trim(),
              province: province,
            )
          : await client.login(email.text.trim(), password.text);
      await widget.state.connect(client, profile);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      client.close();
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> checkServer() async {
    if (checking || busy || !serverField.currentState!.validate()) return;
    setState(() {
      checking = true;
      connectionStatus = null;
    });
    final client = NepalQuizApi(url.text);
    try {
      await client.checkConnection();
      if (mounted) {
        setState(
          () => connectionStatus =
              'Connected to SochaaNaa! Ready to play together.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => connectionStatus = friendlyError(e));
    } finally {
      client.close();
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => !onlineFeaturesEnabled
      ? Scaffold(
          appBar: AppHeader(title: const AppText('Online')),
          body: const OnlineComingSoon(),
        )
      : Scaffold(
          appBar: AppHeader(title: const AppText('Your next adventure')),
          body: pageBody([
            const AppBrand(large: true),
            const SizedBox(height: 18),
            heading(
              widget.state.online ? 'You’re connected' : 'Explore together.',
            ),
            const SizedBox(height: 10),
            if (widget.state.online) ...[
              if (widget.state.player?['isGuest'] == true)
                const AppText('Guest profile · saved on this device'),
              AppText(
                '${widget.state.player!['displayName']} · ${widget.state.player!['province']}\n${widget.state.player!['xp']} XP',
                style: const TextStyle(height: 1.8),
              ),
              const SizedBox(height: 20),
              AppText('Server: ${widget.state.serverUrl}'),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  widget.state.signOut();
                  Navigator.pop(context);
                },
                child: const AppText('Sign out & practise offline'),
              ),
            ] else ...[
              const AppText(
                'Play with friends over Wi-Fi or mobile data. Connect to the same public quiz server for shared games and rankings.',
              ),
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: AppText('Create account')),
                  ButtonSegment(value: false, label: AppText('Sign in')),
                ],
                selected: {register},
                onSelectionChanged: busy
                    ? null
                    : (value) => setState(() => register = value.first),
              ),
              const SizedBox(height: 22),
              Form(
                key: form,
                child: Column(
                  children: [
                    TextFormField(
                      key: serverField,
                      controller: url,
                      enabled: !busy && !checking,
                      onChanged: (_) => setState(() => connectionStatus = null),
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Quiz server address'),
                        hintText: tr(
                          context,
                          'https://your-server.onrender.com',
                        ),
                      ),
                      validator: (value) {
                        try {
                          normalizeServerUrl(value ?? '');
                          return null;
                        } on FormatException catch (error) {
                          return error.message;
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    const AppText(
                      'Use the public HTTPS address shared by the host. Everyone can join from different networks. Local IP addresses work only on the host’s network.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: busy || checking ? null : checkServer,
                      icon: const Icon(Icons.wifi_tethering),
                      label: AppText(
                        checking ? 'Checking server…' : 'Check connection',
                      ),
                    ),
                    if (connectionStatus != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: AppText(
                          connectionStatus!,
                          semanticsLabel: connectionStatus,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    const SizedBox(height: 18),
                    if (register) ...[
                      TextFormField(
                        controller: name,
                        maxLength: 40,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Display name'),
                        ),
                        validator: (v) => (v?.trim().length ?? 0) < 2
                            ? 'Use at least two characters'
                            : null,
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Email'),
                      ),
                      validator: (v) => (v?.contains('@') ?? false)
                          ? null
                          : 'Enter your email',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Password'),
                        helperText: 'At least 10 characters',
                      ),
                      validator: (v) => (v?.length ?? 0) < 10
                          ? 'Use at least 10 characters'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    if (register)
                      DropdownButtonFormField<String>(
                        initialValue: province,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Your province'),
                        ),
                        items: provinces
                            .map(
                              (p) =>
                                  DropdownMenuItem(value: p, child: AppText(p)),
                            )
                            .toList(),
                        onChanged: (v) => province = v!,
                      ),
                    const SizedBox(height: 20),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: AppText(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: busy || checking ? null : submit,
                        child: AppText(
                          busy
                              ? 'Connecting…'
                              : register
                              ? 'Create account'
                              : 'Sign in',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const AppText('Keep practising offline'),
              ),
            ],
          ]),
        );
}

class QuestionPicture extends StatelessWidget {
  const QuestionPicture({
    super.key,
    required this.state,
    required this.question,
  });
  final QuizState state;
  final Map<String, dynamic> question;
  @override
  Widget build(BuildContext context) {
    final path = question['imageUrl'] as String?;
    if (path == null) return const SizedBox.shrink();
    if (state.photos.any((photo) => photo['path'] == path)) {
      return HeritagePhoto(photos: state.photos, path: path);
    }
    final Widget picture;
    final filename = path.split('/').last;
    if ([
      'himalaya.svg',
      'stupa.svg',
      'temple.svg',
      'fort.svg',
      'flag.svg',
      'scroll.svg',
    ].contains(filename)) {
      picture = SvgPicture.asset('assets/$filename', fit: BoxFit.cover);
    } else if (state.api == null) {
      return const SizedBox.shrink();
    } else if (path.endsWith('.svg')) {
      picture = SvgPicture.network(
        state.api!.imageUri(path).toString(),
        fit: BoxFit.cover,
        placeholderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
      );
    } else {
      picture = Image.network(
        state.api!.imageUri(path).toString(),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Center(child: AppText('Picture unavailable')),
      );
    }
    return Column(
      children: [
        Semantics(
          label: question['imageAlt'] as String? ?? 'Question illustration',
          image: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 125,
              width: double.infinity,
              child: picture,
            ),
          ),
        ),
        if (question['imageCredit'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 12),
            child: Text(
              question['imageCredit'].toString(),
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ),
      ],
    );
  }
}

class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.state,
    required this.quiz,
    this.multiplayer = false,
  });
  final QuizState state;
  final Map<String, dynamic> quiz;
  final bool multiplayer;
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final List<Map<String, dynamic>> questions =
      (widget.quiz['questions'] as List)
          .cast<Map<String, dynamic>>()
          .where(
            (q) => !(widget.quiz['answeredQuestionIds'] as List? ?? [])
                .contains(q['id']),
          )
          .toList();
  final scroll = ScrollController();
  final feedbackAnchor = GlobalKey();
  final discoveryAnchor = GlobalKey();
  final missed = <Map<String, dynamic>>[];
  int index = 0, score = 0, combo = 0;
  int? choice;
  bool busy = false, finished = false;
  bool discoveryDismissed = false;
  Map<String, dynamic>? feedback;
  String? error;
  bool get offline => widget.quiz['id'] == 'offline';
  int get totalQuestions => (widget.quiz['questions'] as List).length;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (choice == null || busy || feedback != null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final q = questions[index];
      final Map<String, dynamic> answer;
      if (offline) {
        final correct = choice == q['correct'];
        if (q['category'] != 'custom') {
          await widget.state.recordPractice(q['id'], correct);
        }
        answer = {
          ...withQuestionMetadata(q),
          'correct': correct,
          'correctIndex': q['correct'],
          'explanation': q['explanation'],
          'sourceUrl': q['source'],
          'facts': q['facts'],
        };
      } else {
        answer = Map<String, dynamic>.from(
          await widget.state.api!.answer(widget.quiz['id'], q['id'], choice!),
        );
      }
      if (!widget.multiplayer) {
        if (answer['correct'] == true) {
          score += 10;
          combo++;
        } else {
          combo = 0;
          missed.add({
            ...q,
            for (final key in [
              'interestingFact',
              'yearDate',
              'relatedPerson',
              'relatedPlace',
            ])
              key: answer[key],
            'correct': answer['correctIndex'],
            'explanation': answer['explanation'],
            'source': answer['sourceUrl'],
            'facts': answer['facts'],
            'image': q['imageUrl'],
            'alt': q['imageAlt'],
            'credit': q['imageCredit'],
          });
        }
      }
      if (mounted) {
        setState(() => feedback = answer);
        if (answer['correct'] is bool) {
          AppAudio.of(context)?.play(
            answer['correct'] == true ? QuizSound.correct : QuizSound.incorrect,
          );
        }
      }
      unawaited(HapticFeedback.lightImpact());
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target =
              discoveryAnchor.currentContext ?? feedbackAnchor.currentContext;
          if (mounted && target != null) {
            Scrollable.ensureVisible(
              target,
              alignment: 0.08,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = offline
              ? 'Could not save on this device. Please try again.'
              : friendlyError(e),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> next() async {
    if (busy || feedback == null || finished) return;
    if (index + 1 < questions.length) {
      setState(() {
        index++;
        choice = null;
        feedback = null;
        discoveryDismissed = false;
        error = null;
      });
      if (scroll.hasClients) scroll.jumpTo(0);
      return;
    }
    if (widget.multiplayer) {
      Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      if (!offline) {
        final result = await widget.state.api!.results(widget.quiz['id']);
        score = result['score'] as int;
        await widget.state.refreshProfile();
      }
      if (mounted) {
        setState(() => finished = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && scroll.hasClients) scroll.jumpTo(0);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (finished || questions.isEmpty) {
      final perfect = totalQuestions > 0 && score == totalQuestions * 10;
      return Scaffold(
        appBar: AppHeader(title: const AppText('Quiz complete')),
        body: pageBody([
          const SizedBox(height: 24),
          if (questions.isNotEmpty)
            RoundScoreCard(result: RoundResult(score ~/ 10, totalQuestions)),
          const SizedBox(height: 20),
          heading(
            questions.isEmpty
                ? 'All answers submitted.'
                : perfect
                ? 'A perfect little adventure!'
                : 'One step wiser!',
          ),
          const SizedBox(height: 16),
          if (questions.isNotEmpty) ...[
            AppText(
              '$score / ${totalQuestions * 10} points',
              style: const TextStyle(
                fontSize: 26,
                color: green,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            AppText(
              '${score ~/ 10} of $totalQuestions correct. ${perfect ? 'Keep that curiosity going.' : 'Every mistake is something new to learn.'}',
            ),
          ],
          const SizedBox(height: 18),
          AppText(
            widget.multiplayer
                ? 'Return to your room for the final scores.'
                : widget.quiz['personal'] == true
                ? 'Personal quiz complete. Your questions do not affect practice XP.'
                : offline
                ? 'Practice saved! You have ${widget.state.progress.mastered.length * 10} practice XP on this device.'
                : 'Progress saved. New discoveries earn leaderboard XP.',
          ),
          const SizedBox(height: 28),
          if (offline && !widget.multiplayer) ...[
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => QuizPage(
                    state: widget.state,
                    quiz: widget.state.practiceQuiz(widget.state.samples),
                  ),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const AppText('Play another mixed quiz'),
            ),
            const SizedBox(height: 12),
          ],
          if (missed.isNotEmpty) ...[
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => QuizPage(
                    state: widget.state,
                    quiz: widget.state.practiceQuiz(missed, shuffle: false),
                  ),
                ),
              ),
              icon: const Icon(Icons.replay_rounded),
              label: AppText(
                'Practise ${missed.length} missed ${missed.length == 1 ? 'question' : 'questions'}',
              ),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              widget.multiplayer ? 'Back to room' : 'Keep exploring',
            ),
          ),
        ], controller: scroll),
      );
    }
    final q = questions[index];
    final correctIndex = feedback?['correctIndex'];
    final answerFacts = feedback?['facts'] as List<dynamic>? ?? [];
    final discoveryTurn =
        !widget.multiplayer &&
        feedback?['correct'] is bool &&
        (index + 1) % 3 == 0 &&
        answerFacts.isNotEmpty;
    return HistoryDateScope(
      adOnly:
          q['category'] == 'world-history' ||
          q['category'] == 'world-knowledge' ||
          q['category'] == 'custom',
      child: Scaffold(
        appBar: AppHeader(
          title: AppText(
            widget.multiplayer ? 'Friend challenge' : 'Your little adventure',
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : feedback == null
                        ? (choice == null ? null : submit)
                        : next,
                    child: AppText(
                      busy
                          ? 'Saving…'
                          : feedback == null
                          ? 'Check answer'
                          : index + 1 == questions.length
                          ? widget.multiplayer
                                ? 'Back to room'
                                : 'See my result'
                          : 'Next question',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: pageBody([
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            children: [
              AppText(
                'QUESTION ${index + 1} OF ${questions.length}',
                style: const TextStyle(
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: green,
                ),
              ),
              AppText(
                combo >= 2
                    ? '$combo in a row!'
                    : offline
                    ? 'Practice'
                    : 'Online',
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!widget.multiplayer) ...[
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              child: Align(
                key: ValueKey(score),
                alignment: Alignment.centerLeft,
                child: AppText(
                  '$score / ${questions.length * 10} points',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: (index + (feedback == null ? 0 : 1)) / questions.length,
            borderRadius: BorderRadius.circular(8),
            minHeight: 8,
          ),
          const SizedBox(height: 8),
          AppText(
            'Goal: 60% · ${RoundResult(0, questions.length).needed} correct to pass',
            style: const TextStyle(fontSize: 12, color: green),
          ),
          const SizedBox(height: 20),
          if (q['revealImageAfterAnswer'] != true || feedback != null)
            QuestionPicture(state: widget.state, question: q),
          if ((q['knowledgeType'] ?? q['kind']) == 'belief')
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: AppText(
                'TRADITION & BELIEF',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          AppText(
            q['prompt'].toString(),
            style: const TextStyle(
              fontSize: 23,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          const TranslationNote(),
          const SizedBox(height: 8),
          AppText('Difficulty: ${q['difficulty'] ?? 1}/5'),
          if (!offline)
            AppText('${q['xpReward'] ?? 10} XP on first correct answer'),
          if (feedback == null) QuestionHint(question: q),
          const SizedBox(height: 22),
          for (var i = 0; i < (q['choices'] as List).length; i++)
            Builder(
              builder: (context) {
                final right = feedback != null && correctIndex == i;
                final wrong =
                    feedback != null &&
                    !widget.multiplayer &&
                    choice == i &&
                    correctIndex != i;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      backgroundColor: right
                          ? const Color(0xFFDFEEDC)
                          : wrong
                          ? const Color(0xFFFFEAE2)
                          : choice == i
                          ? AppPalette.soft
                          : Colors.white,
                      foregroundColor: ink,
                      disabledForegroundColor: ink,
                      side: BorderSide(
                        color: right
                            ? AppPalette.success
                            : wrong
                            ? const Color(0xFFB95538)
                            : choice == i
                            ? AppPalette.primary
                            : AppPalette.line,
                        width: right || choice == i ? 2 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: busy || feedback != null
                        ? null
                        : () {
                            unawaited(HapticFeedback.selectionClick());
                            setState(() => choice = i);
                          },
                    child: Row(
                      children: [
                        AppText(
                          String.fromCharCode(65 + i),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: green,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: AppText(
                            q['choices'][i].toString(),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        if (right || wrong)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Icon(
                              right
                                  ? Icons.check_circle
                                  : Icons.cancel_outlined,
                              color: right
                                  ? AppPalette.success
                                  : const Color(0xFFB95538),
                              size: 22,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (feedback != null)
            Card(
              key: feedbackAnchor,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      widget.multiplayer
                          ? 'Answer saved'
                          : feedback!['correct'] == true
                          ? 'You’ve got it!'
                          : 'A new thing to remember',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 19,
                        color: green,
                      ),
                    ),
                    if (!widget.multiplayer &&
                        feedback!['correct'] == true) ...[
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: Color(0xFFA66C17),
                            size: 20,
                          ),
                          SizedBox(width: 4),
                          AppText(
                            '+10 points',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (!widget.multiplayer && feedback!['correct'] != true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppText(
                          'Correct answer: ${tr(context, q['choices'][correctIndex])}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    AppText(
                      widget.multiplayer
                          ? 'Results appear when everyone finishes or the game timer ends.'
                          : feedback!['explanation'].toString(),
                    ),
                    if (!widget.multiplayer) ...[
                      if (feedback!['correct'] != true && choice != null) ...[
                        const SizedBox(height: 10),
                        AppText(
                          'Your answer: ${tr(context, q['choices'][choice])}',
                          style: const TextStyle(color: AppPalette.muted),
                        ),
                      ],
                      ReadingSources(source: feedback!['sourceUrl']),
                      QuestionContext(question: feedback!),
                      if (widget.state.learning.lessonForChapter(q['category'])
                          case final lesson?)
                        TextButton.icon(
                          icon: const Icon(Icons.menu_book_outlined, size: 18),
                          label: const AppText('Read related lesson'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LearningReader(
                                library: widget.state.learning,
                                lesson: lesson,
                                photos: widget.state.photos,
                                onPractice: (chapters) async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => QuizPage(
                                        state: widget.state,
                                        quiz: widget.state.practiceQuiz(
                                          widget.state.samples.where(
                                            (q) => chapters.contains(
                                              q['category'],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          if (feedback != null && !widget.multiplayer) ...[
            if (discoveryTurn && !discoveryDismissed)
              SizedBox(
                key: discoveryAnchor,
                child: AnswerDiscovery(
                  key: ValueKey('discovery-${q['id']}'),
                  fact: Map<String, dynamic>.from(answerFacts.first),
                  onDismiss: () => setState(() => discoveryDismissed = true),
                ),
              )
            else if (!discoveryTurn)
              QuestionFacts(facts: answerFacts),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: AppText(error!, style: const TextStyle(color: Colors.red)),
            ),
        ], controller: scroll),
      ),
    );
  }
}

class LessonPage extends StatefulWidget {
  const LessonPage({
    super.key,
    required this.state,
    required this.category,
    required this.title,
  });
  final QuizState state;
  final String category, title;
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late Future<List<dynamic>> lessons = load();
  final scroll = ScrollController();
  int index = 0;
  bool revealed = false, busy = false;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void changeCard(int next) {
    setState(() {
      index = next;
      revealed = false;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<List<dynamic>> load() => widget.state.online
      ? widget.state.api!
            .lessons(widget.category)
            .then((v) => v as List<dynamic>)
      : Future.value(
          widget.state.samples
              .where((q) => widget.state.matchesCategory(q, widget.category))
              .map(
                (q) => {
                  ...q,
                  'imageUrl': q['image'],
                  'imageAlt': q['alt'],
                  'imageCredit': q['credit'],
                  'sourceUrl': q['source'],
                },
              )
              .toList(),
        );
  Future<void> play() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final quiz = await widget.state.startQuiz(widget.category);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QuizPage(state: widget.state, quiz: quiz),
        ),
      );
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: AppText(widget.title)),
    body: FutureBuilder<List<dynamic>>(
      future: lessons,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return pageBody([
            AppText(friendlyError(snapshot.error!)),
            TextButton(
              onPressed: () => setState(() => lessons = load()),
              child: const AppText('Try again'),
            ),
          ]);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return const Center(
            child: AppText('No study cards in this chapter yet.'),
          );
        }
        final item = Map<String, dynamic>.from(snapshot.data![index]);
        return pageBody([
          Row(
            children: [
              const Icon(Icons.style_outlined, color: green),
              const SizedBox(width: 10),
              Expanded(
                child: AppText(
                  'STUDY CARD ${index + 1} / ${snapshot.data!.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          QuestionPicture(state: widget.state, question: item),
          if ((item['knowledgeType'] ?? item['kind']) == 'belief')
            const AppText(
              'Traditional account',
              style: TextStyle(color: green),
            ),
          heading(item['prompt']?.toString() ?? 'A little discovery'),
          const SizedBox(height: 24),
          if (!revealed)
            OutlinedButton.icon(
              onPressed: () => setState(() => revealed = true),
              icon: const Icon(Icons.visibility_outlined),
              label: const AppText('Reveal the answer'),
            ),
          if (revealed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      item['lesson'].toString().split('\n\n').last,
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.5,
                        color: ink,
                      ),
                    ),
                    ReadingSources(source: item['sourceUrl']),
                  ],
                ),
              ),
            ),
          if (revealed)
            QuestionFacts(facts: item['facts'] as List<dynamic>? ?? []),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              TextButton.icon(
                onPressed: index == 0 ? null : () => changeCard(index - 1),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const AppText('Previous'),
              ),
              TextButton.icon(
                onPressed: index + 1 == snapshot.data!.length
                    ? null
                    : () => changeCard(index + 1),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const AppText('Next card'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: busy ? null : play,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const AppText('Try this chapter’s quiz'),
          ),
        ], controller: scroll);
      },
    ),
  );
}

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, required this.state});
  final QuizState state;
  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final code = TextEditingController();
  Map<String, dynamic>? room;
  Timer? timer;
  bool busy = false, polling = false;
  String? error;
  NepalQuizApi get api => widget.state.api!;
  @override
  void dispose() {
    timer?.cancel();
    api.stopWatchingRoom();
    code.dispose();
    super.dispose();
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void observe(Map<String, dynamic> value) {
    if (!mounted) return;
    setState(() => room = value);
    api.watchRoom(value['code'], (update) {
      if (mounted) setState(() => room = update);
    }, onError: (_) {});
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => refresh());
  }

  Future<void> refresh() async {
    if (polling || room == null) return;
    polling = true;
    try {
      final latest = Map<String, dynamic>.from(await api.room(room!['code']));
      if (mounted) {
        setState(() {
          room = latest;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      polling = false;
    }
  }

  Future<void> play() async {
    final quiz = Map<String, dynamic>.from(
      await api.quiz(room!['session']['id']),
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            QuizPage(state: widget.state, quiz: quiz, multiplayer: true),
      ),
    );
    await refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: const AppText('Better with friends')),
    body: pageBody([
      const Icon(Icons.groups_rounded, size: 76, color: green),
      const SizedBox(height: 16),
      if (room == null) ...[
        heading('Same curiosity.\nA little competition.'),
        const SizedBox(height: 14),
        const AppText(
          'Create a room and share its code. Everyone must connect to the same quiz server.',
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () => perform(
                  () async => observe(
                    Map<String, dynamic>.from(await api.createRoom()),
                  ),
                ),
          icon: const Icon(Icons.add),
          label: const AppText('Create a room'),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: AppText('or join your friends', textAlign: TextAlign.center),
        ),
        TextField(
          controller: code,
          maxLength: 8,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: tr(context, 'Room code')),
        ),
        OutlinedButton(
          onPressed: busy
              ? null
              : () => perform(
                  () async => observe(
                    Map<String, dynamic>.from(
                      await api.joinRoom(code.text.trim().toUpperCase()),
                    ),
                  ),
                ),
          child: const AppText('Join room'),
        ),
      ] else ...[
        const AppText(
          'YOUR ROOM CODE',
          textAlign: TextAlign.center,
          style: TextStyle(letterSpacing: 2, fontSize: 12),
        ),
        SelectableText(
          room!['code'],
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
            color: green,
          ),
        ),
        TextButton.icon(
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: room!['code'])),
          icon: const Icon(Icons.copy, size: 18),
          label: const AppText('Copy room code'),
        ),
        const SizedBox(height: 12),
        AppText(
          room!['status'] == 'waiting'
              ? 'Waiting for your explorers…'
              : room!['status'] == 'playing'
              ? 'Challenge in progress · 15-minute limit'
              : 'The results are in!',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        for (final player in room!['players'] as List)
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: AppText(player['displayName']),
              subtitle: AppText(
                room!['status'] == 'completed'
                    ? '${player['passed'] == true ? 'Passed' : 'Keep practising'} · ${player['percentage']}% · pass mark 60%'
                    : player['id'] == room!['hostId']
                    ? 'Host'
                    : 'Explorer',
              ),
              trailing: AppText(
                room!['status'] == 'completed'
                    ? '${player['score']} pts'
                    : '${player['answered']} answered',
              ),
            ),
          ),
        const SizedBox(height: 18),
        if (room!['status'] == 'waiting' &&
            room!['hostId'] == widget.state.player!['id'])
          FilledButton(
            onPressed: busy || (room!['players'] as List).length < 2
                ? null
                : () => perform(() async {
                    final updated = Map<String, dynamic>.from(
                      await api.startRoom(
                        room!['code'],
                        count: maxRoundQuestions,
                      ),
                    );
                    if (mounted) setState(() => room = updated);
                  }),
            child: const AppText('Start the challenge'),
          ),
        if (room!['status'] == 'playing')
          FilledButton(
            onPressed: busy ? null : () => perform(play),
            child: const AppText('Open my questions'),
          ),
        if (room!['status'] == 'completed')
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => perform(() async {
                    final result = await api.results(room!['session']['id']);
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuestionReviewPage(
                          state: widget.state,
                          questions: result['questions'] as List<dynamic>,
                        ),
                      ),
                    );
                  }),
            icon: const Icon(Icons.lightbulb_outline),
            label: const AppText('Review questions & facts'),
          ),
        if (room!['status'] == 'completed')
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Back to exploring'),
          ),
      ],
      if (busy)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.all(14),
          child: AppText(error!, style: const TextStyle(color: Colors.red)),
        ),
    ]),
  );
}

class QuestionReviewPage extends StatelessWidget {
  const QuestionReviewPage({
    super.key,
    required this.state,
    required this.questions,
  });
  final QuizState state;
  final List<dynamic> questions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: const AppText('Discoveries from this round')),
    body: pageBody([
      for (var i = 0; i < questions.length; i++) ...[
        AppText(
          'QUESTION ${i + 1}',
          style: const TextStyle(color: green, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        QuestionPicture(
          state: state,
          question: Map<String, dynamic>.from(questions[i]),
        ),
        heading(questions[i]['prompt']),
        const SizedBox(height: 12),
        AppText(
          'Correct answer: ${questions[i]['choices'][questions[i]['correctIndex']]}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        AppText(questions[i]['explanation']),
        QuestionContext(question: questions[i]),
        QuestionFacts(facts: questions[i]['facts'] as List<dynamic>? ?? []),
        ReadingSources(source: questions[i]['sourceUrl']),
        const Divider(height: 40),
      ],
    ]),
  );
}
