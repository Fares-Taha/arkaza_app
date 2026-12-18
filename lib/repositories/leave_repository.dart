import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../models/leave_model.dart';

class LeaveRepository {
  final FirebaseFirestore _firestore;

  LeaveRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<LeaveModel>> getLeaves() {
    return _firestore
        .collection(FirebaseConfig.leavesCollection)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LeaveModel.fromJson(doc.data()))
            .toList());
  }

  Stream<List<LeaveModel>> getLeavesByEmployee(String employeeId) {
    return _firestore
        .collection(FirebaseConfig.leavesCollection)
        .where('employeeId', isEqualTo: employeeId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LeaveModel.fromJson(doc.data()))
            .toList());
  }

  Stream<List<LeaveModel>> getPendingLeaves() {
    return _firestore
        .collection(FirebaseConfig.leavesCollection)
        .where('status', isEqualTo: 'Pending')
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LeaveModel.fromJson(doc.data()))
            .toList());
  }

  Future<LeaveModel> addLeave(LeaveModel leave) async {
    final docRef = await _firestore
        .collection(FirebaseConfig.leavesCollection)
        .add(leave.toJson());
    await docRef.update({'id': docRef.id});
    return leave.copyWith(id: docRef.id);
  }

  Future<void> updateLeaveStatus(String leaveId, String status) async {
    await _firestore
        .collection(FirebaseConfig.leavesCollection)
        .doc(leaveId)
        .update({'status': status});
  }

  Future<void> deleteLeave(String id) async {
    await _firestore
        .collection(FirebaseConfig.leavesCollection)
        .doc(id)
        .delete();
  }
}
