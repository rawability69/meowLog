import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/domain/adherence_calculator.dart';
import 'package:pawlog/features/medications/domain/medication_logic.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/medications/domain/today_dose_item.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return LocalNotificationService();
});

final clockProvider = Provider<DateTime Function()>((ref) {
  return () => DateTime.now().toUtc();
});

final activePetMedicationsProvider = StreamProvider<List<Medication>>((ref) {
  final pet = ref.watch(activePetProvider);
  if (pet == null) return Stream.value(const []);
  final db = ref.watch(appDatabaseProvider);
  return db.medicationsDao.watchMedicationsForPet(pet.id);
});

final activePetReminderLogsProvider = StreamProvider<List<ReminderLog>>((ref) {
  final pet = ref.watch(activePetProvider);
  if (pet == null) return Stream.value(const []);
  final db = ref.watch(appDatabaseProvider);
  return db.reminderLogsDao.watchLogsForPet(pet.id);
});

final todayDoseItemsProvider = Provider<List<TodayDoseItem>>((ref) {
  final meds =
      ref.watch(activePetMedicationsProvider).asData?.value ?? const [];
  final logs =
      ref.watch(activePetReminderLogsProvider).asData?.value ?? const [];
  final nowUtc = ref.watch(clockProvider)().toUtc();
  final todayStart = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day);
  final todayEnd = todayStart.add(const Duration(days: 1));

  final todayLogs = logs
      .where(
        (l) =>
            !l.scheduledAtUtc.toUtc().isBefore(todayStart) &&
            l.scheduledAtUtc.toUtc().isBefore(todayEnd),
      )
      .toList();

  final items = <TodayDoseItem>[];

  for (final med in meds) {
    if (!med.isActive) continue;
    final daysLeft = MedicationLogic.estimatedDaysRemaining(
      stockRemaining: med.stockRemaining,
      scheduleType: med.scheduleType,
      scheduleConfigJson: med.scheduleConfigJson,
    );
    final lowStock = MedicationLogic.isLowStock(
      stockRemaining: med.stockRemaining,
      lowStockThreshold: med.lowStockThreshold,
    );

    if (med.scheduleType == ScheduleType.asNeeded) {
      final medTodayLogs =
          todayLogs.where((l) => l.medicationId == med.id).toList();
      items.add(
        TodayDoseItem(
          medication: med,
          scheduledAtUtc: nowUtc,
          isAsNeeded: true,
          latestLog: medTodayLogs.isEmpty ? null : medTodayLogs.first,
          estimatedDaysRemaining: daysLeft,
          isLowStock: lowStock,
        ),
      );
      continue;
    }

    final config = ScheduleConfig.fromJsonString(med.scheduleConfigJson);
    final slots = config.scheduledSlotsForUtcDay(
      utcDay: todayStart,
      scheduleType: med.scheduleType,
      startDateUtc: med.startDateUtc,
      endDateUtc: med.endDateUtc,
    );

    for (final slot in slots) {
      ReminderLog? matchedLog;
      for (final log in todayLogs) {
        if (log.medicationId == med.id &&
            log.scheduledAtUtc.toUtc().difference(slot).inMinutes.abs() <= 1) {
          matchedLog = log;
          break;
        }
      }
      items.add(
        TodayDoseItem(
          medication: med,
          scheduledAtUtc: slot,
          isAsNeeded: false,
          latestLog: matchedLog,
          estimatedDaysRemaining: daysLeft,
          isLowStock: lowStock,
        ),
      );
    }
  }

  items.sort((a, b) {
    if (a.isAsNeeded != b.isAsNeeded) return a.isAsNeeded ? 1 : -1;
    return a.scheduledAtUtc.compareTo(b.scheduledAtUtc);
  });

  return items;
});

final adherenceSummaryProvider = Provider<AdherenceSummary>((ref) {
  final meds =
      ref.watch(activePetMedicationsProvider).asData?.value ?? const [];
  final logs =
      ref.watch(activePetReminderLogsProvider).asData?.value ?? const [];
  final nowUtc = ref.watch(clockProvider)().toUtc();

  return AdherenceCalculator.calculate(
    medications: meds,
    logs: logs,
    todayUtc: nowUtc,
  );
});

final medicationActionsProvider = Provider<MedicationActions>((ref) {
  return MedicationActions(ref);
});

class MedicationActions {
  MedicationActions(this._ref);

  final Ref _ref;

  AppDatabase get _db => _ref.read(appDatabaseProvider);
  NotificationService get _notifications =>
      _ref.read(notificationServiceProvider);
  DateTime _nowUtc() => _ref.read(clockProvider)().toUtc();

  Future<String> createMedication({
    required String petId,
    required String name,
    required String dosage,
    required String scheduleType,
    required ScheduleConfig scheduleConfig,
    required DateTime startDateUtc,
    DateTime? endDateUtc,
    int? stockRemaining,
    int? lowStockThreshold,
    int minDoseGapMinutes = 120,
    bool allowSnooze = true,
    bool isActive = true,
    String? notes,
  }) async {
    final id = _uuid.v4();
    await _db.medicationsDao.insertMedication(
      MedicationsCompanion.insert(
        id: id,
        petId: petId,
        name: name.trim(),
        dosage: dosage.trim(),
        scheduleType: scheduleType,
        scheduleConfigJson: Value(scheduleConfig.toJsonString()),
        startDateUtc: startDateUtc.toUtc(),
        endDateUtc: Value(endDateUtc?.toUtc()),
        stockRemaining: Value(stockRemaining),
        lowStockThreshold: Value(lowStockThreshold),
        minDoseGapMinutes: Value(minDoseGapMinutes),
        allowSnooze: Value(allowSnooze),
        isActive: Value(isActive),
        notes: Value(_nullIfBlank(notes)),
      ),
    );
    await _scheduleNextReminders(
      medId: id,
      name: name.trim(),
      dosage: dosage.trim(),
      scheduleType: scheduleType,
      config: scheduleConfig,
      startDateUtc: startDateUtc.toUtc(),
      endDateUtc: endDateUtc?.toUtc(),
      isActive: isActive,
    );
    return id;
  }

  Future<void> updateMedication({
    required String id,
    required String name,
    required String dosage,
    required String scheduleType,
    required ScheduleConfig scheduleConfig,
    required DateTime startDateUtc,
    DateTime? endDateUtc,
    int? stockRemaining,
    int? lowStockThreshold,
    int minDoseGapMinutes = 120,
    bool allowSnooze = true,
    bool isActive = true,
    String? notes,
  }) async {
    await _db.medicationsDao.updateMedication(
      MedicationsCompanion(
        id: Value(id),
        name: Value(name.trim()),
        dosage: Value(dosage.trim()),
        scheduleType: Value(scheduleType),
        scheduleConfigJson: Value(scheduleConfig.toJsonString()),
        startDateUtc: Value(startDateUtc.toUtc()),
        endDateUtc: Value(endDateUtc?.toUtc()),
        stockRemaining: Value(stockRemaining),
        lowStockThreshold: Value(lowStockThreshold),
        minDoseGapMinutes: Value(minDoseGapMinutes),
        allowSnooze: Value(allowSnooze),
        isActive: Value(isActive),
        notes: Value(_nullIfBlank(notes)),
      ),
    );
    await _scheduleNextReminders(
      medId: id,
      name: name.trim(),
      dosage: dosage.trim(),
      scheduleType: scheduleType,
      config: scheduleConfig,
      startDateUtc: startDateUtc.toUtc(),
      endDateUtc: endDateUtc?.toUtc(),
      isActive: isActive,
    );
  }

  Future<void> deleteMedication(String id) async {
    await _db.medicationsDao.deleteMedication(id);
    await _notifications.cancelNotification(id.hashCode & 0x7fffffff);
  }

  Future<ReminderLog?> checkDoubleDoseRisk(Medication medication) {
    return _db.reminderLogsDao.findRecentTakenLog(
      medicationId: medication.id,
      referenceTimeUtc: _nowUtc(),
      minDoseGapMinutes: medication.minDoseGapMinutes,
    );
  }

  Future<int?> logDose({
    required Medication medication,
    required DateTime scheduledAtUtc,
    required String status, // 'taken' | 'skipped' | 'snoozed'
    String? note,
  }) async {
    final now = _nowUtc();
    final remaining = await _db.reminderLogsDao.logDoseAndUpdateStock(
      ReminderLogsCompanion.insert(
        id: _uuid.v4(),
        medicationId: medication.id,
        petId: medication.petId,
        scheduledAtUtc: scheduledAtUtc.toUtc(),
        actionAtUtc: now,
        status: status,
        note: Value(_nullIfBlank(note)),
      ),
    );

    if (status == 'snoozed' && medication.allowSnooze) {
      await _notifications.scheduleSnoozeReminder(
        notificationId:
            ('${medication.id}_snooze').hashCode & 0x7fffffff,
        title: 'Snoozed: ${medication.name}',
        body: 'Time to give ${medication.dosage}',
        delay: const Duration(minutes: 15),
        payload: medication.id,
      );
    }

    return remaining;
  }

  Future<void> _scheduleNextReminders({
    required String medId,
    required String name,
    required String dosage,
    required String scheduleType,
    required ScheduleConfig config,
    required DateTime startDateUtc,
    DateTime? endDateUtc,
    required bool isActive,
  }) async {
    if (!isActive || scheduleType == ScheduleType.asNeeded) return;
    final now = _nowUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final slots = config.scheduledSlotsForUtcDay(
      utcDay: today,
      scheduleType: scheduleType,
      startDateUtc: startDateUtc,
      endDateUtc: endDateUtc,
    );
    for (int i = 0; i < slots.length; i++) {
      final slot = slots[i];
      if (slot.isAfter(now)) {
        await _notifications.scheduleDoseReminder(
          notificationId: ('$medId:$i').hashCode & 0x7fffffff,
          title: 'Medication Reminder: $name',
          body: 'Scheduled dose: $dosage',
          scheduledAtUtc: slot,
          payload: medId,
        );
      }
    }
  }

  String? _nullIfBlank(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
