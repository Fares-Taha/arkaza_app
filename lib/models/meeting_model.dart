import 'package:cloud_firestore/cloud_firestore.dart';

class MeetingModel {
  final String id;
  final String propertyId;
  final String customerId;
  final String salesId;
  final String salesName;
  final String date;
  final String time;
  final String notes;
  final String status;
  final String scheduleType;
  final DateTime createdAt;

  const MeetingModel({
    required this.id,
    required this.propertyId,
    required this.customerId,
    required this.salesId,
    required this.salesName,
    required this.date,
    required this.time,
    required this.notes,
    required this.status,
    this.scheduleType = 'visit',
    required this.createdAt,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    return MeetingModel(
      id: json['id'] as String? ?? '',
      propertyId: json['propertyId'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      salesId: json['salesId'] as String? ?? '',
      salesName: json['salesName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      time: json['time'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      status: json['status'] as String? ?? 'Scheduled',
      scheduleType: json['scheduleType'] as String? ?? 'visit',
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
        'propertyId': propertyId,
        'customerId': customerId,
        'salesId': salesId,
        'salesName': salesName,
        'date': date,
        'time': time,
        'notes': notes,
        'status': status,
        'scheduleType': scheduleType,
        'createdAt': createdAt.toIso8601String(),
      };

  MeetingModel copyWith({
    String? id,
    String? propertyId,
    String? customerId,
    String? salesId,
    String? salesName,
    String? date,
    String? time,
    String? notes,
    String? status,
    String? scheduleType,
    DateTime? createdAt,
  }) =>
      MeetingModel(
        id: id ?? this.id,
        propertyId: propertyId ?? this.propertyId,
        customerId: customerId ?? this.customerId,
        salesId: salesId ?? this.salesId,
        salesName: salesName ?? this.salesName,
        date: date ?? this.date,
        time: time ?? this.time,
        notes: notes ?? this.notes,
        status: status ?? this.status,
        scheduleType: scheduleType ?? this.scheduleType,
        createdAt: createdAt ?? this.createdAt,
      );

  bool get isScheduled => status == 'Scheduled';
  bool get isCompleted => status == 'Completed';
  bool get isCancelled => status == 'Cancelled';
}
