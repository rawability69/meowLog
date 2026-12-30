import 'package:drift/drift.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';

class WeightLogs extends Table {
  TextColumn get id => text()();
  TextColumn get petId =>
      text().references(Pets, #id, onDelete: KeyAction.cascade)();
  RealColumn get weightKg => real()();
  IntColumn get bcsScore => integer().nullable()(); // 1..9
  DateTimeColumn get recordedAtUtc => dateTime()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
