import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../models/daily_report_model.dart';

class ReportRepository {
  final FirebaseFirestore _firestore;

  ReportRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<DailyReportModel>> getReports() {
    return _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DailyReportModel.fromJson(doc.data()))
            .toList());
  }

  Stream<List<DailyReportModel>> getReportsBySales(String salesId) {
    return _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('salesId', isEqualTo: salesId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DailyReportModel.fromJson(doc.data()))
            .toList());
  }

  Future<List<DailyReportModel>> getReportsByDate(String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('date', isEqualTo: date)
        .get();
    return snapshot.docs
        .map((doc) => DailyReportModel.fromJson(doc.data()))
        .toList();
  }

  Future<DailyReportModel> addReport(DailyReportModel report) async {
    final docRef = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .add(report.toJson());
    await docRef.update({'id': docRef.id});
    return report.copyWith(id: docRef.id);
  }

  Future<void> updateReport(DailyReportModel report) async {
    await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .doc(report.id)
        .update(report.toJson());
  }

  Future<DailyReportModel?> getReportBySalesAndDate(
      String salesId, String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('salesId', isEqualTo: salesId)
        .where('date', isEqualTo: date)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return DailyReportModel.fromJson(snapshot.docs.first.data());
  }

  Future<DailyReportModel?> getReportById(String reportId) async {
    final doc = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .doc(reportId)
        .get();

    if (!doc.exists) return null;
    return DailyReportModel.fromJson({
      ...doc.data()!,
      'id': doc.id,
    });
  }

  Future<void> adjustDailyReportCounts(
    String salesId,
    String date, {
    int meetingsDelta = 0,
    int visitsDelta = 0,
    int requestsDelta = 0,
    int leaveRequestsDelta = 0,
    String salesName = '',
  }) async {
    if (salesId.trim().isEmpty) return;

    final snapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('salesId', isEqualTo: salesId)
        .where('date', isEqualTo: date)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      final data = doc.data();
      final currentMeetings = (data['meetings'] as num?)?.toInt() ?? 0;
      final currentVisits = (data['visits'] as num?)?.toInt() ?? 0;
      final currentRequests = (data['requests'] as num?)?.toInt() ?? 0;
      final updatedMeetings =
          (currentMeetings + meetingsDelta).clamp(0, 999999);
      final legacyVisitCount =
          currentVisits > 0 ? currentVisits : currentMeetings;
      final updatedVisits = (legacyVisitCount + visitsDelta).clamp(0, 999999);
      final updatedRequests =
          (currentRequests + requestsDelta).clamp(0, 999999);

      final updates = <String, dynamic>{};
      if (salesName.isNotEmpty &&
          (data['salesName'] as String?)?.trim() != salesName.trim()) {
        updates['salesName'] = salesName.trim();
      }
      if (requestsDelta != 0 ||
          currentRequests != 0 ||
          data.containsKey('requests')) {
        updates['requests'] = updatedRequests;
      }
      if (visitsDelta != 0 ||
          currentVisits != 0 ||
          currentMeetings != 0 ||
          data.containsKey('visits')) {
        updates['visits'] = updatedVisits;
      }
      if (meetingsDelta != 0 ||
          currentMeetings != 0 ||
          data.containsKey('meetings')) {
        updates['meetings'] = updatedMeetings;
      }

      if (updates.isNotEmpty) {
        await doc.reference.update(updates);
      }
      return;
    }

    if (meetingsDelta == 0 &&
        visitsDelta == 0 &&
        requestsDelta == 0 &&
        leaveRequestsDelta == 0) {
      return;
    }

    final report = DailyReportModel(
      id: '',
      salesId: salesId,
      salesName: salesName.isNotEmpty ? salesName : salesId,
      date: date,
      calls: 0,
      activeCalls: 0,
      requests: requestsDelta < 0 ? 0 : requestsDelta,
      meetings: meetingsDelta < 0 ? 0 : meetingsDelta,
      visits: visitsDelta < 0 ? 0 : visitsDelta,
      leaveRequests: 0,
      ads: 0,
      notes: '',
      createdAt: DateTime.now(),
    );

    await addReport(report);
  }

  Future<bool> hasReportForDate(String salesId, String date) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('salesId', isEqualTo: salesId)
        .where('date', isEqualTo: date)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<List<DailyReportModel>> getReportsInRange(
    String salesId,
    String startDate,
    String endDate,
  ) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('salesId', isEqualTo: salesId)
        .where('date', isGreaterThanOrEqualTo: startDate)
        .where('date', isLessThanOrEqualTo: endDate)
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => DailyReportModel.fromJson(doc.data()))
        .toList();
  }

  Future<Map<String, dynamic>> getAggregatedStats(
      String salesId, String startDate, String endDate) async {
    final reports = await getReportsInRange(salesId, startDate, endDate);
    if (reports.isEmpty) {
      return {
        'totalCalls': 0,
        'totalActiveCalls': 0,
        'totalRequests': 0,
        'totalMeetings': 0,
        'totalVisits': 0,
        'totalAds': 0,
      };
    }
    return {
      'totalCalls': reports.fold<int>(0, (sum, r) => sum + r.calls),
      'totalActiveCalls': reports.fold<int>(0, (sum, r) => sum + r.activeCalls),
      'totalRequests': reports.fold<int>(0, (sum, r) => sum + r.requests),
      'totalMeetings': reports.fold<int>(0, (sum, r) => sum + r.meetings),
      'totalVisits': reports.fold<int>(0, (sum, r) => sum + r.visits),
      'totalAds': reports.fold<int>(0, (sum, r) => sum + r.ads),
    };
  }
}
