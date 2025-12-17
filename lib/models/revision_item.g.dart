// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'revision_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RevisionItemAdapter extends TypeAdapter<RevisionItem> {
  @override
  final int typeId = 0;

  @override
  RevisionItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RevisionItem(
      id: fields[0] as String,
      subject: fields[1] as String,
      chaptersCount: fields[3] as int,
      totalAvailableTimeHours: fields[2] as double,
      deadline: fields[4] as DateTime,
      completedChapters: fields[5] as int,
      createdAt: fields[6] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, RevisionItem obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.subject)
      ..writeByte(2)
      ..write(obj.totalAvailableTimeHours)
      ..writeByte(3)
      ..write(obj.chaptersCount)
      ..writeByte(4)
      ..write(obj.deadline)
      ..writeByte(5)
      ..write(obj.completedChapters)
      ..writeByte(6)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RevisionItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
