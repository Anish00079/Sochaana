import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum QuizSound { correct, incorrect, select }

abstract interface class AudioOutput {
  Future<void> effect(QuizSound sound);
  Future<void> stopEffects();
  Future<void> dispose();
}

class AssetAudioOutput implements AudioOutput {
  final _player = AudioPlayer();
  @override
  Future<void> effect(QuizSound sound) async {
    await _player.stop();
    await _player.play(
      AssetSource('audio/${sound.name}.wav'),
      volume: sound == QuizSound.select ? 0.3 : 0.65,
      ctx: kIsWeb
          ? null
          : AudioContext(
              android: const AudioContextAndroid(
                audioFocus: AndroidAudioFocus.none,
              ),
            ),
    );
  }

  @override
  Future<void> stopEffects() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}

/// User actions trigger audio. Legacy music preferences are never read.
class AppAudio extends ChangeNotifier with WidgetsBindingObserver {
  AppAudio(this.prefs, {AudioOutput? output})
    : _output = output ?? AssetAudioOutput(),
      effectsEnabled = prefs.getBool('audio.effects') ?? true {
    WidgetsBinding.instance.addObserver(this);
  }
  final SharedPreferences prefs;
  final AudioOutput _output;
  bool effectsEnabled;
  bool _active = true, _disposed = false;
  String? error;
  Future<void> _effectQueue = Future.value();
  Future<void> _saveQueue = Future.value();
  int _epoch = 0;
  bool get muted => !effectsEnabled;

  void _report(String message) {
    if (_disposed) return;
    error = message;
    notifyListeners();
  }

  void play(QuizSound sound) {
    if (_disposed || !_active || !effectsEnabled) return;
    final epoch = ++_epoch;
    _effectQueue = _effectQueue.then((_) async {
      if (_disposed || !_active || !effectsEnabled || epoch != _epoch) return;
      try {
        await _output.effect(sound);
      } catch (_) {
        _report('Answer sound could not play. You can keep playing.');
      }
    });
  }

  void _stop() {
    _epoch++;
    _effectQueue = _effectQueue.then((_) async {
      if (_disposed) return;
      try {
        await _output.stopEffects();
      } catch (_) {
        /* Keep quizzes usable. */
      }
    });
  }

  void configure({required bool effects}) {
    if (_disposed) return;
    effectsEnabled = effects;
    error = null;
    if (!effects) _stop();
    notifyListeners();
    _saveQueue = _saveQueue.then((_) async {
      try {
        if (!await prefs.setBool('audio.effects', effects)) {
          throw StateError('Preferences unavailable');
        }
      } catch (_) {
        _report('Could not save sound settings on this device.');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (!_active) _stop();
  }

  Future<void> get settled => Future.wait([_effectQueue, _saveQueue]);
  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(settled.then((_) => _output.dispose()).catchError((Object _) {}));
    super.dispose();
  }

  static AppAudio? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AudioScope>()?.notifier;
}

class AudioScope extends InheritedNotifier<AppAudio> {
  const AudioScope({super.key, required AppAudio audio, required super.child})
    : super(notifier: audio);
}
