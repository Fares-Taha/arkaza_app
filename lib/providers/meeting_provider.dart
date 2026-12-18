import 'package:arkaza_real_estate/core/services/notification_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/meeting_model.dart';
import '../providers/report_provider.dart';
import '../repositories/meeting_repository.dart';
import '../repositories/report_repository.dart';

final meetingRepositoryProvider = Provider<MeetingRepository>((ref) {
  return MeetingRepository();
});

enum MeetingListStatus { initial, loading, loaded, error }

String resolveMeetingSalesId({
  required String currentUserId,
  required String currentUserRole,
  required String customerSalesId,
}) {
  final normalizedRole = currentUserRole.trim().toLowerCase();
  if (normalizedRole == AppConstants.roleCEO.toLowerCase()) {
    return '';
  }

  final normalizedCustomerSalesId = customerSalesId.trim();
  if (normalizedCustomerSalesId.isNotEmpty) {
    return normalizedCustomerSalesId;
  }

  if (normalizedRole == AppConstants.roleSales.toLowerCase()) {
    return currentUserId;
  }

  return '';
}

class MeetingListState {
  final MeetingListStatus status;
  final List<MeetingModel> meetings;
  final String? error;

  const MeetingListState({
    this.status = MeetingListStatus.initial,
    this.meetings = const [],
    this.error,
  });

  MeetingListState copyWith({
    MeetingListStatus? status,
    List<MeetingModel>? meetings,
    String? error,
  }) =>
      MeetingListState(
        status: status ?? this.status,
        meetings: meetings ?? this.meetings,
        error: error,
      );
}

class MeetingNotifier extends StateNotifier<MeetingListState> {
  final MeetingRepository _repository;
  final ReportRepository _reportRepository;

  MeetingNotifier(this._repository, this._reportRepository)
      : super(const MeetingListState());

  void loadAllMeetings() {
    state = state.copyWith(status: MeetingListStatus.loading);
    _repository.getMeetings().listen(
      (meetings) {
        state = state.copyWith(
          status: MeetingListStatus.loaded,
          meetings: meetings,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: MeetingListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadMeetingsBySales(String salesId) {
    state = state.copyWith(status: MeetingListStatus.loading);
    _repository.getMeetingsBySales(salesId).listen(
      (meetings) {
        state = state.copyWith(
          status: MeetingListStatus.loaded,
          meetings: meetings,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: MeetingListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<MeetingModel> addMeeting(MeetingModel meeting,
      {String? currentUserRole}) async {
    final addedMeeting = await _repository.addMeeting(meeting);
    final meetingsDelta =
        meeting.scheduleType == 'meeting' && meeting.status == 'Completed'
            ? 1
            : 0;
    final visitsDelta =
        meeting.scheduleType == 'visit' && meeting.status == 'Completed'
            ? 1
            : 0;

    if (_shouldUpdateDailyReport(currentUserRole) &&
        (meetingsDelta != 0 || visitsDelta != 0) &&
        meeting.salesId.isNotEmpty) {
      final reportDate = Formatters.reportDate(DateTime.now());
      await _reportRepository.adjustDailyReportCounts(
        meeting.salesId,
        reportDate,
        meetingsDelta: meetingsDelta,
        visitsDelta: visitsDelta,
        salesName: meeting.salesName,
      );
    }

    return addedMeeting;
  }

  Future<void> updateMeeting(MeetingModel meeting,
      {String? oldStatus, String? currentUserRole}) async {
    if (oldStatus == null || oldStatus == meeting.status) {
      await _repository.updateMeeting(meeting);
      return;
    }

    final previousStatus = oldStatus;
    final newStatus = meeting.status;
    final meetingsDelta = _scheduleStatusDelta(
        meeting.scheduleType, previousStatus, newStatus, 'meeting');
    final visitsDelta = _scheduleStatusDelta(
        meeting.scheduleType, previousStatus, newStatus, 'visit');

    await _repository.updateMeeting(meeting);

    await NotificationService.notifyAllCEOs(
      title: meeting.scheduleType == 'meeting'
          ? 'Meeting updated'
          : 'Visit updated',
      body:
          '${meeting.scheduleType == 'meeting' ? 'Meeting' : 'Visit'} status changed from $previousStatus to $newStatus.',
      type: 'schedule_update',
    );

    if (_shouldUpdateDailyReport(currentUserRole) &&
        (meetingsDelta != 0 || visitsDelta != 0) &&
        meeting.salesId.isNotEmpty) {
      final reportDate = Formatters.reportDate(DateTime.now());
      await _reportRepository.adjustDailyReportCounts(
        meeting.salesId,
        reportDate,
        meetingsDelta: meetingsDelta,
        visitsDelta: visitsDelta,
        salesName: meeting.salesName,
      );
    }
  }

  bool _shouldUpdateDailyReport(String? role) {
    final normalizedRole = (role ?? '').trim().toLowerCase();
    return normalizedRole == AppConstants.roleSales.toLowerCase() ||
        normalizedRole == AppConstants.roleCEO.toLowerCase();
  }

  int _scheduleStatusDelta(String scheduleType, String oldStatus,
      String newStatus, String targetType) {
    if (scheduleType != targetType) return 0;
    final oldCount = oldStatus == 'Completed' ? 1 : 0;
    final newCount = newStatus == 'Completed' ? 1 : 0;
    return newCount - oldCount;
  }

  Future<void> deleteMeeting(String id) async {
    await _repository.deleteMeeting(id);
  }
}

final meetingProvider =
    StateNotifierProvider<MeetingNotifier, MeetingListState>((ref) {
  return MeetingNotifier(
    ref.read(meetingRepositoryProvider),
    ref.read(reportRepositoryProvider),
  );
});
