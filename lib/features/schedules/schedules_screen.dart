import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/config/firebase_config.dart';
import '../../models/meeting_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/meeting_provider.dart';
import '../../widgets/app_button.dart';
import '../../core/config/app_config.dart';

class SchedulesScreen extends ConsumerStatefulWidget {
  const SchedulesScreen({super.key});

  @override
  ConsumerState<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends ConsumerState<SchedulesScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, Map<String, String>> _detailCache = {};
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    Future.microtask(() {
      if (!mounted) return;
      final user = ref.read(authProvider).user;
      if (user?.isCEO == true) {
        ref.read(meetingProvider.notifier).loadAllMeetings();
      } else {
        ref.read(meetingProvider.notifier).loadMeetingsBySales(user?.id ?? '');
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _loadDetails(
      String propertyId, String customerId, String salesId) async {
    final cacheKey = '$propertyId::$customerId::$salesId';
    if (_detailCache.containsKey(cacheKey)) {
      return _detailCache[cacheKey]!;
    }

    final propertyDoc = await FirebaseFirestore.instance
        .collection(FirebaseConfig.propertiesCollection)
        .doc(propertyId)
        .get();

    final customerDoc = await FirebaseFirestore.instance
        .collection(FirebaseConfig.customersCollection)
        .doc(customerId)
        .get();

    final salesDoc = salesId.isEmpty
        ? null
        : await FirebaseFirestore.instance
            .collection(FirebaseConfig.usersCollection)
            .doc(salesId)
            .get();

    final details = <String, String>{
      'property': propertyDoc.exists
          ? (propertyDoc.data()?['title']?.toString() ?? 'Unknown property')
          : 'Unknown property',
      'customer': customerDoc.exists
          ? (customerDoc.data()?['name']?.toString() ?? 'Unknown customer')
          : 'Unknown customer',
      'sales': salesDoc != null && salesDoc.exists
          ? (salesDoc.data()?['name']?.toString() ?? 'Unknown sales')
          : 'Unknown sales',
    };

    _detailCache[cacheKey] = details;
    return details;
  }

  Future<void> _changeMeetingStatus(
      MeetingModel meeting, String newStatus) async {
    try {
      final user = ref.read(authProvider).user;
      await ref.read(meetingProvider.notifier).updateMeeting(
            meeting.copyWith(status: newStatus),
            oldStatus: meeting.status,
            currentUserRole: user?.role,
          );
      if (mounted) {
        await ref.read(dashboardProvider.notifier).refresh();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Visit marked $newStatus.'.tr),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to update visit status: $e'.tr),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return AppColors.success;
      case 'Cancelled':
        return AppColors.error;
      case 'Scheduled':
      default:
        return AppColors.info;
    }
  }

  Iterable<MeetingModel> _filteredMeetings(String scheduleType) {
    final meetingsState = ref.watch(meetingProvider);
    return meetingsState.meetings
        .where((meeting) => meeting.scheduleType == scheduleType)
        .toList();
  }

  Widget _buildScheduleTab(String scheduleType, String emptyTitle,
      String emptySubtitle, IconData emptyIcon) {
    final meetingsState = ref.watch(meetingProvider);
    final filteredMeetings = meetingsState.meetings
        .where((meeting) => meeting.scheduleType == scheduleType)
        .toList();

    if (meetingsState.status == MeetingListStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (meetingsState.status == MeetingListStatus.error) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: 12),
            Text(
              meetingsState.error ?? 'Failed to load schedules',
              style: TextStyle(color: AppColors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (filteredMeetings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(emptyIcon, color: AppColors.gray400, size: 48),
              const SizedBox(height: 12),
              Text(
                emptyTitle,
                style: TextStyle(color: AppColors.white, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                emptySubtitle,
                style: TextStyle(color: AppColors.gray400),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: filteredMeetings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final meeting = filteredMeetings[index];
        return FutureBuilder<Map<String, String>>(
          future: _loadDetails(
              meeting.propertyId, meeting.customerId, meeting.salesId),
          builder: (context, snapshot) {
            final details = snapshot.data ??
                {
                  'property': 'Loading...',
                  'customer': 'Loading...',
                  'sales': 'Loading...'
                };
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gray800,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.gray700,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          details['property'] ?? 'Unknown property',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _statusColor(meeting.status).withOpacity(0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          meeting.status,
                          style: TextStyle(
                            color: _statusColor(meeting.status),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert,
                            color: AppColors.gray400, size: 20),
                        color: AppColors.gray900,
                        tooltip: 'Change status',
                        onSelected: (value) {
                          if (value != meeting.status) {
                            _changeMeetingStatus(meeting, value);
                          }
                        },
                        itemBuilder: (_) =>
                            ['Scheduled', 'Completed', 'Cancelled']
                                .map(
                                  (status) => PopupMenuItem(
                                    value: status,
                                    child: Text(
                                      status,
                                      style: TextStyle(color: AppColors.white),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Customer: ${details['customer'] ?? 'Unknown customer'}'.tr,
                    style: TextStyle(
                      color: AppColors.gray300,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Sales: ${details['sales'] ?? 'Unknown sales'}'.tr,
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: AppColors.gray400),
                      const SizedBox(width: 6),
                      Text(
                        meeting.date,
                        style: TextStyle(
                          color: AppColors.gray400,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Icon(Icons.access_time,
                          size: 16, color: AppColors.gray400),
                      const SizedBox(width: 6),
                      Text(
                        meeting.time,
                        style: TextStyle(
                          color: AppColors.gray400,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  if (meeting.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      meeting.notes,
                      style: TextStyle(
                        color: AppColors.gray400,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _onFabPressed() async {
    if (_tabController.index == 0) {
      final result = await context.push<bool>('/schedule-visit');
      if (result == true && mounted) {
        ref.read(dashboardProvider.notifier).refresh();
      }
      return;
    }

    final result = await context.push<bool>('/schedule-meeting');
    if (result == true && mounted) {
      ref.read(dashboardProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        title: Text('Schedules'.tr),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Visits'),
            Tab(text: 'Meetings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildScheduleTab(
            'visit',
            'No visits yet',
            'Tap the visit button to add a visit schedule.',
            Icons.event_available,
          ),
          _buildScheduleTab(
            'meeting',
            'No meetings yet',
            'Tap the meeting button to add a meeting schedule.',
            Icons.groups,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onFabPressed,
        child: Icon(
          _tabController.index == 0
              ? Icons.event_available_outlined
              : Icons.groups_outlined,
        ),
      ),
    );
  }
}
