// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_split_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TransactionSplitAdapter extends TypeAdapter<TransactionSplit> {
  @override
  final int typeId = 8;

  @override
  TransactionSplit read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TransactionSplit(
      accountId: fields[0] as String,
      amount: (fields[1] as num).toInt(),
      expenseAmount: fields[2] == null ? 0 : (fields[2] as num).toInt(),
      isPercentageExpense: fields[3] as bool?,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionSplit obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.accountId)
      ..writeByte(1)
      ..write(obj.amount)
      ..writeByte(2)
      ..write(obj.expenseAmount)
      ..writeByte(3)
      ..write(obj.isPercentageExpense);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionSplitAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
