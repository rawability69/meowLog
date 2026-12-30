import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/symptom_logs_table.dart';

part 'symptom_logs_dao.g.dart';

@DriftAccessor(tables: [SymptomLogs])
class SymptomLogsDao extends DatabaseAccessor<AppDatabase>
    with _$SymptomLogsDaoMixin {
  SymptomLogsDao(super.db);

  Stream<List<SymptomLog>> watchSymptomsForPet(String petId) {
    return (select(symptomLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAtUtc)]))
        .watch();
  }

  Future<List<SymptomLog>> getSymptomsForPet(String petId) {
    return (select(symptomLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAtUtc)]))
        .get();
  }

  Future<SymptomLog?> getSymptomById(String id) {
    return (select(symptomLogs)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertSymptom(SymptomLogsCompanion entry) {
    return into(symptomLogs).insert(entry);
  }

  Future<bool> updateSymptom(SymptomLogsCompanion entry) async {
    final rows = await (update(symptomLogs)
          ..where((t) => t.id.equals(entry.id.value)))
        .write(entry);
    return rows > 0;
  }

  Future<int> deleteSymptom(String id) {
    return (delete(symptomLogs)..where((t) => t.id.equals(id))).go();
  }
}
