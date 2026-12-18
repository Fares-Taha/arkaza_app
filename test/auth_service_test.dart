import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arkaza_real_estate/core/services/auth_service.dart';
import 'package:arkaza_real_estate/models/user_model.dart';

void main() {
  group('buildUserProfilePayload', () {
    test('includes owner data and a server timestamp for Firestore', () {
      final user = UserModel(
        id: 'user-123',
        name: 'Jane Doe',
        email: 'jane@example.com',
        phone: '123456789',
        role: 'Sales',
        image: 'https://example.com/avatar.png',
        createdAt: DateTime(2024, 1, 1),
      );

      final payload = buildUserProfilePayload(user, phone: '987654321');

      expect(payload['id'], 'user-123');
      expect(payload['name'], 'Jane Doe');
      expect(payload['email'], 'jane@example.com');
      expect(payload['phone'], '987654321');
      expect(payload['role'], 'Sales');
      expect(payload['image'], 'https://example.com/avatar.png');
      expect(payload['createdAt'], isA<FieldValue>());
    });
  });
}
