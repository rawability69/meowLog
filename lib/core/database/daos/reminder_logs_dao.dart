import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/medications_table.dart';
import 'package:pawlog/core/database/tables/reminder_logs_table.dart';

part 'reminder_logs_dao.g.dart';

@DriftAccessor(tables: [ReminderLogs, Medications])
class ReminderLogsDao extends DatabaseAccessor<AppDatabase>
    with _$ReminderLogsDaoMixin {
  ReminderLogsDao(super.db);

  Stream<List<ReminderLog>> watchLogsForPet(String petId) {
    return (select(reminderLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)]))
        .watch();
  }

  Future<List<ReminderLog>> getLogsForPet(String petId) {
    return (select(reminderLogs)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)]))
        .get();
  }

  Future<List<ReminderLog>> getLogsForMedication(String medicationId) {
    return (select(reminderLogs)
          ..where((t) => t.medicationId.equals(medicationId))
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)]))
        .get();
  }

  Stream<List<ReminderLog>> watchLogsForPetInRange(
    String petId,
    DateTime startUtc,
    DateTime endUtc,
  ) {
    return (select(reminderLogs)
          ..where(
            (t) =>
                t.petId.equals(petId) &
                t.scheduledAtUtc.isBiggerOrEqualValue(startUtc.toUtc()) &
                t.scheduledAtUtc.isSmallerThanValue(endUtc.toUtc()),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)]))
        .watch();
  }

  Future<List<ReminderLog>> getLogsForPetInRange(
    String petId,
    DateTime startUtc,
    DateTime endUtc,
  ) {
    return (select(reminderLogs)
          ..where(
            (t) =>
                t.petId.equals(petId) &
                t.scheduledAtUtc.isBiggerOrEqualValue(startUtc.toUtc()) &
                t.scheduledAtUtc.isSmallerThanValue(endUtc.toUtc()),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)]))
        .get();
  }

  Future<void> insertLog(ReminderLogsCompanion entry) {
    return into(reminderLogs).insert(entry);
  }

  Future<int> deleteLog(String id) {
    return (delete(reminderLogs)..where((t) => t.id.equals(id))).go();
  }

  /// Logs a medication dose action and decrements stock by 1 (clamped at 0)
  /// ONLY when [entry.status] is `'taken'`.
  /// `'skipped'` and `'snoozed'` do NOT decrement stock.
  Future<int?> logDoseAndUpdateStock(ReminderLogsCompanion entry) {
    return transaction(() async {
      await into(reminderLogs).insert(entry);
      if (entry.status.present && entry.status.value == 'taken') {
        return db.medicationsDao.decrementStock(entry.medicationId.value);
      }
      final med = await db.medicationsDao
          .getMedicationById(entry.medicationId.value);
      return med?.stockRemaining;
    });
  }

  /// Returns the most recent `'taken'` log for [medicationId] that occurred
  /// strictly within [minDoseGapMinutes] of [referenceTimeUtc], or null if safe.
  Future<ReminderLog?> findRecentTakenLog({
    required String medicationId,
    required DateTime referenceTimeUtc,
    required int minDoseGapMinutes,
  }) async {
    if (minDoseGapMinutes <= 0) return null;
    final ref = referenceTimeUtc.toUtc();
    final windowStart = ref.subtract(Duration(minutes: minDoseGapMinutes));

    final candidates = await (select(reminderLogs)
          ..where(
            (t) =>
                t.medicationId.equals(medicationId) &
                t.status.equals('taken') &
                t.actionAtUtc.isBiggerThanValue(windowStart) &
                t.actionAtUtc.isSmallerOrEqualValue(ref),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.actionAtUtc)])
          ..limit(1))
        .get();

    return candidates.isEmpty ? null : candidates.first;
  }
}
