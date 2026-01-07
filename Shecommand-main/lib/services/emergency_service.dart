import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class EmergencyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get emergency contacts for a user
  Future<List<Map<String, dynamic>>> getEmergencyContacts(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (!doc.exists) return [];
    
    final data = doc.data();
    if (data == null || !data.containsKey('emergencyContacts')) return [];
    
    return List<Map<String, dynamic>>.from(data['emergencyContacts']);
  }

  // Make emergency call
  Future<void> makeEmergencyCall(String phoneNumber) async {
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  // Call police
  Future<void> callPolice() async {
    await makeEmergencyCall('100'); // Police emergency number in India
  }

  // Send emergency SMS with location
  Future<void> sendEmergencySMS(String phoneNumber, Position location) async {
    final message = 'EMERGENCY: I need help! My location: '
        'https://www.google.com/maps?q=${location.latitude},${location.longitude}';
    
    final Uri url = Uri.parse('sms:$phoneNumber?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  // Send SMS to all emergency contacts
  Future<void> notifyAllEmergencyContacts(
    String userId,
    Position location,
  ) async {
    final contacts = await getEmergencyContacts(userId);
    for (final contact in contacts) {
      await sendEmergencySMS(contact['phone'], location);
    }
  }

  // Log emergency event
  Future<void> logEmergencyEvent({
    required String userId,
    required Position location,
    required String type,
    String? details,
  }) async {
    await _firestore.collection('emergency_events').add({
      'userId': userId,
      'location': GeoPoint(location.latitude, location.longitude),
      'type': type,
      'details': details,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}