// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TransactionModelAdapter extends TypeAdapter<TransactionModel> {
  @override
  final typeId = 1;

  @override
  TransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TransactionModel(
      id: fields[0] as String,
      type: fields[1] as TransactionType,
      amount: (fields[2] as num).toInt(),
      date: fields[3] as DateTime,
      createdAt: fields[10] as DateTime,
      fromAccountId: fields[4] as String?,
      toAccountId: fields[5] as String?,
      poolId: fields[6] as String?,
      categoryId: fields[7] as String?,
      subCategoryId: fields[8] as String?,
      note: fields[9] as String?,
      relatedTransactionId: fields[11] as String?,
      loanTitle: fields[12] as String?,
      expenseAmount: fields[13] == null ? 0 : (fields[13] as num).toInt(),
      gameyaId: fields[14] as String?,
      fromSplits: (fields[15] as List?)?.cast<TransactionSplit>(),
      toSplits: (fields[16] as List?)?.cast<TransactionSplit>(),
      personId: fields[17] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionModel obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.date)
      ..writeByte(4)
      ..write(obj.fromAccountId)
      ..writeByte(5)
      ..write(obj.toAccountId)
      ..writeByte(6)
      ..write(obj.poolId)
      ..writeByte(7)
      ..write(obj.categoryId)
      ..writeByte(8)
      ..write(obj.subCategoryId)
      ..writeByte(9)
      ..write(obj.note)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.relatedTransactionId)
      ..writeByte(12)
      ..write(obj.loanTitle)
      ..writeByte(13)
      ..write(obj.expenseAmount)
      ..writeByte(14)
      ..write(obj.gameyaId)
      ..writeByte(15)
      ..write(obj.fromSplits)
      ..writeByte(16)
      ..write(obj.toSplits)
      ..writeByte(17)
      ..write(obj.personId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TransactionTypeAdapter extends TypeAdapter<TransactionType> {
  @override
  final typeId = 6;

  @override
  TransactionType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TransactionType.pay;
      case 1:
        return TransactionType.gain;
      case 2:
        return TransactionType.giveLoan;
      case 3:
        return TransactionType.getLoan;
      case 4:
        return TransactionType.accountTransfer;
      case 5:
        return TransactionType.poolToAccountTransfer;
      case 6:
        return TransactionType.accountToPoolTransfer;
      case 7:
        return TransactionType.repayLoan;
      case 8:
        return TransactionType.collectLoan;
      case 9:
        return TransactionType.gameyaPayment;
      case 10:
        return TransactionType.gameyaIncome;
      case 11:
        return TransactionType.loanOffset;
      default:
        return TransactionType.pay;
    }
  }

  @override
  void write(BinaryWriter writer, TransactionType obj) {
    switch (obj) {
      case TransactionType.pay:
        writer.writeByte(0);
      case TransactionType.gain:
        writer.writeByte(1);
      case TransactionType.giveLoan:
        writer.writeByte(2);
      case TransactionType.getLoan:
        writer.writeByte(3);
      case TransactionType.accountTransfer:
        writer.writeByte(4);
      case TransactionType.poolToAccountTransfer:
        writer.writeByte(5);
      case TransactionType.accountToPoolTransfer:
        writer.writeByte(6);
      case TransactionType.repayLoan:
        writer.writeByte(7);
      case TransactionType.collectLoan:
        writer.writeByte(8);
      case TransactionType.gameyaPayment:
        writer.writeByte(9);
      case TransactionType.gameyaIncome:
        writer.writeByte(10);
      case TransactionType.loanOffset:
        writer.writeByte(11);
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
