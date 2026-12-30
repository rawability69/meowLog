import 'package:drift/drift.dart';
import 'package:pawlog/core/database/tables/symptom_logs_table.dart';

class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get symptomLogId =>
      text().references(SymptomLogs, #id, onDelete: KeyAction.cascade)();
  TextColumn get localFilePath => text()();
  TextColumn get mediaType => text()(); // 'image' | 'video'
  DateTimeColumn get createdAtUtc => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
