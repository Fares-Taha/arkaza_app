import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_report_model.dart';
import '../repositories/report_repository.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository();
});

enum ReportListStatus { initial, loading, loaded, error }

class ReportListState {
  final ReportListStatus status;
  final List<DailyReportModel> reports;
  final String? error;

  const ReportListState({
    this.status = ReportListStatus.initial,
    this.reports = const [],
    this.error,
  });

  ReportListState copyWith({
    ReportListStatus? status,
    List<DailyReportModel>? reports,
    String? error,
  }) =>
      ReportListState(
        status: status ?? this.status,
        reports: reports ?? this.reports,
        error: error,
      );
}

class ReportNotifier extends StateNotifier<ReportListState> {
  final ReportRepository _repository;

  ReportNotifier(this._repository) : super(const ReportListState());

  void loadAllReports() {
    state = state.copyWith(status: ReportListStatus.loading);
    _repository.getReports().listen(
      (reports) {
        state = state.copyWith(
          status: ReportListStatus.loaded,
          reports: reports,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: ReportListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadReportsBySales(String salesId) {
    state = state.copyWith(status: ReportListStatus.loading);
    _repository.getReportsBySales(salesId).listen(
      (reports) {
        state = state.copyWith(
          status: ReportListStatus.loaded,
          reports: reports,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: ReportListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<DailyReportModel> addReport(DailyReportModel report) async {
    return _repository.addReport(report);
  }

  Future<void> updateReport(DailyReportModel report) async {
    await _repository.updateReport(report);
  }

  Future<DailyReportModel?> getReportBySalesAndDate(
      String salesId, String date) async {
    return _repository.getReportBySalesAndDate(salesId, date);
  }

  Future<DailyReportModel?> getReportById(String reportId) async {
    return _repository.getReportById(reportId);
  }

  Future<void> adjustDailyReportCounts(String salesId, String date,
          {int meetingsDelta = 0,
          int visitsDelta = 0,
          int requestsDelta = 0,
          int leaveRequestsDelta = 0,
          String salesName = ''}) async =>
      _repository.adjustDailyReportCounts(
        salesId,
        date,
        meetingsDelta: meetingsDelta,
        visitsDelta: visitsDelta,
        requestsDelta: requestsDelta,
        leaveRequestsDelta: leaveRequestsDelta,
        salesName: salesName,
      );

  Future<bool> hasReportForDate(String salesId, String date) async {
    return _repository.hasReportForDate(salesId, date);
  }

  Future<Map<String, dynamic>> getAggregatedStats(
      String salesId, String startDate, String endDate) async {
    return _repository.getAggregatedStats(salesId, startDate, endDate);
  }
}

final reportProvider =
    StateNotifierProvider<ReportNotifier, ReportListState>((ref) {
  return ReportNotifier(ref.read(reportRepositoryProvider));
});
