import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/geofence_service.dart';
import 'auth_provider.dart';

final geofenceServiceProvider = Provider<GeofenceService>((ref) {
  final service = GeofenceService();
  ref.onDispose(service.stopMonitoring);
  return service;
});

final geofenceAutoStartProvider = Provider<void>((ref) {
  ref.listen<AuthState>(authProvider, (previous, next) {
    final geofenceService = ref.read(geofenceServiceProvider);
    if (next.status == AuthStatus.authenticated &&
        next.user?.isCEO != true &&
        next.user != null) {
      geofenceService.startMonitoring(next.user!.id).catchError((error) {
        debugPrint('Geofence auto-start failed: $error');
      });
    } else {
      geofenceService.stopMonitoring();
    }
  });
  return null;
});
