class LeaveModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final String type;
  final String reason;
  final String status;
  final DateTime startDate;
  final DateTime endDate;

  const LeaveModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.type,
    required this.reason,
    required this.status,
    required this.startDate,
    required this.endDate,
  });

  factory LeaveModel.fromJson(Map<String, dynamic> json) {
    return LeaveModel(
      id: json['id'] as String? ?? '',
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String? ?? '',
      type: json['type'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'Pending',
      startDate: _parseDateTime(json['startDate']),
      endDate: _parseDateTime(json['endDate']),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'type': type,
        'reason': reason,
        'status': status,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      };

  LeaveModel copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    String? type,
    String? reason,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) =>
      LeaveModel(
        id: id ?? this.id,
        employeeId: employeeId ?? this.employeeId,
        employeeName: employeeName ?? this.employeeName,
        type: type ?? this.type,
        reason: reason ?? this.reason,
        status: status ?? this.status,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
      );

  bool get isPending => status == 'Pending';
  bool get isApproved => status == 'Approved';
  bool get isRejected => status == 'Rejected';

  int get totalDays => endDate.difference(startDate).inDays + 1;
}
