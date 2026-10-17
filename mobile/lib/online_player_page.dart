import 'package:flutter/material.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

import 'online_player_api.dart';
import 'language.dart';

class OnlinePlayerPage extends StatefulWidget {
  const OnlinePlayerPage({
    super.key,
    required this.openApi,
    required this.onConnected,
    required this.onDisconnect,
    this.player,
  });
  final Future<OnlinePlayerApi> Function() openApi;
  final Future<void> Function(NepalQuizApi, Map<String, dynamic>) onConnected;
  final VoidCallback onDisconnect;
  final Map<String, dynamic>? player;
  @override
  State<OnlinePlayerPage> createState() => _OnlinePlayerPageState();
}

class _OnlinePlayerPageState extends State<OnlinePlayerPage> {
  final name = TextEditingController();
  final form = GlobalKey<FormState>();
  String province = 'Bagmati';
  String? error;
  bool busy = true;
  OnlinePlayerApi? api;
  Map<String, dynamic>? saved;

  @override
  void initState() {
    super.initState();
    saved = widget.player;
    _restore();
  }

  Future<void> _restore() async {
    try {
      api = await widget.openApi();
      if (!mounted) {
        api?.close();
        return;
      }
      if (saved?['id'] != api!.userId) saved = null;
      if (saved == null && api!.userId != null) {
        try {
          saved = Map<String, dynamic>.from(await api!.profile());
        } on QuizApiException catch (e) {
          if (e.status != 404) rethrow;
        }
      }
    } catch (e) {
      error = e is QuizApiException
          ? e.message
          : 'Could not connect. Check your connection and try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _connect() async {
    if (saved == null && !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      api ??= await widget.openApi();
      final player =
          saved ?? await api!.connectPlayer(name.text.trim(), province);
      await widget.onConnected(api!, player);
      api = null;
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is QuizApiException
              ? e.message
              : 'Could not connect. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    api?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppHeader(title: const AppText('Online player')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 64,
                    color: Colors.amber,
                  ),
                  const SizedBox(height: 20),
                  if (saved != null) ...[
                    Text(
                      saved!['displayName'] as String,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      '${saved!['xp']} XP · ${saved!['quizzesPlayed'] ?? 0} quizzes completed',
                    ),
                    if (saved!['highestScore'] != null)
                      Text('Highest score: ${saved!['highestScore']}'),
                    const SizedBox(height: 12),
                    SelectableText('Player ID: ${saved!['id']}'),
                  ] else ...[
                    AppText(
                      api?.isGuest == false
                          ? 'You are already signed in. Choose your public player name and province once to join the rankings.'
                          : 'Choose the name other players will see.',
                    ),
                    TextFormField(
                      controller: name,
                      enabled: !busy,
                      maxLength: 30,
                      decoration: const InputDecoration(
                        labelText: 'Player name',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 2
                          ? 'Enter at least 2 characters.'
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: province,
                      decoration: const InputDecoration(labelText: 'Province'),
                      items: [
                        for (final p in [
                          'Koshi',
                          'Madhesh',
                          'Bagmati',
                          'Gandaki',
                          'Lumbini',
                          'Karnali',
                          'Sudurpashchim',
                        ])
                          DropdownMenuItem(value: p, child: Text(p)),
                      ],
                      onChanged: busy
                          ? null
                          : (value) => setState(() => province = value!),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (api?.isGuest != false)
                    const Text(
                      'Your guest identity is saved on this device. Clearing app data or uninstalling can lose access to it. Your name and score appear on the leaderboard.',
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Online quizzes earn 10 XP for each newly mastered question. Offline practice stays separate.',
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : _connect,
                    child: Text(
                      busy
                          ? 'Connecting…'
                          : saved == null
                          ? (api?.isGuest == false
                                ? 'Save player profile'
                                : 'Continue as guest')
                          : 'Continue online',
                    ),
                  ),
                  if (widget.player != null && api?.isGuest != false)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              widget.onDisconnect();
                              Navigator.pop(context);
                            },
                      child: const Text('Disconnect & practise offline'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
