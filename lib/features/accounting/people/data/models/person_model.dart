import 'package:equatable/equatable.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'person_model.g.dart';

/// Someone you lend money to or borrow from. Loans link to it via
/// TransactionModel.personId.
@HiveType(typeId: AccountingHiveTypes.person)
class PersonModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? phone;

  @HiveField(3)
  final String? notes;

  @HiveField(4)
  final DateTime createdAt;

  const PersonModel({
    required this.id,
    required this.name,
    required this.createdAt,
    this.phone,
    this.notes,
  });

  @override
  List<Object?> get props => [id, name, phone, notes, createdAt];

  PersonModel copyWith({String? name, String? phone, String? notes}) {
    return PersonModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }

  factory PersonModel.fromJson(Map<String, dynamic> json) {
    return PersonModel(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
