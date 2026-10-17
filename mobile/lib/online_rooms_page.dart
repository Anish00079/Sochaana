import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'photos.dart';

import 'package:nepal_quiz_api/nepal_quiz_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'language.dart';
import 'online_room_api.dart';

class OnlineRoomsPage extends StatefulWidget {
  const OnlineRoomsPage({
    super.key,
    required this.api,
    required this.categories,
  });
  final OnlineRoomApi api;
  final List<Map<String, dynamic>> categories;
  @override
  State<OnlineRoomsPage> createState() => _OnlineRoomsPageState();
}

class _OnlineRoomsPageState extends State<OnlineRoomsPage>
    with WidgetsBindingObserver {
  final customCode = TextEditingController();
  final joinCode = TextEditingController();
  final clock = Stopwatch();
  final scroll = ScrollController();
  Timer? timer;
  Map<String, dynamic>? room;
  String mode = 'duel', category = '';
  String? error, lastCode;
  int count = 10, seconds = 30, ticks = 0;
  bool busy = false, polling = false;
  int get now =>
      ((room?['serverNow'] as num?)?.toInt() ?? 0) + clock.elapsedMilliseconds;
  String get storageKey => 'onlineRoom:${widget.api.userId}';
  bool get host => room?['hostId'] == widget.api.userId;
  bool get teacher => host && room?['mode'] == 'classroom';
  List<Map<String, dynamic>> get players => (room?['players'] as List? ?? [])
      .map((p) => Map<String, dynamic>.from(p as Map))
      .toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || room == null) return;
      setState(() => ticks++);
      if ((room?['status'] == 'playing' || ticks.isEven) &&
          ModalRoute.of(context)?.isCurrent == true &&
          !const ['completed', 'closed'].contains(room?['status'])) {
        unawaited(_refresh());
      }
    });
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => lastCode = prefs.getString(storageKey));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    customCode.dispose();
    joinCode.dispose();
    scroll.dispose();
    super.dispose();
  }

  String _message(Object e) => e is QuizApiException
      ? e.message
      : 'Connection interrupted. Please try again.';
  void _apply(Map<String, dynamic> value) {
    if (!mounted) return;
    final changed = room?['questionIndex'] != value['questionIndex'];
    setState(() {
      room = value;
      error = null;
      clock.reset();
      clock.start();
    });
    if (changed && scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> _refresh() async {
    if (room == null || busy || polling) return;
    polling = true;
    final code = room!['code'];
    try {
      final value = await widget.api.roomAction('get', {'code': code});
      if (mounted &&
          room?['code'] == code &&
          (value['serverNow'] as num) >= (room?['serverNow'] as num? ?? 0)) {
        _apply(value);
      }
    } catch (e) {
      if (mounted) setState(() => error = _message(e));
    } finally {
      polling = false;
    }
  }

  Future<void> _run(String action, Map<String, dynamic> data) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final value = await widget.api.roomAction(action, data);
      if (!mounted) return;
      _apply(value);
      if (action == 'create' || action == 'join') {
        lastCode = value['code'] as String;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(storageKey, lastCode!);
      }
    } catch (e) {
      if (mounted) setState(() => error = _message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _end() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText(
          room?['status'] == 'waiting' ? 'Close this room?' : 'End this quiz?',
        ),
        content: const AppText(
          'Everyone in the room will see that it has ended.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('End room'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _run('end', {'code': room!['code']});
    }
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppText(
      text,
      style: const TextStyle(
        fontSize: 23,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    ),
  );
  Widget _panel(List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Widget _field(Widget child) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);

  List<Widget> _lobbyForm() => [
    _panel([
      const Icon(Icons.groups_rounded, size: 42, color: AppPalette.primary),
      const SizedBox(height: 12),
      _heading('One code. Play together.'),
      const AppText(
        'Challenge a friend or bring your classroom together for a live quiz.',
      ),
      const SizedBox(height: 16),
      const AppText(
        'One point per correct answer. Faster correct answers break ties. Room scores are separate from global XP.',
        style: TextStyle(color: AppPalette.muted, fontSize: 13),
      ),
    ]),
    if (lastCode != null)
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: OutlinedButton.icon(
          onPressed: busy ? null : () => _run('join', {'code': lastCode}),
          icon: const Icon(Icons.history),
          label: AppText('Rejoin room $lastCode'),
        ),
      ),
    _panel([
      _heading('Join a room'),
      _field(
        TextField(
          controller: joinCode,
          textCapitalization: TextCapitalization.characters,
          maxLength: 12,
          decoration: InputDecoration(
            labelText: tr(context, 'Room code'),
            hintText: 'ABCD1234',
            counterText: '',
          ),
          onSubmitted: (_) {
            if (!busy) _run('join', {'code': joinCode.text.trim()});
          },
        ),
      ),
      FilledButton.icon(
        onPressed: busy
            ? null
            : () => _run('join', {'code': joinCode.text.trim()}),
        icon: const Icon(Icons.login),
        label: const AppText('Join room'),
      ),
    ]),
    _panel([
      _heading('Create a room'),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          ChoiceChip(
            label: const AppText('1v1 friend'),
            selected: mode == 'duel',
            onSelected: busy ? null : (_) => setState(() => mode = 'duel'),
          ),
          ChoiceChip(
            label: const AppText('Classroom'),
            selected: mode == 'classroom',
            onSelected: busy ? null : (_) => setState(() => mode = 'classroom'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      AppText(
        mode == 'duel'
            ? 'You and one friend answer together. Move on as soon as both answer.'
            : 'You host as the teacher. Up to 50 students can join and answer.',
      ),
      const SizedBox(height: 20),
      _field(
        DropdownButtonFormField<String>(
          initialValue: category,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'Topic')),
          items: [
            const DropdownMenuItem(value: '', child: AppText('Mixed quiz')),
            for (final item in widget.categories)
              DropdownMenuItem(
                value: item['id'] as String,
                child: AppText(
                  item['name'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: busy
              ? null
              : (value) => setState(() => category = value ?? ''),
        ),
      ),
      _field(
        DropdownButtonFormField<int>(
          initialValue: count,
          decoration: InputDecoration(labelText: tr(context, 'Questions')),
          items: [
            for (final n in [1, 5, 10, 15, 20])
              DropdownMenuItem(value: n, child: AppText('$n')),
          ],
          onChanged: busy ? null : (value) => setState(() => count = value!),
        ),
      ),
      _field(
        DropdownButtonFormField<int>(
          initialValue: seconds,
          decoration: InputDecoration(
            labelText: tr(context, 'Seconds per question'),
          ),
          items: [
            for (final n in [15, 30, 45, 60])
              DropdownMenuItem(value: n, child: AppText('$n')),
          ],
          onChanged: busy ? null : (value) => setState(() => seconds = value!),
        ),
      ),
      _field(
        TextField(
          controller: customCode,
          textCapitalization: TextCapitalization.characters,
          maxLength: 12,
          decoration: InputDecoration(
            labelText: tr(context, 'Custom code (optional)'),
            helperText: tr(
              context,
              '4 to 12 letters or numbers; leave blank to generate',
            ),
          ),
        ),
      ),
      FilledButton.icon(
        onPressed: busy
            ? null
            : () => _run('create', {
                'mode': mode,
                'count': count,
                'seconds': seconds,
                if (category.isNotEmpty) 'category': category,
                if (customCode.text.trim().isNotEmpty)
                  'code': customCode.text.trim(),
              }),
        icon: const Icon(Icons.add),
        label: AppText(mode == 'duel' ? 'Create 1v1 room' : 'Create classroom'),
      ),
    ]),
  ];

  Widget _standings() => _panel([
    _heading(
      room?['status'] == 'completed'
          ? 'Final leaderboard'
          : room?['status'] == 'waiting'
          ? 'Players in room'
          : 'Live leaderboard',
    ),
    if (players.isEmpty) const AppText('Waiting for students to join...'),
    for (final player in players)
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: AppPalette.soft,
          child: Text('${player['rank']}'),
        ),
        title: Text(
          '${player['name']}${player['id'] == widget.api.userId ? ' (you)' : ''}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: room?['status'] == 'waiting'
            ? null
            : AppText(
                '${((player['timeMs'] as num) / 1000).toStringAsFixed(2)} s on correct answers',
              ),
        trailing: AppText(
          '${player['score']} correct',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    if (room?['status'] != 'waiting')
      const AppText(
        'Scores update after each question closes. Fewer seconds on correct answers wins a tie.',
        style: TextStyle(fontSize: 12, color: AppPalette.muted),
      ),
  ]);

  List<Widget> _roomContent() {
    final r = room!;
    final status = r['status'];
    final question = r['question'] as Map?;
    final deadline = (r['questionEndsAt'] as num?)?.toInt();
    final remaining = deadline == null
        ? 0
        : ((deadline - now) / 1000).ceil().clamp(
            0,
            r['secondsPerQuestion'] as int,
          );
    final choice = r['yourChoice'];
    final previous = r['previousQuestion'] as Map?;
    return [
      _panel([
        AppText(
          r['mode'] == 'duel' ? '1v1 friend' : 'Classroom',
          style: const TextStyle(
            color: AppPalette.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        SelectableText(
          r['code'] as String,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: r['code'] as String));
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: AppText('Room code copied')),
              );
            }
          },
          icon: const Icon(Icons.copy, size: 18),
          label: const AppText('Copy room code'),
        ),
        AppText('Host: ${r['hostName']}'),
        AppText(
          '${players.length}/${r['capacity']} players · ${r['questionCount']} questions · ${r['secondsPerQuestion']} s each',
        ),
      ]),
      if (status == 'waiting')
        _panel([
          _heading(host ? 'Your room is ready' : 'Waiting for the host'),
          const AppText(
            'Share the code. Everyone joins before the host starts. Keep this page open.',
          ),
          if (host) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy || players.length < (teacher ? 1 : 2)
                  ? null
                  : () => _run('start', {'code': r['code']}),
              icon: const Icon(Icons.play_arrow),
              label: const AppText('Start quiz'),
            ),
            TextButton(
              onPressed: busy ? null : _end,
              child: const AppText('Close room'),
            ),
          ],
        ]),
      if (status == 'playing' && question == null)
        _panel([
          _heading('Get ready!'),
          AppText(
            'Starts in ${((((r['startsAt'] as num) - now) / 1000).ceil()).clamp(0, 5)} s',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
          ),
          const AppText(
            'The next question starts when everyone answers or time runs out.',
          ),
        ]),
      if (status == 'playing' && question != null)
        _panel([
          Row(
            children: [
              Expanded(
                child: AppText(
                  'Question ${(r['questionIndex'] as int) + 1} of ${r['questionCount']}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              AppText(
                '$remaining s',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: remaining <= 5
                      ? Colors.red.shade700
                      : AppPalette.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: remaining / (r['secondsPerQuestion'] as num),
          ),
          const SizedBox(height: 22),
          if (question['imageUrl'] != null &&
              question['revealImageAfterAnswer'] != true) ...[
            SizedBox(
              height: 150,
              child: (question['imageUrl'] as String).endsWith('.svg')
                  ? SvgPicture.asset(
                      'assets/${(question['imageUrl'] as String).split('/').last}',
                      semanticsLabel:
                          question['imageAlt'] as String? ??
                          'Question illustration',
                    )
                  : Image.asset(
                      photoAsset(question['imageUrl'] as String),
                      fit: BoxFit.contain,
                      semanticLabel:
                          question['imageAlt'] as String? ??
                          'Question illustration',
                      errorBuilder: (_, _, _) =>
                          const AppText('Picture unavailable'),
                    ),
            ),
            if (question['imageCredit'] != null)
              AppText(
                question['imageCredit'].toString(),
                style: const TextStyle(fontSize: 11),
              ),
            const SizedBox(height: 12),
          ],
          AppText(
            question['prompt'] as String,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < (question['choices'] as List).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton(
                onPressed: busy || teacher || choice != null || remaining == 0
                    ? null
                    : () => _run('answer', {
                        'code': r['code'],
                        'questionId': question['id'],
                        'choice': i,
                      }),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.centerLeft,
                  backgroundColor: choice == i ? AppPalette.soft : null,
                  side: BorderSide(
                    color: choice == i ? AppPalette.primary : AppPalette.line,
                    width: choice == i ? 2 : 1,
                  ),
                ),
                child: AppText(
                  '${String.fromCharCode(65 + i)}. ${(question['choices'] as List)[i]}',
                ),
              ),
            ),
          if (teacher)
            AppText(
              '${r['submittedCount']} of ${players.length} students answered',
            ),
          if (!teacher && choice != null)
            const AppText(
              'Answer saved. Waiting for everyone else or the timer to end.',
            ),
          if (remaining == 0)
            const AppText('Time is up. Loading the next question...'),
        ]),
      if (previous != null && !teacher)
        _panel([
          _heading('Previous answer'),
          AppText(previous['prompt'] as String),
          AppText(
            previous['correct'] == true
                ? 'Correct! +1 point'
                : previous['yourChoice'] == null
                ? 'No answer in time'
                : 'Not quite this time',
          ),
          AppText(
            'Correct answer: ${(previous['choices'] as List)[previous['correctIndex'] as int]}',
          ),
          if ((previous['explanation'] as String? ?? '').isNotEmpty)
            AppText(previous['explanation'] as String),
        ]),
      if (status == 'completed')
        _panel([
          const Icon(Icons.emoji_events, color: AppPalette.primary, size: 48),
          const SizedBox(height: 12),
          _heading('Quiz complete!'),
          const AppText(
            'Most correct answers wins. Faster correct answers break ties.',
          ),
        ]),
      if (status == 'closed')
        _panel([
          _heading('Room closed'),
          const AppText('The host closed this room before the quiz started.'),
        ]),
      if (status != 'closed') _standings(),
      if (teacher && status == 'playing')
        OutlinedButton(
          onPressed: busy ? null : _end,
          child: const AppText('End quiz for everyone'),
        ),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: busy
            ? null
            : () => setState(() {
                room = null;
                error = null;
              }),
        child: const AppText('Back to rooms'),
      ),
      const SizedBox(height: 8),
      const AppText(
        'Room codes work for 24 hours. You can rejoin with the same account if you leave this screen.',
        style: TextStyle(fontSize: 12, color: AppPalette.muted),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(
      title: const AppText('Friends & classroom'),
      actions: [
        if (room != null)
          IconButton(
            tooltip: tr(context, 'Refresh room'),
            onPressed: busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
      ],
    ),
    body: Column(
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          Material(
            color: const Color(0xFFFFEDEA),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 10),
                  Expanded(child: AppText(error!)),
                  if (room != null)
                    TextButton(
                      onPressed: busy ? null : _refresh,
                      child: const AppText('Retry'),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(20),
                children: room == null ? _lobbyForm() : _roomContent(),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
