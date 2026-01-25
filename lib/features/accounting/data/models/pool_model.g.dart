// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pool_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PoolModelAdapter extends TypeAdapter<PoolModel> {
  @override
  final int typeId = 5;

  @override
  PoolModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PoolModel(
      id: fields[0] as String,
      name: fields[1] as String,
      amount: (fields[2] as num).toInt(),
      startDate: fields[3] as DateTime,
      notes: fields[4] as String?,
      isFinished: fields[5] == null ? false : fields[5] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, PoolModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.startDate)
      ..writeByte(4)
      ..write(obj.notes)
      ..writeByte(5)
      ..write(obj.isFinished);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PoolModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
