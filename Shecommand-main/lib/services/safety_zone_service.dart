import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class SafetyZoneService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'safety_zones';

  // Add a new safety zone
  Future<DocumentReference> addSafetyZone({
    required double latitude,
    required double longitude,
    required String type,
    required String title,
    String? description,
    String? reportedBy,
  }) async {
    return await _firestore.collection(_collection).add({
      'location': GeoPoint(latitude, longitude),
      'type': type,
      'title': title,
      'description': description,
      'reportedBy': reportedBy,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // Get all safety zones
  Stream<QuerySnapshot> getSafetyZones() {
    return _firestore.collection(_collection).snapshots();
  }

  // Get safety zones by type (safe, unsafe, unsure)
  Stream<QuerySnapshot> getSafetyZonesByType(String type) {
    return _firestore
        .collection(_collection)
        .where('type', isEqualTo: type)
        .snapshots();
  }

  // Get nearby safety zones within radius (in kilometers)
  Future<List<DocumentSnapshot>> getNearbySafetyZones(
    Position currentLocation,
    double radiusInKm,
  ) async {
    // First get all zones
    QuerySnapshot snapshot = await _firestore.collection(_collection).get();
    
    // Filter zones within radius
    return snapshot.docs.where((doc) {
      GeoPoint location = doc['location'];
      double distance = Geolocator.distanceBetween(
        currentLocation.latitude,
        currentLocation.longitude,
        location.latitude,
        location.longitude,
      );
      // Convert distance to kilometers and compare
      return (distance / 1000) <= radiusInKm;
    }).toList();
  }

  // Update a safety zone
  Future<void> updateSafetyZone(
    String docId, {
    String? type,
    String? title,
    String? description,
  }) async {
    Map<String, dynamic> updateData = {};
    if (type != null) updateData['type'] = type;
    if (title != null) updateData['title'] = title;
    if (description != null) updateData['description'] = description;

    await _firestore
        .collection(_collection)
        .doc(docId)
        .update(updateData);
  }

  // Delete a safety zone
  Future<void> deleteSafetyZone(String docId) async {
    await _firestore.collection(_collection).doc(docId).delete();
  }

  // Report an incident
  Future<DocumentReference> reportIncident({
    required double latitude,
    required double longitude,
    required String description,
    required String reportedBy,
    String? emergencyType,
  }) async {
    return await _firestore.collection('incidents').add({
      'location': GeoPoint(latitude, longitude),
      'description': description,
      'reportedBy': reportedBy,
      'emergencyType': emergencyType,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'active',
    });
  }

  // Get active incidents
  Stream<QuerySnapshot> getActiveIncidents() {
    return _firestore
        .collection('incidents')
        .where('status', isEqualTo: 'active')
        .snapshots();
  }
}