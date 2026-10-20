import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What kind of secret an entry holds.
enum VaultEntryType {
  password('باسورد', LucideIcons.keyRound),
  wifi('واي فاي', LucideIcons.wifi),
  security('أمان', LucideIcons.shieldCheck),
  transfer('تحويل', LucideIcons.landmark),
  card('كارت', LucideIcons.creditCard),
  document('وثيقة', LucideIcons.fileText),
  pin('كود', LucideIcons.squareAsterisk),
  general('عام', LucideIcons.lock);

  final String arabicLabel;
  final IconData icon;
  const VaultEntryType(this.arabicLabel, this.icon);

  static VaultEntryType fromName(String? name) => VaultEntryType.values
      .firstWhere((t) => t.name == name, orElse: () => VaultEntryType.general);
}

// None of these classes print their values: secrets must never reach logs.

/// One labelled value; [secret] values are masked in the UI.
class VaultField extends Equatable {
  final String label;
  final String value;
  final bool secret;

  const VaultField({required this.label, this.value = '', this.secret = false});

  VaultField copyWith({String? label, String? value, bool? secret}) =>
      VaultField(
        label: label ?? this.label,
        value: value ?? this.value,
        secret: secret ?? this.secret,
      );

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'secret': secret,
  };

  factory VaultField.fromJson(Map<String, dynamic> json) => VaultField(
    label: json['label'] as String? ?? '',
    value: json['value'] as String? ?? '',
    secret: json['secret'] as bool? ?? false,
  );

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [label, value, secret];
}

/// The part of an entry shown in the list (encrypted with the master key).
class VaultEntryHeader extends Equatable {
  final VaultEntryType type;
  final String title;
  final String? owner;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VaultEntryHeader({
    required this.type,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.owner,
  });

  VaultEntryHeader copyWith({
    VaultEntryType? type,
    String? title,
    String? owner,
    DateTime? updatedAt,
  }) => VaultEntryHeader(
    type: type ?? this.type,
    title: title ?? this.title,
    owner: owner ?? this.owner,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'title': title,
    'owner': owner,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory VaultEntryHeader.fromJson(Map<String, dynamic> json) =>
      VaultEntryHeader(
        type: VaultEntryType.fromName(json['type'] as String?),
        title: json['title'] as String? ?? '',
        owner: json['owner'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [type, title, owner, createdAt, updatedAt];
}

/// The sensitive part of an entry (fields and notes).
class VaultEntryBody extends Equatable {
  final List<VaultField> fields;
  final String? notes;

  const VaultEntryBody({this.fields = const [], this.notes});

  Map<String, dynamic> toJson() => {
    'fields': fields.map((f) => f.toJson()).toList(),
    'notes': notes,
  };

  factory VaultEntryBody.fromJson(Map<String, dynamic> json) => VaultEntryBody(
    fields: [
      for (final f in (json['fields'] as List? ?? const []))
        VaultField.fromJson(Map<String, dynamic>.from(f as Map)),
    ],
    notes: json['notes'] as String?,
  );

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [fields, notes];
}

/// A row in the vault list.
class VaultListItem extends Equatable {
  final String id;
  final VaultEntryHeader header;

  /// True when opening needs the entry's own extra password too.
  final bool hasExtraLock;

  const VaultListItem({
    required this.id,
    required this.header,
    this.hasExtraLock = false,
  });

  @override
  bool? get stringify => false;

  @override
  List<Object?> get props => [id, header, hasExtraLock];
}
