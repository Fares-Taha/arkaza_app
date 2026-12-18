import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/company_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../models/attendance_model.dart';
import '../../widgets/app_button.dart';
import '../../widgets/empty_state.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  bool _isChecking = false;
  AttendanceModel? _todayRecord;
  double _distanceFromCompany = -1;
  double? _companyLatitude;
  double? _companyLongitude;

  bool get _hasCompanyLocation =>
      _companyLatitude != null && _companyLongitude != null;

  @override
  void initState() {
    super.initState();
    _loadTodayData();
  }

  Future<void> _computeDistance() async {
    if (!_hasCompanyLocation) return;

    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final lat = _companyLatitude!;
        final lng = _companyLongitude!;
        final distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          lat,
          lng,
        );
        if (mounted) setState(() => _distanceFromCompany = distance);
      }
    } catch (e) {
      // ignore — leave distance as-is
    }
  }

  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Location services are disabled. Please enable them in settings.'
                      .tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }

      permission = await Geolocator.checkPermission();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Location permission check failed: $e. Please clean and rebuild the application.'
                    .tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
          ),
        );
      }
      return false;
    }

    if (permission == LocationPermission.denied) {
      try {
        permission = await Geolocator.requestPermission();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Failed to request location permission: $e. Please clean and rebuild the application.'
                      .tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 6),
            ),
          );
        }
        return false;
      }

      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Location permissions are denied. Permissions are required to check in.'
                      .tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Location permissions are permanently denied. Please enable them in settings.'
                    .tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }

    return true;
  }

  Future<void> _loadCompanyLocationSettings() async {
    try {
      final config =
          await ref.read(companyControllerProvider).getCompanyConfig();
      if (!mounted) return;
      setState(() {
        _companyLatitude = (config?['latitude'] as num?)?.toDouble();
        _companyLongitude = (config?['longitude'] as num?)?.toDouble();
      });
    } catch (_) {
      // ignore errors, keep existing values or fallback defaults
    }
  }

  Future<void> _loadTodayData() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;

    await _loadCompanyLocationSettings();

    // load company config (if any)
    final cfg = ref.read(companyConfigProvider);
    cfg.whenData((data) {
      if (data != null) {
        setState(() {
          _companyLatitude = (data['latitude'] as num?)?.toDouble();
          _companyLongitude = (data['longitude'] as num?)?.toDouble();
        });
        _computeDistance();
      } else {
        setState(() {
          _companyLatitude = null;
          _companyLongitude = null;
          _distanceFromCompany = -1;
        });
      }
    });

    final repo = ref.read(attendanceProvider.notifier);
    final today = await repo.getTodayAttendance(user.id);
    setState(() => _todayRecord = today);

    // Get distance
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        if (!_hasCompanyLocation) {
          setState(() => _distanceFromCompany = -1);
          return;
        }

        final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final lat = _companyLatitude!;
        final lng = _companyLongitude!;
        final distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          lat,
          lng,
        );
        setState(() => _distanceFromCompany = distance);
      }
    } catch (e) {
      // Location not available
    }
  }

  Future<void> _checkIn() async {
    final hasPermission = await _handleLocationPermission();
    if (!hasPermission) return;
    final user = ref.read(authProvider).user;
    if (user == null) return;

    // CEO cannot check in
    if (user.isCEO) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'CEOs cannot check in. Only employees can mark attendance.'.tr),
          backgroundColor: AppColors.error,
        ));
      }
      return;
    }

    await _loadCompanyLocationSettings();

    if (!_hasCompanyLocation) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Company location is not set. Please ask the CEO to save it first.'
                    .tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() => _isChecking = true);
    try {
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      final now = DateTime.now();
      final today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final lat = _companyLatitude!;
      final lng = _companyLongitude!;
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );

      if (distance > AppConfig.geofenceRadiusMeters) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('You are not within the company radius (100m)'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final attendance = AttendanceModel(
        id: '',
        employeeId: user.id,
        employeeName: user.name,
        arrivalTime: now,
        leaveTime: null,
        status: 'Present',
        location: GeoPoint(position.latitude, position.longitude),
        date: today,
      );

      final record =
          await ref.read(attendanceProvider.notifier).addAttendance(attendance);
      setState(() => _todayRecord = record);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checked in successfully'.tr),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _checkOut() async {
    if (_todayRecord == null) return;
    setState(() => _isChecking = true);
    try {
      await ref.read(attendanceProvider.notifier).markDeparture(
            _todayRecord!.id,
            DateTime.now(),
          );
      await _loadTodayData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checked out successfully'.tr),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final user = ref.watch(authProvider).user;
    // Watch company config and update stored company coords when it changes.
    final companyCfg = ref.watch(companyConfigProvider);
    companyCfg.when(
      data: (data) {
        if (data != null) {
          final lat = (data['latitude'] as num?)?.toDouble();
          final lng = (data['longitude'] as num?)?.toDouble();
          if (lat != null &&
              lng != null &&
              (lat != _companyLatitude || lng != _companyLongitude)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _companyLatitude = lat;
                  _companyLongitude = lng;
                });
                _computeDistance();
              }
            });
          }
        }
      },
      loading: () {},
      error: (_, __) {},
    );
    ref.listen(attendanceProvider, (_, __) => _loadTodayData());

    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(title: Text('Attendance'.tr)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Today's Status Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceDarkVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(
                    user?.isCEO == true
                        ? Icons.group
                        : (_todayRecord != null
                            ? Icons.check_circle
                            : Icons.access_time),
                    color: user?.isCEO == true
                        ? AppColors.accent
                        : (_todayRecord != null
                            ? AppColors.success
                            : AppColors.gray400),
                    size: 56,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.isCEO == true
                        ? 'Employees Attendance'
                        : (_todayRecord != null
                            ? 'Checked In'
                            : 'Not Checked In'),
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600),
                  ),
                  if (user?.isCEO != true) ...[
                    if (_todayRecord?.arrivalTime != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Arrival: ${Formatters.formatTime(_todayRecord!.arrivalTime!)}'
                            .tr,
                        style:
                            TextStyle(color: AppColors.gray400, fontSize: 14),
                      ),
                    ],
                    if (_todayRecord?.leaveTime != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Departure: ${Formatters.formatTime(_todayRecord!.leaveTime!)}'
                            .tr,
                        style:
                            TextStyle(color: AppColors.gray400, fontSize: 14),
                      ),
                    ],
                    if (_todayRecord?.workingHours != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Working: ${_todayRecord!.workingHoursString}'.tr,
                        style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Distance Indicator
            if (_distanceFromCompany >= 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _distanceFromCompany <= AppConfig.geofenceRadiusMeters
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        _distanceFromCompany <= AppConfig.geofenceRadiusMeters
                            ? AppColors.success.withOpacity(0.3)
                            : AppColors.error.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _distanceFromCompany <= AppConfig.geofenceRadiusMeters
                          ? Icons.location_on
                          : Icons.location_off,
                      color:
                          _distanceFromCompany <= AppConfig.geofenceRadiusMeters
                              ? AppColors.success
                              : AppColors.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _distanceFromCompany <=
                                    AppConfig.geofenceRadiusMeters
                                ? 'Within Company Radius'
                                : 'Outside Company Radius',
                            style: TextStyle(
                              color: _distanceFromCompany <=
                                      AppConfig.geofenceRadiusMeters
                                  ? AppColors.success
                                  : AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${_distanceFromCompany.toStringAsFixed(0)}m from office'
                                .tr,
                            style: TextStyle(
                                color: AppColors.gray400, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),

            // Check In/Out Button
            if (user?.isCEO == true)
              ElevatedButton.icon(
                onPressed: () => context.push('/company-location'),
                icon: const Icon(Icons.place),
                label: Text('Set Company Location'.tr),
              )
            else if (_todayRecord == null)
              AppButton(
                  label: 'Check In',
                  onPressed: _checkIn,
                  isLoading: _isChecking,
                  icon: Icons.login)
            else if (_todayRecord?.leaveTime == null)
              AppButton(
                  label: 'Check Out',
                  onPressed: _checkOut,
                  isLoading: _isChecking,
                  type: ButtonType.outlined,
                  icon: Icons.logout)
            else
              const AppButton(
                  label: 'Day Complete',
                  type: ButtonType.text,
                  onPressed: null),

            const SizedBox(height: 32),

            // History / Employees list
            if (user?.isCEO == true) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Employees Attendance'.tr,
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<AttendanceModel>>(
                stream: ref.read(attendanceRepositoryProvider).getAttendance(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                        child:
                            CircularProgressIndicator(color: AppColors.accent));
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const EmptyState(
                        icon: Icons.history,
                        title: 'No Records',
                        subtitle: 'No attendance records available');
                  }
                  final records = snapshot.data!;
                  final ids = records.map((r) => r.employeeId).toSet().toList();
                  return FutureBuilder<Map<String, String>>(
                    future: () async {
                      final Map<String, String> map = {};
                      try {
                        final futures = ids
                            .map((id) => FirebaseFirestore.instance
                                .collection('users')
                                .doc(id)
                                .get())
                            .toList();
                        final docs = await Future.wait(futures);
                        for (final doc in docs) {
                          final id = doc.id;
                          if (doc.exists) {
                            final data = doc.data();
                            if (data is Map<String, dynamic>) {
                              map[id] = (data['name'] as String?) ?? id;
                            } else {
                              map[id] = id;
                            }
                          } else {
                            map[id] = id;
                          }
                        }
                      } catch (e) {
                        for (final id in ids) {
                          map[id] = id;
                        }
                      }
                      return map;
                    }(),
                    builder: (ctx, namesSnap) {
                      if (namesSnap.connectionState ==
                          ConnectionState.waiting) {
                        return Center(
                            child: CircularProgressIndicator(
                                color: AppColors.accent));
                      }
                      final names = namesSnap.data ?? {};
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: records.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final r = records[index];
                          final display = (r.employeeName != null &&
                                  r.employeeName!.isNotEmpty)
                              ? r.employeeName!
                              : (names[r.employeeId] ?? r.employeeId);
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.gray800,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today,
                                    color: AppColors.accent, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(display,
                                          style: TextStyle(
                                              color: AppColors.white,
                                              fontWeight: FontWeight.w500)),
                                      Text(
                                        '${r.date}  •  ${r.arrivalTime != null ? Formatters.formatTime(r.arrivalTime!) : "—"} → ${r.leaveTime != null ? Formatters.formatTime(r.leaveTime!) : "—"}'
                                            .tr,
                                        style: TextStyle(
                                            color: AppColors.gray400,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(r.workingHoursString,
                                    style: TextStyle(
                                        color: AppColors.accent,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ] else ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Recent History'.tr,
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
              _buildHistoryList(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList() {
    final user = ref.read(authProvider).user;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<List<AttendanceModel>>(
      stream: ref
          .read(attendanceProvider.notifier)
          .loadAttendanceByEmployeeStream(user.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
              child: CircularProgressIndicator(color: AppColors.accent));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyState(
              icon: Icons.history,
              title: 'No History',
              subtitle: 'Your attendance history will appear here');
        }
        final records = snapshot.data!;
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: records.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final r = records[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.gray800,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: AppColors.accent, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.date,
                            style: TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.w500)),
                        Text(
                          '${r.arrivalTime != null ? Formatters.formatTime(r.arrivalTime!) : "—"} → ${r.leaveTime != null ? Formatters.formatTime(r.leaveTime!) : "—"}'
                              .tr,
                          style:
                              TextStyle(color: AppColors.gray400, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(r.workingHoursString,
                      style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
