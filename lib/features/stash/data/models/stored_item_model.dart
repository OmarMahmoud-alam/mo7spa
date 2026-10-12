import 'package:equatable/equatable.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

/// Where I put something ("التابلت" → "في الدولاب").
class StoredItemModel extends Equatable {
  final String id;
  final String name;
  final String location;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Earlier locations, oldest first.
  final List<String> history;

  const StoredItemModel({
    required this.id,
    required this.name,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.history = const [],
  });

  /// Moves the item to [newLocation], remembering where it was.
  StoredItemModel moveTo(String newLocation, DateTime now) {
    final moved = newLocation.trim() != location.trim();
    return copyWith(
      location: newLocation,
      updatedAt: now,
      history: moved ? [...history, location] : history,
    );
  }

  StoredItemModel copyWith({
    String? name,
    String? location,
    String? notes,
    DateTime? updatedAt,
    List<String>? history,
  }) {
    return StoredItemModel(
      id: id,
      name: name ?? this.name,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      history: history ?? this.history,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    location,
    notes,
    createdAt,
    updatedAt,
    history,
  ];

  factory StoredItemModel.fromJson(Map<String, dynamic> json) {
    return StoredItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      history: [
        for (final h in (json['history'] as List? ?? const [])) h as String,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'history': history,
  };
}

/// Hand-written adapter storing the JSON map, so fields can be added later.
class StoredItemModelAdapter extends TypeAdapter<StoredItemModel> {
  @override
  final int typeId = AccountingHiveTypes.storedItem;

  @override
  StoredItemModel read(BinaryReader reader) =>
      StoredItemModel.fromJson(reader.readMap().cast<String, dynamic>());

  @override
  void write(BinaryWriter writer, StoredItemModel obj) =>
      writer.writeMap(obj.toJson());
}
