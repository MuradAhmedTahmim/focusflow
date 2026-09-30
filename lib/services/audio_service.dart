import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';

enum AmbientSound { none, rain, ocean, whiteNoise, brownNoise }

class AudioService extends ChangeNotifier {
  static final AudioService _instance = AudioService._();
  factory AudioService() => _instance;
  AudioService._();

  final AudioPlayer _player = AudioPlayer();
  AmbientSound _currentSound = AmbientSound.none;
  bool _isPlaying = false;

  AmbientSound get currentSound => _currentSound;
  bool get isPlaying => _isPlaying;

  // Bundled, royalty-free loops (synthesized for FocusFlow), so sounds work
  // offline and never depend on a third-party CDN.
  static const Map<AmbientSound, String> _soundAssets = {
    AmbientSound.rain: 'assets/sounds/rain.ogg',
    AmbientSound.ocean: 'assets/sounds/ocean.ogg',
    AmbientSound.whiteNoise: 'assets/sounds/white_noise.ogg',
    AmbientSound.brownNoise: 'assets/sounds/brown_noise.ogg',
  };

  static String getSoundName(AmbientSound sound) {
    switch (sound) {
      case AmbientSound.none:
        return 'None';
      case AmbientSound.rain:
        return 'Rain';
      case AmbientSound.ocean:
        return 'Ocean Waves';
      case AmbientSound.whiteNoise:
        return 'White Noise';
      case AmbientSound.brownNoise:
        return 'Brown Noise';
    }
  }

  Future<void> play(AmbientSound sound) async {
    if (sound == AmbientSound.none) {
      await stop();
      return;
    }

    try {
      _currentSound = sound;
      await _player.setAsset(_soundAssets[sound]!);
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(0.5);
      await _player.play();
      _isPlaying = true;
    } catch (e) {
      debugPrint('AudioService error: $e');
      _isPlaying = false;
    }
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    _currentSound = AmbientSound.none;
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> pause() async {
    await _player.pause();
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> resume() async {
    if (_currentSound != AmbientSound.none) {
      await _player.play();
      _isPlaying = true;
      notifyListeners();
    }
  }

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
