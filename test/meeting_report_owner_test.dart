import 'package:flutter_test/flutter_test.dart';
import 'package:arkaza_real_estate/providers/meeting_provider.dart';

void main() {
  group('resolveMeetingSalesId', () {
    test('uses the customer sales owner when a CEO schedules a visit', () {
      final salesId = resolveMeetingSalesId(
        currentUserId: 'ceo-1',
        currentUserRole: 'CEO',
        customerSalesId: 'sales-99',
      );

      expect(salesId, 'sales-99');
    });

    test(
        'does not assign a report owner when the CEO schedules for a customer without a sales rep',
        () {
      final salesId = resolveMeetingSalesId(
        currentUserId: 'ceo-1',
        currentUserRole: 'CEO',
        customerSalesId: '',
      );

      expect(salesId, isEmpty);
    });

    test('uses the current sales user id for sales-created schedules', () {
      final salesId = resolveMeetingSalesId(
        currentUserId: 'sales-42',
        currentUserRole: 'Sales',
        customerSalesId: 'sales-99',
      );

      expect(salesId, 'sales-42');
    });
  });
}
