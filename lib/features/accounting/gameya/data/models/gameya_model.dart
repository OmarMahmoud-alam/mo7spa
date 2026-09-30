import 'package:hive_ce/hive.dart';
import 'package:equatable/equatable.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

part 'gameya_model.g.dart';

@HiveType(typeId: AccountingHiveTypes.gameya)
class GameyaModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int totalAmount; // Total amount in cents

  @HiveField(3)
  final int durationMonths; // Duration in months

  @HiveField(4)
  final int? myTurn; // Optional: which month I receive (1-indexed), null for half-turn

  @HiveField(5)
  final int? receivedAmount; // Optional: actual amount received (can differ from total)

  @HiveField(6)
  final DateTime startDate;

  @HiveField(7)
  final bool isActive;

  @HiveField(8)
  final String? notes;

  @HiveField(9)
  final String? accountId; // Default account for payments

  @HiveField(10)
  final DateTime createdAt;

  const GameyaModel({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.durationMonths,
    required this.startDate,
    required this.createdAt,
    this.myTurn,
    this.receivedAmount,
    this.isActive = true,
    this.notes,
    this.accountId,
  });

  /// Monthly payment amount (calculated)
  int get monthlyPayment => totalAmount ~/ durationMonths;

  @override
  List<Object?> get props => [
    id,
    name,
    totalAmount,
    durationMonths,
    myTurn,
    receivedAmount,
    startDate,
    isActive,
    notes,
    accountId,
    createdAt,
  ];

  GameyaModel copyWith({
    String? id,
    String? name,
    int? totalAmount,
    int? durationMonths,
    int? myTurn,
    bool clearMyTurn = false,
    int? receivedAmount,
    bool clearReceivedAmount = false,
    DateTime? startDate,
    bool? isActive,
    String? notes,
    String? accountId,
    bool clearAccountId = false,
    DateTime? createdAt,
  }) {
    return GameyaModel(
      id: id ?? this.id,
      name: name ?? this.name,
      totalAmount: totalAmount ?? this.totalAmount,
      durationMonths: durationMonths ?? this.durationMonths,
      myTurn: clearMyTurn ? null : (myTurn ?? this.myTurn),
      receivedAmount: clearReceivedAmount
          ? null
          : (receivedAmount ?? this.receivedAmount),
      startDate: startDate ?? this.startDate,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory GameyaModel.fromJson(Map<String, dynamic> json) {
    return GameyaModel(
      id: json['id'] as String,
      name: json['name'] as String,
      totalAmount: json['totalAmount'] as int,
      durationMonths: json['durationMonths'] as int,
      myTurn: json['myTurn'] as int?,
      receivedAmount: json['receivedAmount'] as int?,
      startDate: DateTime.parse(json['startDate'] as String),
      isActive: json['isActive'] as bool? ?? true,
      notes: json['notes'] as String?,
      accountId: json['accountId'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'totalAmount': totalAmount,
      'durationMonths': durationMonths,
      'myTurn': myTurn,
      'receivedAmount': receivedAmount,
      'startDate': startDate.toIso8601String(),
      'isActive': isActive,
      'notes': notes,
      'accountId': accountId,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
