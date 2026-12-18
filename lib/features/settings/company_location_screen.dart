import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/company_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';

class CompanyLocationScreen extends ConsumerStatefulWidget {
  const CompanyLocationScreen({super.key});

  @override
  ConsumerState<CompanyLocationScreen> createState() =>
      _CompanyLocationScreenState();
}

class _CompanyLocationScreenState extends ConsumerState<CompanyLocationScreen> {
  bool _isSaving = false;

  Future<void> _useCurrentLocation() async {
    setState(() => _isSaving = true);
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      await ref
          .read(companyControllerProvider)
          .setCompanyLocation(pos.latitude, pos.longitude);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Company location saved'.tr)));
      }
    } on FirebaseException catch (e) {
      final message = e.code == 'permission-denied'
          ? 'Permission denied. Please sign in as a CEO and try again.'
          : 'Error: ${e.message ?? e.code}';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'.tr),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final user = ref.watch(authProvider).user;
    if (user == null || !user.isCEO) {
      return Scaffold(
        appBar: AppBar(title: Text('Company Location'.tr)),
        body: Center(child: Text('Access denied'.tr)),
      );
    }

    final cfg = ref.watch(companyConfigProvider);

    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(title: Text('Company Location'.tr)),
      body: cfg.when(
        data: (data) {
          final lat = data?['latitude'] as num?;
          final lng = data?['longitude'] as num?;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current saved company location'.tr,
                    style: TextStyle(color: AppColors.gray400)),
                const SizedBox(height: 8),
                Text(lat != null && lng != null ? '$lat, $lng' : 'Not set',
                    style: TextStyle(color: AppColors.white, fontSize: 16)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _useCurrentLocation,
                  icon: const Icon(Icons.my_location),
                  label: Text(
                      (_isSaving ? 'Saving...' : 'Use Current Location').tr),
                ),
                const SizedBox(height: 8),
                Text(
                    'Note: Employees will use this location for geofenced attendance.'
                        .tr,
                    style: TextStyle(color: AppColors.gray400)),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e'.tr)),
      ),
    );
  }
}
