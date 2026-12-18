import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/leave_model.dart';
import 'report_provider.dart';
import '../repositories/report_repository.dart';
import '../repositories/leave_repository.dart';
import '../core/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final leaveRepositoryProvider = Provider<LeaveRepository>((ref) {
  return LeaveRepository();
});

enum LeaveListStatus { initial, loading, loaded, error }

class LeaveListState {
  final LeaveListStatus status;
  final List<LeaveModel> leaves;
  final String? error;

  const LeaveListState({
    this.status = LeaveListStatus.initial,
    this.leaves = const [],
    this.error,
  });

  LeaveListState copyWith({
    LeaveListStatus? status,
    List<LeaveModel>? leaves,
    String? error,
  }) =>
      LeaveListState(
        status: status ?? this.status,
        leaves: leaves ?? this.leaves,
        error: error,
      );
}

class LeaveNotifier extends StateNotifier<LeaveListState> {
  final LeaveRepository _repository;
  final ReportRepository _reportRepository;

  LeaveNotifier(this._repository, this._reportRepository)
      : super(const LeaveListState());

  void loadAllLeaves() {
    state = state.copyWith(status: LeaveListStatus.loading);
    _repository.getLeaves().listen(
      (leaves) {
        state = state.copyWith(
          status: LeaveListStatus.loaded,
          leaves: leaves,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: LeaveListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadLeavesByEmployee(String employeeId) {
    state = state.copyWith(status: LeaveListStatus.loading);
    _repository.getLeavesByEmployee(employeeId).listen(
      (leaves) {
        state = state.copyWith(
          status: LeaveListStatus.loaded,
          leaves: leaves,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: LeaveListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadPendingLeaves() {
    state = state.copyWith(status: LeaveListStatus.loading);
    _repository.getPendingLeaves().listen(
      (leaves) {
        state = state.copyWith(
          status: LeaveListStatus.loaded,
          leaves: leaves,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: LeaveListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<LeaveModel> addLeave(LeaveModel leave,
      {String? currentUserRole}) async {
    final addedLeave = await _repository.addLeave(leave);

    await NotificationService.notifyAllCEOs(
      title: 'New Leave Request',
      body: 'Leave request from ${leave.employeeName} (${leave.type})',
      type: 'leave_request',
    );

    if (!_shouldUpdateDailyReport(currentUserRole)) return addedLeave;

    final today = Formatters.reportDate(DateTime.now());
    await _reportRepository.adjustDailyReportCounts(
      leave.employeeId,
      today,
      requestsDelta: 1,
      salesName: leave.employeeName,
    );
    return addedLeave;
  }

  bool _shouldUpdateDailyReport(String? role) {
    final normalizedRole = (role ?? '').trim().toLowerCase();
    return normalizedRole == AppConstants.roleSales.toLowerCase() ||
        normalizedRole == AppConstants.roleCEO.toLowerCase();
  }

  Future<void> approveLeave(String leaveId) async {
    await _repository.updateLeaveStatus(leaveId, 'Approved');
    final match = state.leaves.where((l) => l.id == leaveId);
    if (match.isNotEmpty) {
      final leave = match.first;
      await NotificationService.sendNotification(
        receiverId: leave.employeeId,
        title: 'Leave Request Approved',
        body: 'Your leave request has been approved',
        type: 'leave_response',
      );
    }
  }

  Future<void> rejectLeave(String leaveId) async {
    await _repository.updateLeaveStatus(leaveId, 'Rejected');
    final match = state.leaves.where((l) => l.id == leaveId);
    if (match.isNotEmpty) {
      final leave = match.first;
      await NotificationService.sendNotification(
        receiverId: leave.employeeId,
        title: 'Leave Request Rejected',
        body: 'Your leave request has been rejected',
        type: 'leave_response',
      );
    }
  }

  Future<void> deleteLeave(String id) async {
    await _repository.deleteLeave(id);
  }
}

final leaveProvider =
    StateNotifierProvider<LeaveNotifier, LeaveListState>((ref) {
  return LeaveNotifier(
    ref.read(leaveRepositoryProvider),
    ref.read(reportRepositoryProvider),
  );
});
