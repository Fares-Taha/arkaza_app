import 'package:cloud_firestore/cloud_firestore.dart';

class DailyReportModel {
  final String id;
  final String salesId;
  final String salesName;
  final String date;
  final int calls;
  final int activeCalls;
  final int requests;
  final int meetings;
  final int visits;
  final int leaveRequests;
  final int ads;
  final String notes;
  final DateTime createdAt;

  const DailyReportModel({
    required this.id,
    required this.salesId,
    required this.salesName,
    required this.date,
    required this.calls,
    required this.activeCalls,
    required this.requests,
    required this.meetings,
    required this.visits,
    required this.leaveRequests,
    required this.ads,
    required this.notes,
    required this.createdAt,
  });

  factory DailyReportModel.fromJson(Map<String, dynamic> json) {
    return DailyReportModel(
      id: json['id'] as String? ?? '',
      salesId: json['salesId'] as String? ?? '',
      salesName: json['salesName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      calls: (json['calls'] as num?)?.toInt() ?? 0,
      activeCalls: (json['activeCalls'] as num?)?.toInt() ?? 0,
      requests: (json['requests'] as num?)?.toInt() ?? 0,
      meetings: (json['meetings'] as num?)?.toInt() ?? 0,
      visits: (json['visits'] as num?)?.toInt() ?? 0,
      leaveRequests: (json['leaveRequests'] as num?)?.toInt() ?? 0,
      ads: (json['ads'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      createdAt: _parseDateTime(json['createdAt']),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'salesId': salesId,
        'salesName': salesName,
        'date': date,
        'calls': calls,
        'activeCalls': activeCalls,
        'requests': requests,
        'meetings': meetings,
        'visits': visits,
        'leaveRequests': leaveRequests,
        'ads': ads,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  DailyReportModel copyWith({
    String? id,
    String? salesId,
    String? salesName,
    String? date,
    int? calls,
    int? activeCalls,
    int? requests,
    int? meetings,
    int? visits,
    int? ads,
    String? notes,
    DateTime? createdAt,
  }) =>
      DailyReportModel(
        id: id ?? this.id,
        salesId: salesId ?? this.salesId,
        salesName: salesName ?? this.salesName,
        date: date ?? this.date,
        calls: calls ?? this.calls,
        activeCalls: activeCalls ?? this.activeCalls,
        requests: requests ?? this.requests,
        meetings: meetings ?? this.meetings,
        visits: visits ?? this.visits,
        leaveRequests: leaveRequests ?? this.leaveRequests,
        ads: ads ?? this.ads,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );

  int get totalActivity =>
      calls + activeCalls + requests + meetings + visits + leaveRequests + ads;
}
