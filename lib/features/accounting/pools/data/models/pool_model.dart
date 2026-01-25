import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'pool_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.pool)
class PoolModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int amount; // Target or Initial Amount (cents)

  @HiveField(3)
  final DateTime startDate;

  @HiveField(4)
  final String? notes;

  @HiveField(5)
  final bool isFinished;

  const PoolModel({
    required this.id,
    required this.name,
    required this.amount,
    required this.startDate,
    this.notes,
    this.isFinished = false,
  });

  @override
  List<Object?> get props => [id, name, amount, startDate, notes, isFinished];

  PoolModel copyWith({
    String? id,
    String? name,
    int? amount,
    DateTime? startDate,
    String? notes,
    bool? isFinished,
  }) {
    return PoolModel(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      startDate: startDate ?? this.startDate,
      notes: notes ?? this.notes,
      isFinished: isFinished ?? this.isFinished,
    );
  }

  factory PoolModel.fromJson(Map<String, dynamic> json) {
    return PoolModel(
      id: json['id'] as String,
      name: json['name'] as String,
      amount: json['amount'] as int,
      startDate: DateTime.parse(json['startDate'] as String),
      notes: json['notes'] as String?,
      isFinished: json['isFinished'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'startDate': startDate.toIso8601String(),
      'notes': notes,
      'isFinished': isFinished,
    };
  }
}
