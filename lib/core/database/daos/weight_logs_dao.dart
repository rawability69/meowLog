import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/weight_logs_table.dart';

part 'weight_logs_dao.g.dart';

@DriftAccessor(tables: [WeightLogs])
class WeightLogsDao extends DatabaseAccessor<AppDatabase>
    with _$WeightLogsDaoMixin {
  WeightLogsDao(super.db);

  Stream<List<WeightLog>> watchWeightsForPet(String petId) {
    return (select(weightLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.recordedAtUtc)]))
        .watch();
  }

  Future<List<WeightLog>> getWeightsForPet(String petId) {
    return (select(weightLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.recordedAtUtc)]))
        .get();
  }

  Future<WeightLog?> getLatestWeightForPet(String petId) async {
    final rows = await (select(weightLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.recordedAtUtc)])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertWeightLog(WeightLogsCompanion entry) {
    return into(weightLogs).insert(entry);
  }

  Future<int> deleteWeightLog(String id) {
    return (delete(weightLogs)..where((t) => t.id.equals(id))).go();
  }
}
