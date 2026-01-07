import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:just_audio/just_audio.dart';

class AlertService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  // Send SOS alert
  Future<DocumentReference> sendSOS({
    required double latitude,
    required double longitude,
    String? message,
  }) async {
    User? user = FirebaseAuth.instance.currentUser;
    return await _firestore.collection('sos_alerts').add({
      'userId': user?.uid,
      'location': GeoPoint(latitude, longitude),
      'timestamp': FieldValue.serverTimestamp(),
      'message': message,
      'status': 'active',
      'respondedBy': null,
    });
  }

  // Get active SOS alerts
  Stream<QuerySnapshot> getActiveSOS() {
    return _firestore
        .collection('sos_alerts')
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  // Update SOS alert status
  Future<void> updateSOSStatus(String alertId, String status) async {
    await _firestore.collection('sos_alerts').doc(alertId).update({
      'status': status,
    });
  }

  // Play alarm sound
  Future<void> playAlarm() async {
    if (!_isPlaying) {
      await _player.setAsset('assets/audio/siren.mp3');
      await _player.setLoopMode(LoopMode.one);
      await _player.play();
      _isPlaying = true;
    }
  }

  // Stop alarm sound
  Future<void> stopAlarm() async {
    if (_isPlaying) {
      await _player.stop();
      _isPlaying = false;
    }
  }

  // Get alert status
  bool get isAlarmPlaying => _isPlaying;

  // Dispose audio player
  void dispose() {
    _player.dispose();
  }
}