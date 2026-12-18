import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String propertyId;
  final String salesId;
  final String salesName;
  final String visitDate;
  final String visitTime;
  final String status;
  final String notes;
  final DateTime createdAt;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.propertyId,
    required this.salesId,
    required this.salesName,
    required this.visitDate,
    required this.visitTime,
    required this.status,
    required this.notes,
    required this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      propertyId: json['propertyId'] as String? ?? '',
      salesId: json['salesId'] as String? ?? '',
      salesName: json['salesName'] as String? ?? '',
      visitDate: json['visitDate'] as String? ?? '',
      visitTime: json['visitTime'] as String? ?? '',
      status: json['status'] as String? ?? 'New',
      notes: json['notes'] as String? ?? '',
      createdAt: _parseDateTime(json['createdAt']),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'propertyId': propertyId,
        'salesId': salesId,
        'salesName': salesName,
        'visitDate': visitDate,
        'visitTime': visitTime,
        'status': status,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  CustomerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? propertyId,
    String? salesId,
    String? salesName,
    String? visitDate,
    String? visitTime,
    String? status,
    String? notes,
    DateTime? createdAt,
  }) =>
      CustomerModel(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        propertyId: propertyId ?? this.propertyId,
        salesId: salesId ?? this.salesId,
        salesName: salesName ?? this.salesName,
        visitDate: visitDate ?? this.visitDate,
        visitTime: visitTime ?? this.visitTime,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );

  bool get isNew => status == 'New';
  bool get isInterested => status == 'Interested';
  bool get isClosed => status == 'Closed';
}
