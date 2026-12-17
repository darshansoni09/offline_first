import 'package:uuid/uuid.dart';

class VisitModel {
  VisitModel({
    String? id,
    required this.shopName,
    required this.outcome,
    this.note,
    required this.createdAt,
    this.isSynced = false,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String shopName;
  final String outcome;
  final String? note;
  final DateTime createdAt;
  final bool isSynced;

  Map<String, Object?> toMap() => {
        'id': id,
        'shop_name': shopName,
        'outcome': outcome,
        'note': note,
        'created_at': createdAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
      };

  factory VisitModel.fromMap(Map<String, Object?> map) => VisitModel(
        id: map['id'] as String,
        shopName: map['shop_name'] as String,
        outcome: map['outcome'] as String,
        note: map['note'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        isSynced: (map['is_synced'] as num).toInt() != 0,
      );

  VisitModel copyWith({
    String? id,
    String? shopName,
    String? outcome,
    String? note,
    DateTime? createdAt,
    bool? isSynced,
    bool clearNote = false,
  }) =>
      VisitModel(
        id: id ?? this.id,
        shopName: shopName ?? this.shopName,
        outcome: outcome ?? this.outcome,
        note: clearNote ? null : note ?? this.note,
        createdAt: createdAt ?? this.createdAt,
        isSynced: isSynced ?? this.isSynced,
      );
}
