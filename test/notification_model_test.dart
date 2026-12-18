import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arkaza_real_estate/models/notification_model.dart';

void main() {
  group('NotificationModel', () {
    test('parses Firestore timestamps from JSON', () {
      final createdAt = DateTime(2024, 1, 2, 3, 4, 5);
      final model = NotificationModel.fromJson({
        'id': 'n1',
        'title': 'Test',
        'body': 'Body',
        'type': 'info',
        'receiverId': 'u1',
        'isRead': false,
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(model.createdAt, createdAt);
      expect(model.title, 'Test');
      expect(model.body, 'Body');
    });
  });
}
