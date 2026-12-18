import 'package:flutter_test/flutter_test.dart';
import 'package:arkaza_real_estate/models/leave_model.dart';

void main() {
  test('preserves employee name through json serialization', () {
    final leave = LeaveModel(
      id: 'leave-1',
      employeeId: 'user-1',
      employeeName: 'Jane Doe',
      type: 'Casual',
      reason: 'Need a break',
      status: 'Pending',
      startDate: DateTime(2026, 6, 20),
      endDate: DateTime(2026, 6, 21),
    );

    final json = leave.toJson();
    final roundTrip = LeaveModel.fromJson(json);

    expect(roundTrip.employeeName, 'Jane Doe');
  });
}
