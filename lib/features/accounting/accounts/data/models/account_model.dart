import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'account_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.account)
class AccountModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  /// Balance in cents (smallest unit)
  @HiveField(2)
  final int initialBalance;

  @HiveField(3)
  final String currency;

  @HiveField(4)
  final String? notes;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  final int color; // Store as int (0xFFRRGGBB)

  @HiveField(7)
  final IconData iconPoint; // Store codePoint

  const AccountModel({
    required this.id,
    required this.name,
    required this.initialBalance,
    required this.currency,
    required this.createdAt,
    this.notes,
    this.color = 0xFF2196F3, // Default Blue
    this.iconPoint = Icons
        .account_balance, // Default icon (e.g. account_balance) - MaterialIcons
  });

  @override
  List<Object?> get props => [
    id,
    name,
    initialBalance,
    currency,
    notes,
    createdAt,
    color,
    iconPoint,
  ];

  AccountModel copyWith({
    String? id,
    String? name,
    int? initialBalance,
    String? currency,
    String? notes,
    DateTime? createdAt,
    int? color,
    IconData? iconPoint,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      initialBalance: initialBalance ?? this.initialBalance,
      currency: currency ?? this.currency,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      color: color ?? this.color,
      iconPoint: iconPoint ?? this.iconPoint,
    );
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: json['id'] as String,
      name: json['name'] as String,
      initialBalance: json['initialBalance'] as int,
      currency: json['currency'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      notes: json['notes'] as String?,
      color: json['color'] as int? ?? 0xFF2196F3,
      iconPoint: IconData(
        json['iconPoint'] as int,
        fontFamily: 'MaterialIcons',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'initialBalance': initialBalance,
      'currency': currency,
      'createdAt': createdAt.toIso8601String(),
      'notes': notes,
      'color': color,
      'iconPoint': iconPoint.codePoint,
    };
  }
}
