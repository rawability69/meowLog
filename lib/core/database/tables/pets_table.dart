import 'package:drift/drift.dart';

class Pets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get species => text()(); // 'dog' | 'cat' | 'other'
  TextColumn get breed => text().nullable()();
  DateTimeColumn get birthDate => dateTime().nullable()();
  RealColumn get weightKg => real().nullable()();
  TextColumn get microchipId => text().nullable()();
  TextColumn get allergiesJson => text().withDefault(const Constant('[]'))();
  TextColumn get conditionsJson => text().withDefault(const Constant('[]'))();
  TextColumn get vetName => text().nullable()();
  TextColumn get vetPhone => text().nullable()();
  DateTimeColumn get createdAtUtc => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
