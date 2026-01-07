import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart' as latlng;
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../navigation.dart';

class SafetyZonesMap extends StatefulWidget {
  const SafetyZonesMap({super.key});

  @override
  State<SafetyZonesMap> createState() => _SafetyZonesMapState();
}

class _SafetyZonesMapState extends State<SafetyZonesMap> {
  final fm.MapController _mapController = fm.MapController();
  final List<fm.Marker> _markers = [];
  bool _isLoading = false;
  String? _errorMessage;
  Position? _currentPosition;

  static final latlng.LatLng _defaultCenter = latlng.LatLng(19.0760, 72.8777);
  static const double _defaultZoom = 14.0;

  // Calculate distance from current location to a point
  double _calculateDistance(double lat, double lng) {
    if (_currentPosition == null) return 0;
    return Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      lat,
      lng,
    ) / 1000; // Convert to kilometers
  }

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location services are disabled';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Location permission denied';
      }
      if (permission == LocationPermission.deniedForever) throw 'Location permissions are permanently denied';
      // Permissions ok — populate markers for Mumbai and center on user
      _addSampleMarkers();
      _getCurrentLocation();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Dataset of Mumbai areas with safety status (based on recent analysis)
  final List<Map<String, dynamic>> _mumbaiCases = [
    // Unsafe areas (red markers)
    {
      'lat': 19.17,
      'lng': 72.95,
      'type': 'unsafe',
      'title': 'Mulund Area - Exercise Caution',
    },
    {
      'lat': 19.12,
      'lng': 72.85,
      'type': 'unsafe',
      'title': 'Andheri Area - Recent Incidents',
    },
    // Unsure/Moderate Risk (orange marker)
    {
      'lat': 19.08,
      'lng': 72.95,
      'type': 'unsure',
      'title': 'Navi Mumbai (Vashi) - Limited Data',
    },
    // Safe areas (green markers)
    {
      'lat': 19.05,
      'lng': 72.85,
      'type': 'safe',
      'title': 'Bandra Area - Safe Zone',
    },
    {
      'lat': 18.90,
      'lng': 72.82,
      'type': 'safe',
      'title': 'Colaba Area - Safe Zone',
    },
  ];

  void _addSampleMarkers() {
    if (!mounted) return;
    // Convert cases to flutter_map markers with color-coded icons
    final List<fm.Marker> items = _mumbaiCases.map((caseItem) {
      final lat = caseItem['lat'] as double;
      final lng = caseItem['lng'] as double;
      final type = caseItem['type'] as String;
      final title = caseItem['title'] as String;

      Icon icon;
      switch (type) {
        case 'safe':
          icon = const Icon(Icons.check_circle, color: Colors.green, size: 32);
          break;
        case 'unsure':
          icon = const Icon(Icons.help, color: Colors.orange, size: 32);
          break;
        case 'unsafe':
        default:
          icon = const Icon(Icons.error, color: Colors.red, size: 32);
          break;
      }

      return fm.Marker(
        key: ValueKey(title),
        point: latlng.LatLng(lat, lng),
        width: 48,
        height: 48,
        child: Tooltip(message: title, child: icon),
      );
    }).toList();

    setState(() {
      // Keep only the current location marker (if present), remove other sample markers
      _markers.removeWhere((m) => m.key != const ValueKey('current_location'));
      _markers.addAll(items);
    });
  }

  Widget _buildSafetyChart() {
    // Filter only unsafe zones
    final unsafeZones = _mumbaiCases.where((zone) => zone['type'] == 'unsafe').toList();
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Unsafe Zones Distance',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ...unsafeZones.map((zone) {
            final distance = _currentPosition != null
                ? _calculateDistance(zone['lat'], zone['lng'])
                : null;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${zone['title']}: ${distance?.toStringAsFixed(1) ?? '--'} km',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _checkLocationPermission, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: fm.FlutterMap(
              mapController: _mapController,
              options: fm.MapOptions(
                initialCenter: _defaultCenter,
                initialZoom: _defaultZoom,
                onTap: (_, __) {},
              ),
              children: [
                fm.TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: 'com.example.shecom',
                ),
                fm.MarkerLayer(markers: _markers),
              ],
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: const Color.fromRGBO(0, 0, 0, 0.3),
            child: const Center(
              child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
            ),
          ),
        // In-map back button (keeps navigation consistent even if parent app bar isn't shown)
        Positioned(
          top: 16,
          left: 16,
          child: SafeArea(
            child: Material(
              color: Colors.black45,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  context.read<AppNavigationProvider>().goBack();
                },
              ),
            ),
          ),
        ),
        // Safety Chart showing distances to unsafe zones
        Positioned(
          left: 16,
          bottom: 16,
          child: _buildSafetyChart(),
        ),
      ],
    );
  }


  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;

      final userPoint = latlng.LatLng(pos.latitude, pos.longitude);
      setState(() {
        // add/replace current location marker
        _markers.removeWhere((m) => m.key == const ValueKey('current_location'));
        _markers.add(
          fm.Marker(
            key: const ValueKey('current_location'),
            point: userPoint,
            width: 48,
            height: 48,
            child: const Icon(Icons.my_location, color: Colors.blue, size: 32),
          ),
        );
      });

      _mapController.move(userPoint, _defaultZoom);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error getting location: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  

  @override
  void dispose() {
    // MapController doesn't need explicit dispose, but keep for symmetry
    super.dispose();
  }
}
