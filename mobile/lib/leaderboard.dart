import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

import 'language.dart';

const _background = Color(0xFF121212);
const _blue = Color(0xFF80B8FA);
const _gold = Color(0xFFFFC928);
const _teal = Color(0xFF68DBD0);
const _muted = Color(0xFFABABAF);
const _provinces = [
  'Koshi',
  'Madhesh',
  'Bagmati',
  'Gandaki',
  'Lumbini',
  'Karnali',
  'Sudurpashchim',
];

/// Server rankings only: local practice and cloud backups cannot award public XP.
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({
    super.key,
    required this.api,
    required this.onlineEnabled,
    required this.onConnect,
    this.signedIn = false,
    this.ensureConnected,
  });
  final NepalQuizApi? Function() api;
  final bool onlineEnabled;
  final Future<void> Function() onConnect;
  final bool signedIn;
  final Future<void> Function()? ensureConnected;

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage>
    with WidgetsBindingObserver {
  String period = 'monthly';
  String? province;
  Map<String, dynamic>? data;
  Object? error;
  bool loading = false;
  int generation = 0;
  Duration serverOffset = Duration.zero;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final reset = data?['resetsAt'] as int?;
      if (reset != null &&
          _now.millisecondsSinceEpoch >= reset &&
          !loading &&
          error == null) {
        _load();
      } else {
        setState(() {});
      }
    });
  }

  DateTime get _now => DateTime.now().toUtc().add(serverOffset);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final request = ++generation;
    setState(() {
      data = null;
      error = null;
      loading =
          widget.onlineEnabled && (widget.api() != null || widget.signedIn);
    });
    try {
      if (widget.onlineEnabled && widget.signedIn) {
        await widget.ensureConnected?.call();
      }
      if (!mounted || request != generation) return;
      final api = widget.onlineEnabled ? widget.api() : null;
      if (api == null) {
        setState(() => loading = false);
        return;
      }
      final result = await api.seasonalLeaderboard(
        period: period,
        province: province,
      );
      if (!mounted || request != generation) return;
      setState(() {
        data = result;
        serverOffset = DateTime.fromMillisecondsSinceEpoch(
          result['serverNow'] as int,
          isUtc: true,
        ).difference(DateTime.now().toUtc());
        loading = false;
      });
    } catch (e) {
      if (!mounted || request != generation) return;
      setState(() {
        error = e;
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _rules() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF222228),
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_outlined, color: _teal, size: 36),
            const SizedBox(height: 16),
            const AppText(
              'How to earn XP',
              style: TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            for (final text in [
              'Earn 10 XP the first time you answer a question correctly in an online quiz.',
              'Repeat answers and offline practice do not add leaderboard XP.',
              if (widget.api()?.leaderboardPeriods.contains('daily') == true) 'Daily rankings reset at midnight in Nepal. Global rankings never reset.',
              widget.api()?.leaderboardPeriods.contains('daily') == true
                  ? 'Weekly rankings reset at midnight after Saturday. Monthly rankings reset at midnight after the last day of the month. Both use Nepal time.'
                  : 'Weekly rankings reset on Monday. Monthly rankings reset on the first day of the month. Both reset at midnight in Nepal.',
              'Equal scores share a rank. Your all-time XP stays saved when a new period begins.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AppText(
                  text,
                  style: const TextStyle(color: Color(0xFFE0E0E4), height: 1.6),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final entries = (data?['entries'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final me = data?['me'] as Map<String, dynamic>?;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: const ColorScheme.dark(
          primary: _blue,
          surface: _background,
          secondary: _teal,
        ),
        textTheme: theme.textTheme.apply(
          bodyColor: const Color(0xFFDEDEE2),
          displayColor: const Color(0xFFDEDEE2),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFDEDEE2)),
        dividerColor: const Color(0xFF303033),
      ),
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          foregroundColor: const Color(0xFFDEDEE2),
          surfaceTintColor: Colors.transparent,
          shape: const Border(),
          actions: [
            if (AppLanguage.of(context) case final language?)
              LanguageSwitch(
                language: language,
                selectedColor: _blue,
                unselectedColor: _muted,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF313047),
                child: me == null
                    ? const Icon(
                        Icons.person_outline,
                        size: 22,
                        color: Color(0xFFCFC9E6),
                      )
                    : Text(
                        _initials(me['displayName'] as String),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: AppText(
                      'Leaderboard',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFDEDEE2),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _rules,
                      style: TextButton.styleFrom(
                        foregroundColor: _background,
                        backgroundColor: _teal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.emoji_events_outlined, size: 22),
                      label: const AppText(
                        'How to earn XP',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final value
                        in widget.api()?.leaderboardPeriods ??
                            const ['weekly', 'monthly'])
                      Semantics(
                        selected: period == value,
                        child: InkWell(
                          onTap: () {
                            if (period != value) {
                              period = value;
                              _load();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: period == value
                                      ? _blue
                                      : const Color(0xFF303033),
                                  width: period == value ? 2 : 1,
                                ),
                              ),
                            ),
                            child: AppText(
                              switch (value) {
                                'daily' => 'Daily',
                                'weekly' => 'Weekly',
                                'all' => 'Global',
                                _ => 'Monthly',
                              },
                              style: TextStyle(
                                color: period == value ? _blue : _muted,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: province ?? 'all',
                                  isExpanded: true,
                                  dropdownColor: const Color(0xFF242428),
                                  style: const TextStyle(
                                    color: _muted,
                                    fontFamily: 'NotoSans',
                                    fontSize: 13,
                                  ),
                                  icon: const Icon(
                                    Icons.expand_more,
                                    color: _muted,
                                    size: 19,
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'all',
                                      child: AppText('All Nepal'),
                                    ),
                                    for (final p in _provinces)
                                      DropdownMenuItem(
                                        value: p,
                                        child: AppText(p),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    province = value == 'all' ? null : value;
                                    _load();
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              onPressed: loading ? null : _load,
                              tooltip: tr(context, 'Refresh rankings'),
                              icon: const Icon(
                                Icons.refresh,
                                color: _blue,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        if (data != null) ...[
                          _countdown(context),
                          const SizedBox(height: 24),
                        ],
                        if (loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 70),
                            child: Column(
                              children: [
                                CircularProgressIndicator(color: _blue),
                                SizedBox(height: 20),
                                AppText('Loading rankings…'),
                              ],
                            ),
                          ),
                        if (error != null)
                          _message(
                            Icons.cloud_off_outlined,
                            'Rankings could not be loaded',
                            'Check your connection and try again.',
                            action: 'Try again',
                            onPressed: _load,
                          ),
                        if (!loading && error == null && data == null)
                          _message(
                            Icons.emoji_events_outlined,
                            widget.onlineEnabled
                                ? 'Join the leaderboard'
                                : 'Online rankings are coming soon',
                            widget.onlineEnabled
                                ? widget.signedIn
                                      ? 'You are already signed in. Choose your public player name and province once to join the rankings.'
                                      : 'Join with a nickname to compete with learners across Nepal. No email or password needed.'
                                : 'Keep practising. Rankings will appear here when online competition is available.',
                            action: widget.onlineEnabled
                                ? widget.signedIn
                                      ? 'Set up player profile'
                                      : 'Connect online'
                                : null,
                            onPressed: () async {
                              await widget.onConnect();
                              if (mounted) await _load();
                            },
                          ),
                        if (data != null && entries.isEmpty)
                          _message(
                            Icons.emoji_events_outlined,
                            'A new start',
                            'No XP earned here yet. Be the first to master a new question online.',
                          ),
                        if (entries.isNotEmpty) ...[
                          _Podium(entries: entries.take(3).toList()),
                          const SizedBox(height: 24),
                          for (final row in entries.skip(3))
                            _RankingRow(
                              row: row,
                              highlighted: row['id'] == me?['id'],
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: Text(
                              '${tr(context, 'Ranked players')}: ${data!['totalPlayers']} · ${tr(context, 'Showing')}: ${entries.length}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                _pinned(context, me),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _countdown(BuildContext context) {
    if (data!['resetsAt'] == null) {
      return const AppText('All-time rankings. Scores never reset.');
    }
    final remaining = DateTime.fromMillisecondsSinceEpoch(
      data!['resetsAt'] as int,
      isUtc: true,
    ).difference(_now);
    final minutes = math.max(0, remaining.inMinutes);
    final time =
        '${minutes ~/ 1440}${tr(context, 'd')} ${minutes % 1440 ~/ 60}${tr(context, 'h')} ${minutes % 60}${tr(context, 'm')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF40282F),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFFFF4F6),
            radius: 21,
            child: Icon(
              Icons.schedule_rounded,
              color: Color(0xFFFF879F),
              size: 30,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text:
                        '${tr(context, period == 'daily'
                            ? 'Daily leaderboard resets in'
                            : period == 'monthly'
                            ? 'Monthly leaderboard resets in'
                            : 'Weekly leaderboard resets in')} ',
                  ),
                  TextSpan(
                    text: time,
                    style: const TextStyle(
                      color: Color(0xFFFF8BA3),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 14, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(
    IconData icon,
    String title,
    String body, {
    String? action,
    VoidCallback? onPressed,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
    child: Column(
      children: [
        Icon(icon, size: 62, color: _teal),
        const SizedBox(height: 22),
        AppText(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        AppText(
          body,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, height: 1.6),
        ),
        if (action != null) ...[
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: _background,
            ),
            child: AppText(action),
          ),
        ],
      ],
    ),
  );

  Widget _pinned(BuildContext context, Map<String, dynamic>? me) => Container(
    key: const ValueKey('pinned-rank'),
    width: double.infinity,
    color: const Color(0xFF183A60),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: SafeArea(
      top: false,
      child: me != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppText(
                  'Your rank',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                _RankingRow(row: me),
                if (me['highestScore'] != null || me['quizzesPlayed'] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${tr(context, 'Highest score')}: ${me['highestScore'] ?? 0}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          '${tr(context, 'Quizzes played')}: ${me['quizzesPlayed'] ?? 0}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                if (me['rank'] == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppText(
                      me['outsideProvince'] == true
                          ? 'Choose your province or All Nepal to see your rank.'
                          : 'Earn your first XP this period to get ranked.',
                      style: const TextStyle(
                        color: Color(0xFFC6D9EF),
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            )
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: AppText(
                loading
                    ? 'Loading your rank…'
                    : error != null
                    ? 'Your rank is unavailable'
                    : 'Your rank will appear here',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFC6D9EF), fontSize: 13),
              ),
            ),
    ),
  );
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((s) => s.isNotEmpty)
    .take(2)
    .map((s) => s.characters.first)
    .join()
    .toUpperCase();

class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.row, this.highlighted = false});
  final Map<String, dynamic> row;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    final name = Text(
      row['displayName'] as String,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14, color: Color(0xFFDEDEE2)),
    );
    return Semantics(
      container: true,
      child: Container(
        color: highlighted ? const Color(0xFF192C40) : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF04111D),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${row['rank'] ?? '—'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                if (largeText) const Spacer() else Expanded(child: name),
                const SizedBox(width: 12),
                Flexible(
                  flex: largeText ? 1 : 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Score(row['xp'] as int),
                  ),
                ),
              ],
            ),
            if (largeText) ...[const SizedBox(height: 8), name],
          ],
        ),
      ),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score(this.xp);
  final int xp;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$xp XP',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: _gold, size: 24),
          const SizedBox(width: 4),
          Text(
            '$xp',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFDEDEE2),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Podium extends StatelessWidget {
  const _Podium({required this.entries});
  final List<Map<String, dynamic>> entries;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
      final width = math.min(112.0, constraints.maxWidth / 3 - 16);
      Widget player(int index) {
        final row = entries[index];
        final rank = row['rank'] as int;
        final medal = rank == 1
            ? _gold
            : rank == 2
            ? const Color(0xFFA8A8AC)
            : const Color(0xFFBF8549);
        final size = index == 0 ? width : width * .82;
        return Semantics(
          container: true,
          label: '${tr(context, 'Rank')} $rank',
          child: Padding(
            padding: EdgeInsets.only(
              top: index == 0 || largeText ? 0 : width * .18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: size + 22,
                  width: size + 8,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFDED6E9),
                          border: Border.all(color: medal, width: 4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: CustomPaint(painter: _BookMascot(index == 1)),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        child: CustomPaint(
                          painter: _RibbonPainter(),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: medal,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                              child: Text(
                                '$rank',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Tooltip(
                  message: row['displayName'] as String,
                  child: Text(
                    row['displayName'] as String,
                    textAlign: TextAlign.center,
                    maxLines: largeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Score(row['xp'] as int),
                ),
              ],
            ),
          ),
        );
      }

      if (largeText) {
        return Column(
          children: [
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: player(i),
              ),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: entries.length > 1 ? player(1) : const SizedBox.shrink(),
          ),
          const SizedBox(width: 6),
          Expanded(child: player(0)),
          const SizedBox(width: 6),
          Expanded(
            child: entries.length > 2 ? player(2) : const SizedBox.shrink(),
          ),
        ],
      );
    },
  );
}

// Original vector mascot: a curious little book, painted at any display density.
class _BookMascot extends CustomPainter {
  const _BookMascot(this.sunglasses);
  final bool sunglasses;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final outline = Paint()
      ..color = const Color(0xFF48245F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final book = RRect.fromRectAndRadius(
      const Rect.fromLTWH(23, 34, 63, 61),
      const Radius.circular(17),
    );
    canvas.drawRRect(book, Paint()..color = const Color(0xFF9060AF));
    canvas.drawRRect(book, outline);
    canvas.drawLine(const Offset(31, 39), const Offset(31, 84), outline);
    canvas.drawPath(
      Path()
        ..moveTo(51, 34)
        ..quadraticBezierTo(45, 15, 29, 8),
      outline,
    );
    final leaf = Path()
      ..moveTo(49, 27)
      ..quadraticBezierTo(19, 30, 17, 5)
      ..quadraticBezierTo(49, 2, 49, 27);
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF65C7BA));
    canvas.drawPath(
      Path()
        ..moveTo(47, 25)
        ..lineTo(29, 13),
      Paint()
        ..color = const Color(0xFF387E79)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final x in [47.0, 71.0]) {
      canvas.drawCircle(
        Offset(x, 57),
        10,
        Paint()..color = const Color(0xFFC8A7DE),
      );
      canvas.drawCircle(Offset(x, 57), 10, outline);
      canvas.drawCircle(
        Offset(x + 1, 57),
        3,
        Paint()..color = const Color(0xFF321B46),
      );
      canvas.drawCircle(Offset(x + 2, 55), 1, Paint()..color = Colors.white);
    }
    canvas.drawLine(const Offset(57, 57), const Offset(61, 57), outline);
    if (sunglasses) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(35, 48, 48, 15),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF5CDBD1),
      );
      canvas.drawLine(
        const Offset(59, 49),
        const Offset(56, 62),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(52, 75)
        ..quadraticBezierTo(60, 85, 67, 74),
      outline,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BookMascot oldDelegate) =>
      sunglasses != oldDelegate.sunglasses;
}

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(6, 20)
        ..lineTo(2, 40)
        ..lineTo(11, 34)
        ..lineTo(16, 41)
        ..lineTo(20, 24)
        ..lineTo(27, 40)
        ..lineTo(29, 32)
        ..lineTo(36, 36)
        ..lineTo(26, 18)
        ..close(),
      Paint()..color = const Color(0xFFB4B4B4),
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => false;
}
