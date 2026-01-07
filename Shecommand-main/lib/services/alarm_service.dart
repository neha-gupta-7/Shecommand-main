import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

class AlarmService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> initAudio() async {
    try {
      // Load the alarm sound from assets
      await _player.setAsset('assets/audio/siren.mp3');
      // Set volume to maximum and enable looping
      await _player.setVolume(1.0);
      await _player.setLoopMode(LoopMode.one);
    } catch (e) {
      debugPrint('Error initializing audio: $e');
    }
  }

  Future<void> playAlarm() async {
    try {
      await _player.play();
      _isPlaying = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error playing alarm: $e');
    }
  }

  Future<void> stopAlarm() async {
    try {
      await _player.stop();
      _isPlaying = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping alarm: $e');
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}