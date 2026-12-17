import 'package:flutter_test/flutter_test.dart';
import 'package:works_without_signal/data/models/visit_model.dart';

void main() {
  group('VisitModel', () {
    test('serializes and reconstructs every field', () {
      final createdAt = DateTime(2026, 12, 17, 9, 30);
      final visit = VisitModel(
        id: 'visit-123',
        shopName: 'Corner Store',
        outcome: 'Completed',
        note: 'Spoke with the owner',
        createdAt: createdAt,
        isSynced: true,
      );

      final restored = VisitModel.fromMap(visit.toMap());

      expect(restored.id, visit.id);
      expect(restored.shopName, visit.shopName);
      expect(restored.outcome, visit.outcome);
      expect(restored.note, visit.note);
      expect(restored.createdAt, createdAt);
      expect(restored.isSynced, isTrue);
    });

    test('generates a UUID and defaults isSynced to false', () {
      final visit = VisitModel(
        shopName: 'Corner Store',
        outcome: 'No answer',
        createdAt: DateTime(2026, 12, 17),
      );

      expect(visit.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(visit.isSynced, isFalse);
    });

    test('fromMap preserves the existing UUID', () {
      final restored = VisitModel.fromMap({
        'id': 'existing-visit-id',
        'shop_name': 'Corner Store',
        'outcome': 'Completed',
        'note': null,
        'created_at': '2026-12-17T09:30:00.000',
        'is_synced': 0,
      });

      expect(restored.id, 'existing-visit-id');
      expect(restored.note, isNull);
      expect(restored.isSynced, isFalse);
    });
  });
}
