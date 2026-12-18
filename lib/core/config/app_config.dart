class AppConfig {
  static const String appName = 'Arkaza Real Estate';
  static const String appVersion = '1.0.0';
  static const String companyName = 'Arkaza';

  // Geofence
  static const double companyLatitude =
      25.2048; // Default fallback only; actual location should be set by the CEO
  static const double companyLongitude =
      55.2708; // Default fallback only; actual location should be set by the CEO
  static const double geofenceRadiusMeters = 100.0; // 100 meters radius

  // Google Maps
  static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  // Pagination
  static const int pageSize = 20;

  // Timeouts
  static const Duration networkTimeout = Duration(seconds: 30);
}
