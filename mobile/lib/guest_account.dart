import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

import 'language.dart';

class GuestIdentity {
  const GuestIdentity({
    required this.key,
    required this.name,
    required this.province,
  });
  final String key, name, province;
  factory GuestIdentity.create(String name, String province) {
    final random = Random.secure();
    final key = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return GuestIdentity(key: key, name: name, province: province);
  }
  Map<String, String> toJson() => {
    'key': key,
    'name': name,
    'province': province,
  };
  factory GuestIdentity.fromJson(Map<String, dynamic> json) => GuestIdentity(
    key: json['key'] as String,
    name: json['name'] as String,
    province: json['province'] as String,
  );
}

/// Credentials are scoped to the exact quiz origin and kept out of progress sync.
class GuestIdentityStore {
  const GuestIdentityStore();
  static const _storage = FlutterSecureStorage();
  String _key(String origin) =>
      'quizGuestV1:${Uri.encodeComponent(normalizeServerUrl(origin))}';
  Future<GuestIdentity?> read(String origin) async {
    final value = await _storage.read(key: _key(origin));
    return value == null
        ? null
        : GuestIdentity.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  Future<void> save(String origin, GuestIdentity identity) async {
    await _storage.write(
      key: _key(origin),
      value: jsonEncode(identity.toJson()),
    );
    if ((await read(origin))?.key != identity.key) {
      throw StateError('Guest identity could not be saved');
    }
  }
}

class GuestAccountPage extends StatefulWidget {
  const GuestAccountPage({
    super.key,
    required this.serverUrl,
    required this.onConnected,
    required this.onEmailSignIn,
    this.store = const GuestIdentityStore(),
    this.createApi = _api,
  });
  final String serverUrl;
  final GuestIdentityStore store;
  final NepalQuizApi Function(String) createApi;
  final Future<void> Function(NepalQuizApi, Map<String, dynamic>) onConnected;
  final Future<bool> Function() onEmailSignIn;
  static NepalQuizApi _api(String url) => NepalQuizApi(url);
  @override
  State<GuestAccountPage> createState() => _GuestAccountPageState();
}

class _GuestAccountPageState extends State<GuestAccountPage> {
  final form = GlobalKey<FormState>();
  late final url = TextEditingController(text: widget.serverUrl);
  final name = TextEditingController();
  GuestIdentity? saved;
  String? province, error;
  bool busy = false, restoring = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      if (widget.serverUrl.isNotEmpty) {
        final identity = await widget.store.read(widget.serverUrl);
        if (!mounted) return;
        saved = identity;
        name.text = identity?.name ?? '';
        province = identity?.province;
      }
    } catch (_) {
      if (mounted) {
        error = 'Could not open your saved guest profile. Please try again.';
      }
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> _submit() async {
    if (busy || restoring) return;
    String origin;
    try {
      origin = normalizeServerUrl(url.text);
    } on FormatException catch (_) {
      form.currentState!.validate();
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    NepalQuizApi? api;
    try {
      // Read before validating a new nickname: a saved guest can rejoin directly.
      final existing = await widget.store.read(origin);
      if (!mounted) return;
      if (existing == null && !form.currentState!.validate()) return;
      final identity =
          existing ?? GuestIdentity.create(name.text.trim(), province!);
      api = widget.createApi(origin);
      await api.checkConnection();
      // Persist before account creation, so a lost response cannot orphan XP.
      if (existing == null) await widget.store.save(origin, identity);
      final player = await api.joinGuest(
        guestKey: identity.key,
        displayName: identity.name,
        province: identity.province,
      );
      await widget.onConnected(api, player);
      api = null; // Ownership passes to the app only after a successful connection.
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is QuizApiException
              ? (e.status == 404
                    ? 'Guest accounts are not available on this server yet.'
                    : e.message)
              : 'Could not connect your guest profile. Your saved identity has been kept. Try again.',
        );
      }
    } finally {
      api?.close();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    url.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppHeader(title: const AppText('Play as a guest')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 62,
                color: Color(0xFF3457C9),
              ),
              const SizedBox(height: 20),
              AppText(
                saved == null
                    ? 'Your name on the leaderboard'
                    : 'Welcome back, guest',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              const AppText(
                'Choose a nickname and province. No email or password needed.',
              ),
              const SizedBox(height: 24),
              if (restoring)
                const Center(child: CircularProgressIndicator())
              else
                Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // A deployed app supplies this address. Local previews can enter it.
                      if (widget.serverUrl.isEmpty) ...[
                        TextFormField(
                          controller: url,
                          enabled: !busy,
                          autocorrect: false,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: tr(context, 'Quiz server address'),
                          ),
                          validator: (value) {
                            try {
                              normalizeServerUrl(value ?? '');
                              return null;
                            } catch (_) {
                              return tr(
                                context,
                                'Enter the quiz server address',
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                      TextFormField(
                        controller: name,
                        readOnly: saved != null,
                        enabled: !busy,
                        maxLength: 40,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Nickname'),
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 2
                            ? tr(context, 'Use at least two characters')
                            : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: province,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Your province'),
                        ),
                        items: [
                          for (final value in [
                            'Koshi',
                            'Madhesh',
                            'Bagmati',
                            'Gandaki',
                            'Lumbini',
                            'Karnali',
                            'Sudurpashchim',
                          ])
                            DropdownMenuItem(
                              value: value,
                              child: AppText(value),
                            ),
                        ],
                        onChanged: busy || saved != null
                            ? null
                            : (value) => setState(() => province = value),
                        validator: (value) => value == null
                            ? tr(context, 'Choose your province')
                            : null,
                      ),
                      const SizedBox(height: 22),
                      const AppText(
                        'Your guest profile stays on this device and quiz server. Clearing app data or browser storage loses access to it.',
                        style: TextStyle(fontSize: 13, height: 1.6),
                      ),
                      const SizedBox(height: 12),
                      const AppText(
                        'Only online quizzes earn leaderboard XP. Your offline practice stays saved separately.',
                        style: TextStyle(fontSize: 13, height: 1.6),
                      ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: AppText(
                            error!,
                            style: const TextStyle(color: Color(0xFFB42318)),
                          ),
                        ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: busy ? null : _submit,
                        icon: const Icon(Icons.person_outline),
                        label: AppText(
                          busy
                              ? 'Connecting…'
                              : saved == null
                              ? 'Continue as guest'
                              : 'Rejoin as guest',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final connected = await widget.onEmailSignIn();
                                if (connected && context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                        child: const AppText('Use email and password'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
