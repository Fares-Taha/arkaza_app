import 'dart:async';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/attendance_model.dart';
import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../constants/app_constants.dart';

class GeofenceService {
  final FirebaseFirestore _firestore;
  StreamSubscription<Position>? _positionStream;
  double? _companyLatitude;
  double? _companyLongitude;

  GeofenceService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  bool _isInsideGeofence = false;
  String? _currentAttendanceId;
  String? _currentEmployeeId;

  Future<void> startMonitoring(String employeeId) async {
    _currentEmployeeId = employeeId;
    await _requestPermissions();
    await _loadCompanyLocation();

    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      _handlePositionChange(position);
    });

    // Check current position immediately
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _handlePositionChange(position);
    } catch (e) {
      debugPrint('Error getting current position: $e');
    }
  }

  void _handlePositionChange(Position position) async {
    if (_currentEmployeeId == null) return;
    if (_companyLatitude == null || _companyLongitude == null) {
      await _loadCompanyLocation();
    }

    if (_companyLatitude == null || _companyLongitude == null) {
      return;
    }

    final lat = _companyLatitude!;
    final lng = _companyLongitude!;
    final distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      lat,
      lng,
    );

    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    if (distance <= AppConfig.geofenceRadiusMeters) {
      if (!_isInsideGeofence) {
        _isInsideGeofence = true;
        await _recordArrival(
          _currentEmployeeId!,
          position,
          now,
          today,
        );
      }
    } else {
      if (_isInsideGeofence) {
        _isInsideGeofence = false;
        await _recordDeparture(
          _currentEmployeeId!,
          now,
          today,
        );
      }
    }
  }

  Future<void> _loadCompanyLocation() async {
    try {
      final doc = await _firestore
          .collection(FirebaseConfig.companyConfigCollection)
          .doc(FirebaseConfig.companyConfigDoc)
          .get();
      if (doc.exists) {
        final data = doc.data();
        if (data is Map<String, dynamic>) {
          _companyLatitude = (data['latitude'] as num?)?.toDouble();
          _companyLongitude = (data['longitude'] as num?)?.toDouble();
        }
      }
    } catch (e) {
      debugPrint('Could not load company location: $e');
    }
  }

  Future<void> _recordArrival(
    String employeeId,
    Position position,
    DateTime arrivalTime,
    String date,
  ) async {
    // Check if attendance already exists for today
    final existing = await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .where('employeeId', isEqualTo: employeeId)
        .where('date', isEqualTo: date)
        .get();

    if (existing.docs.isEmpty) {
      // Try to resolve employee name to denormalize into attendance record
      String? employeeName;
      try {
        final userDoc =
            await _firestore.collection('users').doc(employeeId).get();
        if (userDoc.exists) {
          final data = userDoc.data();
          if (data is Map<String, dynamic>) {
            employeeName = data['name'] as String?;
          }
        }
      } catch (_) {}

      final attendance = AttendanceModel(
        id: '',
        employeeId: employeeId,
        employeeName: employeeName,
        arrivalTime: arrivalTime,
        leaveTime: null,
        status: AppConstants.attendancePresent,
        location: GeoPoint(position.latitude, position.longitude),
        date: date,
      );

      final docRef = await _firestore
          .collection(FirebaseConfig.attendanceCollection)
          .add(attendance.toJson());

      _currentAttendanceId = docRef.id;

      await docRef.update({'id': docRef.id});
    } else {
      _currentAttendanceId = existing.docs.first.id;
    }
  }

  Future<void> _recordDeparture(
    String employeeId,
    DateTime leaveTime,
    String date,
  ) async {
    if (_currentAttendanceId == null) {
      final existing = await _firestore
          .collection(FirebaseConfig.attendanceCollection)
          .where('employeeId', isEqualTo: employeeId)
          .where('date', isEqualTo: date)
          .get();

      if (existing.docs.isNotEmpty) {
        _currentAttendanceId = existing.docs.first.id;
      }
    }

    if (_currentAttendanceId != null) {
      await _firestore
          .collection(FirebaseConfig.attendanceCollection)
          .doc(_currentAttendanceId)
          .update({
        'leaveTime': leaveTime.toIso8601String(),
      });
    }
  }

  Future<void> _requestPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied.');
      }
    }

    if (permission == LocationPermission.whileInUse) {
      if (Platform.isAndroid || Platform.isIOS) {
        final status = await Permission.locationAlways.request();
        if (status.isGranted) {
          permission = await Geolocator.checkPermission();
        } else {
          debugPrint(
              'Background location permission not granted. Attendance will still work while the app is foreground.');
        }
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied.');
    }

    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      throw Exception(
          'Location permissions are not sufficient for attendance tracking.');
    }
  }

  Future<double> getDistanceFromCompany() async {
    if (_companyLatitude == null || _companyLongitude == null) {
      await _loadCompanyLocation();
    }
    if (_companyLatitude == null || _companyLongitude == null) {
      throw Exception('Company location is not configured.');
    }
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    return Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      _companyLatitude!,
      _companyLongitude!,
    );
  }

  void stopMonitoring() {
    _positionStream?.cancel();
    _positionStream = null;
    _isInsideGeofence = false;
    _currentAttendanceId = null;
  }
}
