import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../models/attendance_model.dart';

class AttendanceRepository {
  final FirebaseFirestore _firestore;

  AttendanceRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<AttendanceModel>> getAttendance() {
    return _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceModel.fromJson(doc.data()))
            .toList());
  }

  Stream<List<AttendanceModel>> getAttendanceByEmployee(String employeeId) {
    return _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .where('employeeId', isEqualTo: employeeId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceModel.fromJson(doc.data()))
            .toList());
  }

  Future<List<AttendanceModel>> getAttendanceByDate(String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .where('date', isEqualTo: date)
        .get();
    return snapshot.docs
        .map((doc) => AttendanceModel.fromJson(doc.data()))
        .toList();
  }

  Future<AttendanceModel?> getTodayAttendance(String employeeId) async {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final snapshot = await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .where('employeeId', isEqualTo: employeeId)
        .where('date', isEqualTo: today)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return AttendanceModel.fromJson(snapshot.docs.first.data());
  }

  Future<AttendanceModel> addAttendance(AttendanceModel attendance) async {
    final docRef = await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .add(attendance.toJson());
    await docRef.update({'id': docRef.id});
    return attendance.copyWith(id: docRef.id);
  }

  Future<void> updateAttendance(AttendanceModel attendance) async {
    await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .doc(attendance.id)
        .update(attendance.toJson());
  }

  Future<void> markDeparture(String attendanceId, DateTime leaveTime) async {
    await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .doc(attendanceId)
        .update({'leaveTime': leaveTime.toIso8601String()});
  }

  Future<int> getPresentCountForDate(String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.attendanceCollection)
        .where('date', isEqualTo: date)
        .count()
        .get();
    return snapshot.count ?? 0;
  }
}
