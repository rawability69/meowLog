import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/medications_table.dart';

part 'medications_dao.g.dart';

@DriftAccessor(tables: [Medications])
class MedicationsDao extends DatabaseAccessor<AppDatabase>
    with _$MedicationsDaoMixin {
  MedicationsDao(super.db);

  Stream<List<Medication>> watchMedicationsForPet(
    String petId, {
    bool activeOnly = false,
  }) {
    final query = select(medications)..where((t) => t.petId.equals(petId));
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch();
  }

  Future<List<Medication>> getMedicationsForPet(
    String petId, {
    bool activeOnly = false,
  }) {
    final query = select(medications)..where((t) => t.petId.equals(petId));
    if (activeOnly) {
      query.where((t) => t.isActive.equals(true));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.get();
  }

  Future<Medication?> getMedicationById(String id) {
    return (select(medications)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertMedication(MedicationsCompanion entry) {
    return into(medications).insert(entry);
  }

  Future<bool> updateMedication(MedicationsCompanion entry) async {
    final rows = await (update(medications)
          ..where((t) => t.id.equals(entry.id.value)))
        .write(entry);
    return rows > 0;
  }

  Future<int> deleteMedication(String id) {
    return (delete(medications)..where((t) => t.id.equals(id))).go();
  }

  Future<int?> decrementStock(String medicationId) async {
    final med = await getMedicationById(medicationId);
    if (med == null || med.stockRemaining == null) {
      return med?.stockRemaining;
    }
    final nextStock = math.max(0, med.stockRemaining! - 1);
    await (update(medications)..where((t) => t.id.equals(medicationId))).write(
      MedicationsCompanion(stockRemaining: Value(nextStock)),
    );
    return nextStock;
  }

  Future<void> setActive(String medicationId, bool isActive) async {
    await (update(medications)..where((t) => t.id.equals(medicationId))).write(
      MedicationsCompanion(isActive: Value(isActive)),
    );
  }
}
