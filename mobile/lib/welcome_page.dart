import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_accounts.dart';
import 'google_sign_in.dart';

const guestWelcomeKey = 'welcomeGuestV1';

/// Google sessions are persisted by Supabase; the offline guest choice is local.
class WelcomeGate extends StatefulWidget {
  const WelcomeGate({
    super.key,
    required this.prefs,
    this.cloud,
    required this.child,
  });
  final SharedPreferences prefs;
  final CloudAccounts? cloud;
  final Widget child;

  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

class _WelcomeGateState extends State<WelcomeGate> {
  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final signedIn =
        cloud?.user != null &&
        cloud!.user!.isAnonymous == false &&
        cloud.store.userId == cloud.user!.id &&
        !cloud.switching;
    if (signedIn || widget.prefs.getBool(guestWelcomeKey) == true) {
      return widget.child;
    }
    return WelcomePage(
      accountError: cloud?.accountError,
      onGoogle: () async {
        if (cloud == null) {
          throw StateError(
            'Google sign-in is unavailable. Restart the app or continue as a guest.',
          );
        }
        await beginGoogleSignIn(cloud.client);
      },
      onGuest: () async {
        if (!await widget.prefs.setBool(guestWelcomeKey, true)) {
          throw StateError('Could not save your choice. Please try again.');
        }
        if (mounted) setState(() {});
      },
    );
  }
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.onGoogle,
    required this.onGuest,
    this.accountError,
  });
  final Future<void> Function() onGoogle, onGuest;
  final String? accountError;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool busy = false;
  String? error;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is StateError ? e.message.toString() : 'Could not connect to Google. Please try again or continue as a guest.';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff142237),
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/photos/everest-sunset.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0.15, 0),
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x55102030), Color(0x33102030), Color(0xdd0b1724)],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000;
              final padding = wide ? 64.0 : 24.0;
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.all(padding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/logo.png',
                              width: 42,
                              height: 42,
                            ),
                            const SizedBox(width: 12),
                            const Flexible(
                              child: Text(
                                'SochaaNaa!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: wide ? 90 : 28),
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: introduction(true)),
                              const SizedBox(width: 72),
                              SizedBox(width: 410, child: signInPanel()),
                            ],
                          )
                        else ...[
                          introduction(false),
                          const SizedBox(height: 24),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: signInPanel(compact: true),
                            ),
                          ),
                        ],
                        SizedBox(height: wide ? 90 : 36),
                        const Text(
                          'THE HIMALAYAS, NEPAL',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            letterSpacing: 2.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Photo: Nir B. Gurung · CC BY-SA 4.0',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget introduction(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (wide)
        const Text(
          'A LITTLE CURIOSITY. A WORLD TO DISCOVER.',
          style: TextStyle(
            color: Color(0xfff4d6aa),
            fontSize: 11,
            letterSpacing: 2,
            height: 1.6,
            fontWeight: FontWeight.w700,
          ),
        ),
      if (wide) const SizedBox(height: 20),
      Text(
        'Let your\ncuriosity soar.',
        style: TextStyle(
          color: Colors.white,
          fontSize: wide ? 64 : 36,
          height: 1.08,
          letterSpacing: -1.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (wide) const SizedBox(height: 22),
      if (wide)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 410),
          child: const Text(
            'Discover Nepal, explore the world, and learn something new with every quiz.',
            style: TextStyle(
              color: Color(0xffe5eaf0),
              fontSize: 16,
              height: 1.7,
            ),
          ),
        ),
      if (wide) const SizedBox(height: 24),
      if (wide)
        const Text(
          'EXPLORE  /  LEARN  /  PLAY',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            letterSpacing: 2.6,
          ),
        ),
    ],
  );

  Widget signInPanel({bool compact = false}) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? 24 : 30),
        decoration: BoxDecoration(
          color: const Color(0x66223248),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: .28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'नमस्ते',
              style: TextStyle(
                color: Color(0xfff4d6aa),
                fontFamily: 'NotoSansDevanagari',
                fontSize: 24,
              ),
            ),
            if (!compact) const SizedBox(height: 12),
            if (!compact)
              const Text(
                'Welcome to\nSochaaNaa!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 14),
            const Text(
              'Your next discovery starts here.',
              style: TextStyle(
                color: Color(0xffe5eaf0),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: busy ? null : () => run(widget.onGoogle),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xff233047),
                disabledBackgroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 18,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: SvgPicture.asset(
                'assets/google-mark.svg',
                width: 21,
                height: 21,
                excludeFromSemantics: true,
              ),
              label: const Text(
                'Continue with Google',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Save your learning progress across devices.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                height: 1.5,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Row(
                children: [
                  Expanded(child: Divider(color: Colors.white24)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'or',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.white24)),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => run(widget.onGuest),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 18,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.person_outline_rounded, size: 21),
              label: const Text(
                'Continue as guest',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jump right in. Guest progress stays on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                height: 1.5,
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (error != null || widget.accountError != null)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error ?? widget.accountError!,
                    style: const TextStyle(
                      color: Color(0xffffd6c9),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
