import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../core/utils/formatters.dart';

class DashboardRepository {
  final FirebaseFirestore _firestore;

  DashboardRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Map<String, int>> getDashboardStats() async {
    final now = DateTime.now();
    final today = Formatters.reportDate(now);

    final propertiesCount = (await _firestore
                .collection(FirebaseConfig.propertiesCollection)
                .count()
                .get())
            .count ??
        0;

    final customersCount = (await _firestore
                .collection(FirebaseConfig.customersCollection)
                .count()
                .get())
            .count ??
        0;

    final attendanceCount = (await _firestore
                .collection(FirebaseConfig.attendanceCollection)
                .where('date', isEqualTo: today)
                .count()
                .get())
            .count ??
        0;

    final todayReportsSnapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('date', isEqualTo: today)
        .get();

    final meetingsCount = todayReportsSnapshot.docs.fold<int>(
      0,
      (sum, doc) => sum + ((doc.data()['meetings'] as num?)?.toInt() ?? 0),
    );

    final reportsCount = todayReportsSnapshot.size;

    final visitsCount = todayReportsSnapshot.docs.fold<int>(
      0,
      (sum, doc) => sum + ((doc.data()['visits'] as num?)?.toInt() ?? 0),
    );
    final leaveRequestsCount = todayReportsSnapshot.docs.fold<int>(
      0,
      (sum, doc) => sum + ((doc.data()['leaveRequests'] as num?)?.toInt() ?? 0),
    );

    return {
      'properties': propertiesCount,
      'customers': customersCount,
      'attendanceToday': attendanceCount,
      'meetingsToday': meetingsCount,
      'reportsToday': reportsCount,
      'visitsToday': visitsCount,
      'leaveRequestsToday': leaveRequestsCount,
    };
  }

  Future<List<Map<String, dynamic>>> getSalesPerformance() async {
    final now = DateTime.now();
    final today = Formatters.reportDate(now);

    final usersSnapshot = await _firestore
        .collection(FirebaseConfig.usersCollection)
        .where('role', isEqualTo: 'Sales')
        .get();

    final reportsSnapshot = await _firestore
        .collection(FirebaseConfig.dailyReportsCollection)
        .where('date', isEqualTo: today)
        .get();

    final reportsBySales = <String, List<Map<String, dynamic>>>{};
    for (final reportDoc in reportsSnapshot.docs) {
      final data = reportDoc.data();
      final salesId = data['salesId'] as String? ?? '';
      reportsBySales.putIfAbsent(salesId, () => []).add(data);
    }

    final performance = <Map<String, dynamic>>[];

    for (final userDoc in usersSnapshot.docs) {
      final userData = userDoc.data();
      final salesId = userDoc.id;

      final customersSnapshot = await _firestore
          .collection(FirebaseConfig.customersCollection)
          .where('salesId', isEqualTo: salesId)
          .get();

      final closedCount = customersSnapshot.docs
          .where((doc) => doc.data()['status'] == 'Closed')
          .length;

      final totalCustomers = customersSnapshot.size;
      final todayReports = reportsBySales[salesId] ?? [];

      final dailyMeetings = todayReports.fold<int>(0, (sum, data) {
        return sum + ((data['meetings'] as num?)?.toInt() ?? 0);
      });
      final dailyVisits = todayReports.fold<int>(0, (sum, data) {
        return sum + ((data['visits'] as num?)?.toInt() ?? 0);
      });
      final dailyActivity = todayReports.fold<int>(0, (sum, data) {
        return sum +
            ((data['calls'] as num?)?.toInt() ?? 0) +
            ((data['activeCalls'] as num?)?.toInt() ?? 0) +
            ((data['requests'] as num?)?.toInt() ?? 0) +
            ((data['meetings'] as num?)?.toInt() ?? 0) +
            ((data['visits'] as num?)?.toInt() ?? 0) +
            ((data['ads'] as num?)?.toInt() ?? 0);
      });

      performance.add({
        'salesId': salesId,
        'name': userData['name'] ?? '',
        'image': userData['image'] ?? '',
        'totalCustomers': totalCustomers,
        'closedDeals': closedCount,
        'conversionRate': totalCustomers > 0
            ? (closedCount / totalCustomers * 100).toStringAsFixed(1)
            : '0.0',
        'dailyMeetings': dailyMeetings,
        'dailyVisits': dailyVisits,
        'dailyActivity': dailyActivity,
      });
    }

    performance.sort((a, b) {
      final activityCompare =
          (b['dailyActivity'] as int).compareTo(a['dailyActivity'] as int);
      if (activityCompare != 0) return activityCompare;
      final visitsCompare =
          (b['dailyVisits'] as int).compareTo(a['dailyVisits'] as int);
      if (visitsCompare != 0) return visitsCompare;
      return (b['closedDeals'] as int).compareTo(a['closedDeals'] as int);
    });

    return performance;
  }

  Future<Map<String, dynamic>> getPropertyStats() async {
    final total = (await _firestore
            .collection(FirebaseConfig.propertiesCollection)
            .count()
            .get())
        .count;

    final available = (await _firestore
            .collection(FirebaseConfig.propertiesCollection)
            .where('status', isEqualTo: 'Available')
            .count()
            .get())
        .count;

    final sold = (await _firestore
            .collection(FirebaseConfig.propertiesCollection)
            .where('status', isEqualTo: 'Sold')
            .count()
            .get())
        .count;

    final reserved = (await _firestore
            .collection(FirebaseConfig.propertiesCollection)
            .where('status', isEqualTo: 'Reserved')
            .count()
            .get())
        .count;

    return {
      'total': total,
      'available': available,
      'sold': sold,
      'reserved': reserved,
    };
  }
}
