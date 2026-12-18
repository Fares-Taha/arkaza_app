import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String id;
  final String employeeId;
  final String? employeeName;
  final DateTime? arrivalTime;
  final DateTime? leaveTime;
  final String status;
  final GeoPoint? location;
  final String date;

  const AttendanceModel({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.arrivalTime,
    required this.leaveTime,
    required this.status,
    required this.location,
    required this.date,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] as String? ?? '',
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String?,
      arrivalTime: _parseDateTime(json['arrivalTime']),
      leaveTime:
          json['leaveTime'] != null ? _parseDateTime(json['leaveTime']) : null,
      status: json['status'] as String? ?? 'Present',
      location: json['location'] as GeoPoint?,
      date: json['date'] as String? ?? '',
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'arrivalTime': arrivalTime?.toIso8601String(),
        'leaveTime': leaveTime?.toIso8601String(),
        'status': status,
        'location': location,
        'date': date,
      };

  AttendanceModel copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    DateTime? arrivalTime,
    DateTime? leaveTime,
    String? status,
    GeoPoint? location,
    String? date,
  }) =>
      AttendanceModel(
        id: id ?? this.id,
        employeeId: employeeId ?? this.employeeId,
        employeeName: employeeName ?? this.employeeName,
        arrivalTime: arrivalTime ?? this.arrivalTime,
        leaveTime: leaveTime ?? this.leaveTime,
        status: status ?? this.status,
        location: location ?? this.location,
        date: date ?? this.date,
      );

  Duration? get workingHours {
    if (arrivalTime == null) return null;
    final end = leaveTime ?? DateTime.now();
    return end.difference(arrivalTime!);
  }

  String get workingHoursString {
    final hours = workingHours;
    if (hours == null) return '—';
    final h = hours.inHours;
    final m = hours.inMinutes.remainder(60);
    return '${h}h ${m}m';
  }
}
