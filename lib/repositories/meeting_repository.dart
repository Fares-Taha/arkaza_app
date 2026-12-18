import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../models/meeting_model.dart';

class MeetingRepository {
  final FirebaseFirestore _firestore;

  MeetingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<MeetingModel>> getMeetings() {
    return _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MeetingModel.fromJson({
                  ...doc.data(),
                  'id': doc.id,
                  'createdAt': doc.data()['createdAt']
                }))
            .toList());
  }

  Stream<List<MeetingModel>> getMeetingsBySales(String salesId) {
    return _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .where('salesId', isEqualTo: salesId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MeetingModel.fromJson({
                  ...doc.data(),
                  'id': doc.id,
                  'createdAt': doc.data()['createdAt']
                }))
            .toList());
  }

  Future<List<MeetingModel>> getMeetingsByDate(String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .where('date', isEqualTo: date)
        .get();
    return snapshot.docs
        .map((doc) => MeetingModel.fromJson({
              ...doc.data(),
              'id': doc.id,
              'createdAt': doc.data()['createdAt']
            }))
        .toList();
  }

  Future<MeetingModel> addMeeting(MeetingModel meeting) async {
    final docRef = await _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .add(meeting.toJson());
    await docRef.update({'id': docRef.id});
    return meeting.copyWith(id: docRef.id);
  }

  Future<void> updateMeeting(MeetingModel meeting) async {
    await _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .doc(meeting.id)
        .update(meeting.toJson());
  }

  Future<void> deleteMeeting(String id) async {
    await _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .doc(id)
        .delete();
  }

  Future<int> getMeetingCountForDate(String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.schedulesCollection)
        .where('date', isEqualTo: date)
        .count()
        .get();
    return snapshot.count ?? 0;
  }
}
