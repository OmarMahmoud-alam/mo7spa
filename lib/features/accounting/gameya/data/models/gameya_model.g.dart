// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gameya_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class GameyaModelAdapter extends TypeAdapter<GameyaModel> {
  @override
  final typeId = 7;

  @override
  GameyaModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GameyaModel(
      id: fields[0] as String,
      name: fields[1] as String,
      totalAmount: (fields[2] as num).toInt(),
      durationMonths: (fields[3] as num).toInt(),
      startDate: fields[6] as DateTime,
      createdAt: fields[10] as DateTime,
      myTurn: (fields[4] as num?)?.toInt(),
      receivedAmount: (fields[5] as num?)?.toInt(),
      isActive: fields[7] == null ? true : fields[7] as bool,
      notes: fields[8] as String?,
      accountId: fields[9] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, GameyaModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.totalAmount)
      ..writeByte(3)
      ..write(obj.durationMonths)
      ..writeByte(4)
      ..write(obj.myTurn)
      ..writeByte(5)
      ..write(obj.receivedAmount)
      ..writeByte(6)
      ..write(obj.startDate)
      ..writeByte(7)
      ..write(obj.isActive)
      ..writeByte(8)
      ..write(obj.notes)
      ..writeByte(9)
      ..write(obj.accountId)
      ..writeByte(10)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameyaModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
