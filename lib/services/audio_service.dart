import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart';

enum AmbientSound { none, rain, forest, whiteNoise }

class AudioService extends ChangeNotifier {
  static final AudioService _instance = AudioService._();
  factory AudioService() => _instance;
  AudioService._();

  final AudioPlayer _player = AudioPlayer();
  AmbientSound _currentSound = AmbientSound.none;
  bool _isPlaying = false;

  AmbientSound get currentSound => _currentSound;
  bool get isPlaying => _isPlaying;

  static const Map<AmbientSound, String> _soundUrls = {
    AmbientSound.rain:
        'https://cdn.pixabay.com/audio/2022/10/30/audio_84a1c4f6de.mp3',
    AmbientSound.forest:
        'https://cdn.pixabay.com/audio/2022/03/15/audio_b21468f874.mp3',
    AmbientSound.whiteNoise:
        'https://cdn.pixabay.com/audio/2023/10/07/audio_4986041f58.mp3',
  };

  static String getSoundName(AmbientSound sound) {
    switch (sound) {
      case AmbientSound.none:
        return 'None';
      case AmbientSound.rain:
        return 'Rain';
      case AmbientSound.forest:
        return 'Forest';
      case AmbientSound.whiteNoise:
        return 'White Noise';
    }
  }

  Future<void> play(AmbientSound sound) async {
    if (sound == AmbientSound.none) {
      await stop();
      return;
    }

    try {
      _currentSound = sound;
      final url = _soundUrls[sound]!;
      await _player.setUrl(url);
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
