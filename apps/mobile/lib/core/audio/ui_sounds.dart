import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The short interface sounds of Websachat.
///
/// Every sound is a rendered one-shot of a few hundred milliseconds, so it can
/// follow a gesture without trailing behind it. Several variants keep repeated
/// taps from sounding mechanical.
enum UiSound {
  navigation(['sounds/navigation_pop.wav'], volume: 0.23),

  /// Confirming a light gesture: a selection, a tab change, a pressed button.
  tap([
    'sounds/ui_tap_01.wav',
    'sounds/ui_tap_02.wav',
    'sounds/ui_tap_03.wav',
  ], volume: 0.4),

  /// A positive result: following, joining a room, saving, sending a message.
  success(['sounds/ui_success.wav'], volume: 0.55),

  /// Something was refused: a validation error or a failed request.
  error(['sounds/ui_error.wav'], volume: 0.5),

  /// A new notification or message arrived.
  notify(['sounds/ui_notify.wav'], volume: 0.5),

  /// A gift was sent. Rare and celebratory, so it is longer than the rest.
  gift(['sounds/ui_gift.wav'], volume: 0.6);

  const UiSound(this.assets, {required this.volume});

  final List<String> assets;
  final double volume;
}

/// Plays [UiSound]s. Playback is fire and forget: a missing audio device, a
/// silent phone or an unavailable platform channel must never interrupt the
/// interface, so every failure is swallowed.
class UiSounds {
  UiSounds._();

  static final UiSounds instance = UiSounds._();

  /// Turned off from Settings; the app keeps it in sync with the user's choice.
  bool enabled = true;

  /// Set by [attach] once a real platform is running the app. Widget tests
  /// pump the interface without one, and the audio plugin cannot be created
  /// there, so nothing is played until the entry point says so.
  bool _attached = false;

  /// Allows playback. Called once from the app entry point.
  void attach() => _attached = true;

  final math.Random _random = math.Random();
  final Map<String, AudioPlayer> _players = {};

  /// Plays [sound] without waiting for it to finish.
  void play(UiSound sound) {
    if (!enabled || !_attached) return;
    final asset = sound.assets[_random.nextInt(sound.assets.length)];
    try {
      final player = _players.putIfAbsent(asset, () {
        final created = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
        unawaited(
          created.setPlayerMode(PlayerMode.lowLatency).catchError((
            Object error,
          ) {
            debugPrint('UiSounds: low latency mode unavailable ($error)');
          }),
        );
        return created;
      });
      unawaited(
        player.play(AssetSource(asset), volume: sound.volume).catchError((
          Object error,
        ) {
          // Audio is decoration; a failure here must stay silent.
          debugPrint('UiSounds: $asset could not play ($error)');
        }),
      );
    } catch (error) {
      debugPrint('UiSounds: $asset could not play ($error)');
    }
  }

  /// Frees the players, for example when the app is detached.
  Future<void> dispose() async {
    final players = _players.values.toList();
    _players.clear();
    for (final player in players) {
      try {
        await player.dispose();
      } catch (error) {
        debugPrint('UiSounds: player could not be disposed ($error)');
      }
    }
  }
}
