import 'package:drift/drift.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';

class SymptomLogs extends Table {
  TextColumn get id => text()();
  TextColumn get petId =>
      text().references(Pets, #id, onDelete: KeyAction.cascade)();
  // 'general' | 'epilepsy' | 'diabetes' | 'gi'
  TextColumn get templateType => text()();
  TextColumn get symptomName => text()();
  IntColumn get severity => integer()(); // 1..5
  // 'better' | 'unchanged' | 'worse' | 'resolved'
  TextColumn get trend => text()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  BoolColumn get isUrgent => boolean().withDefault(const Constant(false))();
  RealColumn get numericValue => real().nullable()();
  TextColumn get numericUnit => text().nullable()();
  DateTimeColumn get occurredAtUtc => dateTime()();
  DateTimeColumn get endedAtUtc => dateTime().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
