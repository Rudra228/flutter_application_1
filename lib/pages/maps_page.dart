import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LocationData? _currentLocation;
  final Location _location = Location();
  final MapController _mapController = MapController();
  StreamSubscription<LocationData?>? _locationSub;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _currentUserId;
  List<String> _currentUserFollowing = [];
  Map<String, LatLng> _mutualUserLocations = {}; // userId -> LatLng
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _meSub;

  // Example fallback friends
  final List<Map<String, dynamic>> closeFriends = [
    {"name": "Alice", "location": LatLng(20.355, 85.819)},
    {"name": "Bob", "location": LatLng(20.360, 85.822)},
  ];

  @override
  void initState() {
    super.initState();
    _initMapLogic();
  }

  Future<void> _initMapLogic() async {
    _currentUserId = _auth.currentUser?.uid;
    await _ensurePermissions();
    if (_currentUserId != null) {
      _listenToMyProfile();
      _listenToUsers();
    }
    _startLocationStream();
  }

  Future<void> _ensurePermissions() async {
    var status = await Permission.locationWhenInUse.status;
    if (status.isDenied) {
      status = await Permission.locationWhenInUse.request();
    }
    if (status.isPermanentlyDenied) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Location permission required'),
            content: const Text('Please enable location permission in app settings to use maps.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
              TextButton(onPressed: () { openAppSettings(); Navigator.pop(ctx); }, child: const Text('Open settings')),
            ],
          ),
        );
      }
    }
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
    }
  }

  void _startLocationStream() {
    // Listen to location updates and update Firestore with last location
    _locationSub = _location.onLocationChanged.handleError((e) {
      debugPrint('Location error: $e');
    }).listen((locationData) async {
      // Validate location data
      if (locationData.latitude == null || locationData.longitude == null) {
        debugPrint('Invalid location data received');
        return;
      }

      setState(() => _currentLocation = locationData);

      final latLng = LatLng(locationData.latitude!, locationData.longitude!);
      try {
        // Move map to current location (don't animate too often)
        _mapController.move(latLng, _mapController.zoom);
      } catch (e) {
        debugPrint('Error moving map: $e');
      }

      // Update my last location in Firestore if authenticated
      if (_currentUserId != null) {
        await _firestore.collection('users').doc(_currentUserId).set({
          'lastLocation': {
            'lat': locationData.latitude,
            'lng': locationData.longitude,
            'updatedAt': FieldValue.serverTimestamp(),
          }
        }, SetOptions(merge: true));
      }
    });
  }

  void _listenToMyProfile() {
    if (_currentUserId == null) return;
    _meSub = _firestore.collection('users').doc(_currentUserId).snapshots().listen((doc) {
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;
      setState(() {
        _currentUserFollowing = List<String>.from(data['following'] ?? []);
      });
    });
  }

  void _listenToUsers() {
    // Listen to all users and update mutual-follow locations
    _usersSub = _firestore.collection('users').snapshots().listen((snap) {
      final Map<String, LatLng> mutuals = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        final uid = doc.id;
        if (uid == _currentUserId) continue;
        final following = List<String>.from(data['following'] ?? []);
        final lastLoc = data['lastLocation'];
        final bool iFollowThem = _currentUserFollowing.contains(uid);
        final bool theyFollowMe = following.contains(_currentUserId);
        if (iFollowThem && theyFollowMe && lastLoc is Map) {
          final lat = (lastLoc['lat'] as num?)?.toDouble();
          final lng = (lastLoc['lng'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            mutuals[uid] = LatLng(lat, lng);
          }
        }
      }
      setState(() {
        _mutualUserLocations = mutuals;
      });
    });
  }

  bool _isWithin400Meters(LatLng user, LatLng friend) {
    final Distance distance = const Distance();
    double meters = distance(user, friend);
    return meters <= 400;
  }

  @override
  Widget build(BuildContext context) {
    if (_currentLocation == null || 
        _currentLocation!.latitude == null || 
        _currentLocation!.longitude == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('K-Connect'),
          backgroundColor: Colors.purple,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Waiting for location...'),
            ],
          ),
        ),
      );
    }

    LatLng userLatLng = LatLng(
      _currentLocation!.latitude!,
      _currentLocation!.longitude!,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('K-Connect'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: FlutterMap(
        options: MapOptions(
          center: userLatLng,
          zoom: 16,
        ),
        children: [
          TileLayer(
            urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
            subdomains: const ['a', 'b', 'c'],
          ),
          MarkerLayer(
            markers: [
              // User Marker
              Marker(
                point: userLatLng,
                width: 60,
                height: 60,
                builder: (ctx) => const Icon(Icons.person_pin_circle,
                    color: Colors.blue, size: 40),
              ),
              // Mutual-follow user markers
              ..._mutualUserLocations.entries.map((e) => Marker(
                    point: e.value,
                    width: 52,
                    height: 52,
                    builder: (ctx) => const Icon(Icons.person, color: Colors.green, size: 32),
                  )),
              // Show friends only if within 400m
              ...closeFriends
                  .where((friend) =>
                      _isWithin400Meters(userLatLng, friend["location"]))
                  .map(
                    (friend) => Marker(
                      point: friend["location"],
                      width: 60,
                      height: 60,
                      builder: (ctx) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on,
                              color: Colors.red, size: 40),
                          Text(friend["name"],
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black)),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_currentLocation != null) {
            final latLng = LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!);
            _mapController.move(latLng, 16.0);
          }
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    _usersSub?.cancel();
    _meSub?.cancel();
    super.dispose();
  }
}
