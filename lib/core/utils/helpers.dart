import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import '../config/app_config.dart';

class Helpers {
  Helpers._();

  static String _normalizePhoneNumber(String phone) {
    final raw = phone.trim();
    if (raw.isEmpty) return '';

    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';

    if (digits.startsWith('0') && digits.length == 10) {
      return '20${digits.substring(1)}';
    }

    if (digits.startsWith('00')) {
      return digits.substring(2);
    }

    if (digits.startsWith('+')) {
      return digits.substring(1);
    }

    return digits;
  }

  static Future<void> makePhoneCall(String phoneNumber) async {
    final normalizedPhone = _normalizePhoneNumber(phoneNumber);
    if (normalizedPhone.isEmpty) return;

    final uri = Uri.parse('tel:$normalizedPhone');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      final fallbackUri = Uri.parse('tel:+$normalizedPhone');
      await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> openWhatsApp(String phone, [String message = '']) async {
    final normalizedPhone = _normalizePhoneNumber(phone);
    if (normalizedPhone.isEmpty) return;

    final query =
        message.isEmpty ? '' : '?text=${Uri.encodeComponent(message)}';
    final uri = Uri.parse('https://wa.me/$normalizedPhone$query');
    final webUri = Uri.parse(
      'https://web.whatsapp.com/send?phone=$normalizedPhone${message.isEmpty ? '' : '&text=${Uri.encodeComponent(message)}'}',
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  static bool _isLaunchableUrl(String input) {
    final trimmed = input.trim();
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https' ||
            uri.scheme == 'geo' ||
            uri.scheme == 'comgooglemaps');
  }

  static Future<void> openGoogleMaps(String query) async {
    final trimmedQuery = query.trim();
    final webSearchUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(trimmedQuery)}');

    if (_isLaunchableUrl(trimmedQuery)) {
      final uri = Uri.parse(trimmedQuery);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    final androidGeoUri = Uri.parse(
      'geo:0,0?q=${Uri.encodeComponent(trimmedQuery)}',
    );
    final iosUri =
        Uri.parse('comgooglemaps://?q=${Uri.encodeComponent(trimmedQuery)}');

    try {
      if (Platform.isAndroid) {
        if (await canLaunchUrl(androidGeoUri)) {
          await launchUrl(androidGeoUri, mode: LaunchMode.externalApplication);
        } else if (await canLaunchUrl(iosUri)) {
          await launchUrl(iosUri, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(webSearchUri, mode: LaunchMode.externalApplication);
        }
      } else if (Platform.isIOS) {
        if (await canLaunchUrl(iosUri)) {
          await launchUrl(iosUri, mode: LaunchMode.externalApplication);
        } else if (await canLaunchUrl(androidGeoUri)) {
          await launchUrl(androidGeoUri, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(webSearchUri, mode: LaunchMode.externalApplication);
        }
      } else {
        await launchUrl(webSearchUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      await launchUrl(webSearchUri, mode: LaunchMode.externalApplication);
    }
  }

  static double calculateDistance(
      double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  static bool isWithinCompanyRadius(double lat, double lng) {
    final distance = Geolocator.distanceBetween(
      lat,
      lng,
      AppConfig.companyLatitude,
      AppConfig.companyLongitude,
    );
    return distance <= AppConfig.geofenceRadiusMeters;
  }
}
