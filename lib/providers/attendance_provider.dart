import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/attendance_model.dart';
import '../repositories/attendance_repository.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository();
});

enum AttendanceListStatus { initial, loading, loaded, error }

class AttendanceListState {
  final AttendanceListStatus status;
  final List<AttendanceModel> records;
  final String? error;

  const AttendanceListState({
    this.status = AttendanceListStatus.initial,
    this.records = const [],
    this.error,
  });

  AttendanceListState copyWith({
    AttendanceListStatus? status,
    List<AttendanceModel>? records,
    String? error,
  }) =>
      AttendanceListState(
        status: status ?? this.status,
        records: records ?? this.records,
        error: error,
      );
}

class AttendanceNotifier extends StateNotifier<AttendanceListState> {
  final AttendanceRepository _repository;

  AttendanceNotifier(this._repository) : super(const AttendanceListState());

  Stream<List<AttendanceModel>> loadAttendanceByEmployeeStream(
      String employeeId) {
    return _repository.getAttendanceByEmployee(employeeId);
  }

  void loadAllAttendance() {
    state = state.copyWith(status: AttendanceListStatus.loading);
    _repository.getAttendance().listen(
      (records) {
        state = state.copyWith(
          status: AttendanceListStatus.loaded,
          records: records,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: AttendanceListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadAttendanceByEmployee(String employeeId) {
    state = state.copyWith(status: AttendanceListStatus.loading);
    _repository.getAttendanceByEmployee(employeeId).listen(
      (records) {
        state = state.copyWith(
          status: AttendanceListStatus.loaded,
          records: records,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: AttendanceListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<AttendanceModel?> getTodayAttendance(String employeeId) async {
    return _repository.getTodayAttendance(employeeId);
  }

  Future<AttendanceModel> addAttendance(AttendanceModel attendance) async {
    return _repository.addAttendance(attendance);
  }

  Future<void> markDeparture(String attendanceId, DateTime leaveTime) async {
    await _repository.markDeparture(attendanceId, leaveTime);
  }
}

final attendanceProvider =
    StateNotifierProvider<AttendanceNotifier, AttendanceListState>((ref) {
  return AttendanceNotifier(ref.read(attendanceRepositoryProvider));
});
