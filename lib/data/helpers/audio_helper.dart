import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../common/constants/app_sounds.dart';
import 'firebase_helper.dart';

abstract class TablaAudioService {
  Future<void> preload();
  Future<void> play(String soundAsset, {double volume = 1.0});
  Future<void> startBackground(String soundAsset, {double volume = 0.55});
  Future<void> setBackgroundVolume(double volume);
  Future<void> stopBackground();
  Future<void> playFile(
    String filePath, {
    double volume = 1.0,
    VoidCallback? onComplete,
  });
  Future<void> pauseFile();
  Future<void> stopFile();
  Future<void> dispose();
}

class AudioplayersTablaAudioService implements TablaAudioService {
  AudioplayersTablaAudioService({
    this.voicesPerSound = 6,
    MethodChannel? sfxChannel,
  }) : _sfxChannel =
           sfxChannel ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
               ? const MethodChannel(_sfxChannelName)
               : null);

  static const String _sfxChannelName = 'com.tabla.music/sfx_engine';

  final int voicesPerSound;
  final MethodChannel? _sfxChannel;

  final Map<String, List<AudioPlayer>> _pools = {};
  final Map<String, int> _nextIndex = {};
  final Map<AudioPlayer, double> _lastPoolVolumes = {};
  AudioPlayer? _bgPlayer;
  String? _activeBgAsset;
  AudioPlayer? _recordingPlayer;
  StreamSubscription<void>? _recordingCompleteSub;

  bool _isDisposed = false;
  bool? _nativeSfxAvailable;
  Future<void>? _preloadFuture;

  AudioContext get _audioContext => AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  @override
  Future<void> preload() {
    return _preloadFuture ??= _preloadInternal();
  }

  Future<void> _preloadInternal() async {
    if (_isDisposed) return;

    if (_sfxChannel != null && _nativeSfxAvailable != false) {
      try {
        final loaded = await _sfxChannel.invokeMethod<bool>('preload', {
          'assets': AppSounds.homeAll,
        });
        if (loaded == true) {
          _nativeSfxAvailable = true;
          return;
        }
      } on MissingPluginException {
        _nativeSfxAvailable = false;
      } on PlatformException {
        _nativeSfxAvailable = false;
      }
    }

    await Future.wait(
      AppSounds.homeAll.map(_preparePoolForAsset),
    );
  }

  Future<void> _preparePoolForAsset(String soundAsset) async {
    if (_isDisposed || _pools.containsKey(soundAsset)) return;

    final players = <AudioPlayer>[];
    for (int i = 0; i < voicesPerSound; i++) {
      final player = AudioPlayer();
      // SoundPool SFX players do not report position; disable the per-frame
      // getCurrentPosition ticker so rapid hits never flood platform channels.
      player.positionUpdater = null;
      try {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setAudioContext(_audioContext);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(soundAsset));
        players.add(player);
      } catch (_) {
        await player.dispose();
      }
    }

    if (_isDisposed) {
      for (final player in players) {
        await player.dispose();
      }
      return;
    }

    if (players.isNotEmpty) {
      _pools[soundAsset] = players;
      _nextIndex[soundAsset] = 0;
    }
  }

  @override
  Future<void> play(String soundAsset, {double volume = 1.0}) async {
    if (_isDisposed) return;

    final resolvedVolume = volume.clamp(0.0, 1.0);

    if (_sfxChannel != null && _nativeSfxAvailable != false) {
      try {
        final played = await _sfxChannel.invokeMethod<bool>('play', {
          'asset': soundAsset,
          'volume': resolvedVolume,
        });
        if (played == true) {
          _nativeSfxAvailable = true;
          return;
        }
      } on MissingPluginException {
        _nativeSfxAvailable = false;
      } on PlatformException {
        // Fall back to audioplayers pool on transient native errors.
      }
    }

    var players = _pools[soundAsset];
    if (players == null || players.isEmpty) {
      await _preparePoolForAsset(soundAsset);
      players = _pools[soundAsset];
      if (players == null || players.isEmpty) return;
    }

    final index = _nextIndex[soundAsset] ?? 0;
    _nextIndex[soundAsset] = (index + 1) % players.length;
    final player = players[index];

    try {
      await player.stop();
      if (_lastPoolVolumes[player] != resolvedVolume) {
        await player.setVolume(resolvedVolume);
        _lastPoolVolumes[player] = resolvedVolume;
      }
      await player.resume();
    } catch (_) {
      try {
        await player.play(
          AssetSource(soundAsset),
          mode: PlayerMode.lowLatency,
          volume: resolvedVolume,
        );
        _lastPoolVolumes[player] = resolvedVolume;
      } catch (_) {
        // Ignore transient audio playback failures on unsupported environments.
      }
    }
  }

  @override
  Future<void> startBackground(
    String soundAsset, {
    double volume = 0.55,
  }) async {
    if (_isDisposed) return;
    try {
      _bgPlayer ??= AudioPlayer();
      await _bgPlayer!.setPlayerMode(PlayerMode.mediaPlayer);
      await _bgPlayer!.setAudioContext(_audioContext);
      await _bgPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgPlayer!.setVolume(volume.clamp(0.0, 1.0));

      if (_activeBgAsset != soundAsset) {
        await _bgPlayer!.stop();
        await _bgPlayer!.play(AssetSource(soundAsset));
        _activeBgAsset = soundAsset;
      } else {
        await _bgPlayer!.resume();
      }
    } catch (e, stack) {
      unawaited(
        FirebaseTelemetryService.instance.recordError(
          e,
          stack,
          reason: 'Audio startBackground failed ($soundAsset)',
        ),
      );
    }
  }

  @override
  Future<void> setBackgroundVolume(double volume) async {
    if (_isDisposed || _bgPlayer == null) return;
    try {
      await _bgPlayer!.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {
      // Ignore transient volume change error.
    }
  }

  @override
  Future<void> stopBackground() async {
    if (_isDisposed || _bgPlayer == null) return;
    try {
      _activeBgAsset = null;
      await _bgPlayer!.stop();
    } catch (_) {
      // Ignore transient stop error.
    }
  }

  @override
  Future<void> playFile(
    String filePath, {
    double volume = 1.0,
    VoidCallback? onComplete,
  }) async {
    if (_isDisposed) return;
    _recordingPlayer ??= AudioPlayer();
    await _recordingCompleteSub?.cancel();
    _recordingCompleteSub = _recordingPlayer!.onPlayerComplete.listen((_) {
      onComplete?.call();
    });

    await _recordingPlayer!.setPlayerMode(PlayerMode.mediaPlayer);
    await _recordingPlayer!.setAudioContext(_audioContext);
    await _recordingPlayer!.setReleaseMode(ReleaseMode.stop);
    await _recordingPlayer!.stop();
    await _recordingPlayer!.setVolume(volume.clamp(0.0, 1.0));
    await _recordingPlayer!.play(DeviceFileSource(filePath));
  }

  @override
  Future<void> pauseFile() async {
    if (_isDisposed || _recordingPlayer == null) return;
    try {
      await _recordingPlayer!.pause();
    } catch (_) {
      // Ignore pause failure.
    }
  }

  @override
  Future<void> stopFile() async {
    if (_isDisposed || _recordingPlayer == null) return;
    try {
      await _recordingPlayer!.stop();
    } catch (_) {
      // Ignore stop failure.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _recordingCompleteSub?.cancel();
    _recordingCompleteSub = null;

    final allPlayers = <AudioPlayer>[
      ..._pools.values.expand((list) => list),
      ?_bgPlayer,
      ?_recordingPlayer,
    ];
    _pools.clear();
    _nextIndex.clear();
    _lastPoolVolumes.clear();
    _bgPlayer = null;
    _recordingPlayer = null;
    _activeBgAsset = null;

    await Future.wait(allPlayers.map((player) => player.dispose()));
  }
}
