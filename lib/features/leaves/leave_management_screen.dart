import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/leave_model.dart';
import '../../providers/leave_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/app_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'leave_request_screen.dart';

class LeaveManagementScreen extends ConsumerStatefulWidget {
  const LeaveManagementScreen({super.key});

  @override
  ConsumerState<LeaveManagementScreen> createState() =>
      _LeaveManagementScreenState();
}

class _LeaveManagementScreenState extends ConsumerState<LeaveManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, String> _employeeNames = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(leaveProvider.notifier).loadAllLeaves();
    });
    _loadEmployeeNames();
  }

  Future<void> _loadEmployeeNames() async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    final names = <String, String>{};
    for (final doc in snapshot.docs) {
      names[doc.id] = doc.data()['name'] ?? 'Unknown';
    }
    setState(() => _employeeNames = names);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final leaveState = ref.watch(leaveProvider);
    final isCEO = ref.read(authProvider).user?.isCEO == true;

    final pendingLeaves = leaveState.leaves.where((l) => l.isPending).toList();
    final allLeaves = leaveState.leaves;

    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        title: Text((isCEO ? 'Leave Management' : 'My Leaves').tr),
        bottom: isCEO
            ? TabBar(
                controller: _tabController,
                tabs: [
                  Tab(text: 'Pending (${pendingLeaves.length})'),
                  const Tab(text: 'All'),
                ],
                labelColor: AppColors.accent,
                unselectedLabelColor: AppColors.gray400,
                indicatorColor: AppColors.accent,
              )
            : null,
      ),
      body: isCEO
          ? TabBarView(
              controller: _tabController,
              children: [
                _buildLeaveList(pendingLeaves, showActions: true),
                _buildLeaveList(allLeaves),
              ],
            )
          : _buildLeaveList(allLeaves),
      floatingActionButton: !isCEO
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LeaveRequestScreen()),
              ),
              backgroundColor: AppColors.accent,
              child: Icon(Icons.add, color: AppColors.black),
            )
          : null,
    );
  }

  Widget _buildLeaveList(List<LeaveModel> leaves, {bool showActions = false}) {
    if (leaves.isEmpty) {
      return const EmptyState(
          icon: Icons.beach_access,
          title: 'No Leave Requests',
          subtitle: 'Leave requests will appear here');
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: leaves.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final leave = leaves[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDarkVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _getTypeColor(leave.type).withOpacity(0.5),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getTypeColor(leave.type).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(leave.type,
                            style: TextStyle(
                                color: _getTypeColor(leave.type),
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          leave.employeeName.isNotEmpty
                              ? leave.employeeName
                              : (_employeeNames[leave.employeeId] ??
                                  'Employee'),
                          style: TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                  _buildStatusChip(leave.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${Formatters.formatDate(leave.startDate)} → ${Formatters.formatDate(leave.endDate)}'
                    .tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 13),
              ),
              Text('${leave.totalDays} day(s)'.tr,
                  style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(leave.reason,
                  style: TextStyle(color: AppColors.gray400, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              if (showActions && leave.isPending) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Reject',
                      type: ButtonType.danger,
                      onPressed: () => ref
                          .read(leaveProvider.notifier)
                          .rejectLeave(leave.id),
                      height: 16,
                      width: 100,
                    ),
                    const SizedBox(width: 8),
                    AppButton(
                      label: 'Approve',
                      onPressed: () => ref
                          .read(leaveProvider.notifier)
                          .approveLeave(leave.id),
                      height: 16,
                      width: 100,
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Sick':
        return AppColors.error;
      case 'Casual':
        return AppColors.info;
      case 'Annual':
        return AppColors.success;
      case 'Emergency':
        return AppColors.warning;
      default:
        return AppColors.gray400;
    }
  }

  Widget _buildStatusChip(String status) {
    Color color = status == 'Approved'
        ? AppColors.success
        : status == 'Rejected'
            ? AppColors.error
            : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(6)),
      child: Text(status,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
