import 'package:equatable/equatable.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/accounting/shared/data/models/hive_type_ids.dart';

enum ReminderKind { bill, birthday, general }

enum ReminderRepeat { once, daily, weekly, monthly, yearly }

/// Something to remember for me or for a person (bill, birthday, ...).
///
/// [personId] null means the reminder is mine ("أنا"). Marking it done only
/// records the date in [doneHistory]; it never touches accounts.
class ReminderModel extends Equatable {
  final String id;
  final String title;
  final ReminderKind kind;
  final ReminderRepeat repeat;

  /// Next due day (date part only matters).
  final DateTime dueDate;

  /// Day of month the reminder belongs to, so a monthly reminder on the 31st
  /// goes back to the 31st after a short month.
  final int anchorDay;

  /// Notification time, minutes after midnight.
  final int notifyMinutes;

  final String? personId;
  final int? amount; // piasters, display only
  final String? notes;
  final bool isActive;
  final List<DateTime> doneHistory;
  final DateTime? snoozedUntil;
  final DateTime createdAt;

  /// False for a plain task: it shows on the calendar but never notifies.
  final bool notify;

  /// Expenses recorded when this bill was marked paid (transaction ids).
  final List<String> paymentIds;

  /// Account and category of the last recorded payment, to prefill the next.
  final String? accountId;
  final String? categoryId;
  final String? subCategoryId;

  const ReminderModel({
    required this.id,
    required this.title,
    required this.kind,
    required this.repeat,
    required this.dueDate,
    required this.anchorDay,
    required this.createdAt,
    this.notifyMinutes = 9 * 60,
    this.personId,
    this.amount,
    this.notes,
    this.isActive = true,
    this.doneHistory = const [],
    this.snoozedUntil,
    this.notify = true,
    this.paymentIds = const [],
    this.accountId,
    this.categoryId,
    this.subCategoryId,
  });

  DateTime? get lastDoneAt => doneHistory.isEmpty ? null : doneHistory.last;

  /// When it should show up next: the snooze, if any, else the due date.
  DateTime get effectiveDate => snoozedUntil ?? dueDate;

  ReminderModel copyWith({
    String? title,
    ReminderKind? kind,
    ReminderRepeat? repeat,
    DateTime? dueDate,
    int? anchorDay,
    int? notifyMinutes,
    String? personId,
    bool clearPersonId = false,
    int? amount,
    bool clearAmount = false,
    String? notes,
    bool? isActive,
    List<DateTime>? doneHistory,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    bool? notify,
    List<String>? paymentIds,
    String? accountId,
    String? categoryId,
    String? subCategoryId,
  }) {
    return ReminderModel(
      id: id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      repeat: repeat ?? this.repeat,
      dueDate: dueDate ?? this.dueDate,
      anchorDay: anchorDay ?? this.anchorDay,
      notifyMinutes: notifyMinutes ?? this.notifyMinutes,
      personId: clearPersonId ? null : (personId ?? this.personId),
      amount: clearAmount ? null : (amount ?? this.amount),
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      doneHistory: doneHistory ?? this.doneHistory,
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
      createdAt: createdAt,
      notify: notify ?? this.notify,
      paymentIds: paymentIds ?? this.paymentIds,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      subCategoryId: subCategoryId ?? this.subCategoryId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    kind,
    repeat,
    dueDate,
    anchorDay,
    notifyMinutes,
    personId,
    amount,
    notes,
    isActive,
    doneHistory,
    snoozedUntil,
    createdAt,
    notify,
    paymentIds,
    accountId,
    categoryId,
    subCategoryId,
  ];

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    final due = DateTime.parse(json['dueDate'] as String);
    return ReminderModel(
      id: json['id'] as String,
      title: json['title'] as String,
      kind: ReminderKind.values.byName(json['kind'] as String),
      repeat: ReminderRepeat.values.byName(json['repeat'] as String),
      dueDate: due,
      anchorDay: json['anchorDay'] as int? ?? due.day,
      notifyMinutes: json['notifyMinutes'] as int? ?? 9 * 60,
      personId: json['personId'] as String?,
      amount: json['amount'] as int?,
      notes: json['notes'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      doneHistory: [
        for (final d in (json['doneHistory'] as List? ?? const []))
          DateTime.parse(d as String),
      ],
      snoozedUntil: json['snoozedUntil'] == null
          ? null
          : DateTime.parse(json['snoozedUntil'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      notify: json['notify'] as bool? ?? true,
      paymentIds: [
        for (final id in (json['paymentIds'] as List? ?? const []))
          id as String,
      ],
      accountId: json['accountId'] as String?,
      categoryId: json['categoryId'] as String?,
      subCategoryId: json['subCategoryId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'repeat': repeat.name,
    'dueDate': dueDate.toIso8601String(),
    'anchorDay': anchorDay,
    'notifyMinutes': notifyMinutes,
    'personId': personId,
    'amount': amount,
    'notes': notes,
    'isActive': isActive,
    'doneHistory': [for (final d in doneHistory) d.toIso8601String()],
    'snoozedUntil': snoozedUntil?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'notify': notify,
    'paymentIds': paymentIds,
    'accountId': accountId,
    'categoryId': categoryId,
    'subCategoryId': subCategoryId,
  };
}

/// Hand-written adapter: fields are stored as a JSON-like map so new optional
/// fields can be added without breaking existing boxes.
class ReminderModelAdapter extends TypeAdapter<ReminderModel> {
  @override
  final int typeId = AccountingHiveTypes.reminder;

  @override
  ReminderModel read(BinaryReader reader) {
    final map = (reader.readMap()).cast<String, dynamic>();
    return ReminderModel.fromJson(map);
  }

  @override
  void write(BinaryWriter writer, ReminderModel obj) {
    writer.writeMap(obj.toJson());
  }
}
