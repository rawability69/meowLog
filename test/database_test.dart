import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedPet(String id, {String name = 'Luna'}) async {
    await db.petsDao.insertPet(
      PetsCompanion.insert(
        id: id,
        name: name,
        species: 'dog',
        breed: const Value('Border Collie'),
        weightKg: const Value(18.5),
        microchipId: const Value('985112001234567'),
        allergiesJson: Value(JsonListCodec.encode(['Chicken', 'Pollen'])),
        conditionsJson: Value(JsonListCodec.encode(['Epilepsy'])),
        vetName: const Value('Dr. Smith'),
        vetPhone: const Value('+1-555-0100'),
        createdAtUtc: DateTime.utc(2026, 1, 1),
      ),
    );
  }

  group('CRUD across all 6 Drift tables', () {
    test('pets CRUD', () async {
      await seedPet('pet-1', name: 'Luna');
      final fetched = await db.petsDao.getPetById('pet-1');
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Luna');
      expect(JsonListCodec.decode(fetched.allergiesJson), ['Chicken', 'Pollen']);

      await db.petsDao.updatePet(
        const PetsCompanion(
          id: Value('pet-1'),
          name: Value('Luna Updated'),
          weightKg: Value(19.0),
        ),
      );
      final updated = await db.petsDao.getPetById('pet-1');
      expect(updated!.name, 'Luna Updated');
      expect(updated.weightKg, 19.0);

      await db.petsDao.deletePet('pet-1');
      expect(await db.petsDao.getPetById('pet-1'), isNull);
    });

    test('medications, reminder_logs, symptom_logs, attachments, weight_logs CRUD', () async {
      await seedPet('pet-1');

      await db.medicationsDao.insertMedication(
        MedicationsCompanion.insert(
          id: 'med-1',
          petId: 'pet-1',
          name: 'Levetiracetam',
          dosage: '250mg',
          scheduleType: 'daily',
          scheduleConfigJson: const Value('{"times":["08:00","20:00"]}'),
          startDateUtc: DateTime.utc(2026, 1, 1),
          stockRemaining: const Value(30),
          lowStockThreshold: const Value(5),
        ),
      );
      final med = await db.medicationsDao.getMedicationById('med-1');
      expect(med, isNotNull);
      expect(med!.minDoseGapMinutes, 120);
      expect(med.allowSnooze, isTrue);
      expect(med.isActive, isTrue);

      await db.reminderLogsDao.insertLog(
        ReminderLogsCompanion.insert(
          id: 'log-1',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 2, 8),
          actionAtUtc: DateTime.utc(2026, 1, 2, 8, 5),
          status: 'taken',
        ),
      );
      expect((await db.reminderLogsDao.getLogsForPet('pet-1')).length, 1);

      await db.symptomLogsDao.insertSymptom(
        SymptomLogsCompanion.insert(
          id: 'sym-1',
          petId: 'pet-1',
          templateType: 'epilepsy',
          symptomName: 'Focal seizure',
          severity: 4,
          trend: 'unchanged',
          isUrgent: const Value(true),
          numericValue: const Value(45.0),
          numericUnit: const Value('seconds'),
          occurredAtUtc: DateTime.utc(2026, 1, 2, 10),
        ),
      );
      final sym = await db.symptomLogsDao.getSymptomById('sym-1');
      expect(sym, isNotNull);
      expect(sym!.isUrgent, isTrue);

      await db.attachmentsDao.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'att-1',
          symptomLogId: 'sym-1',
          localFilePath: '/tmp/seizure_clip.mp4',
          mediaType: 'video',
          createdAtUtc: DateTime.utc(2026, 1, 2, 10, 1),
        ),
      );
      expect((await db.attachmentsDao.getAttachmentsForSymptom('sym-1')).length, 1);

      await db.weightLogsDao.insertWeightLog(
        WeightLogsCompanion.insert(
          id: 'wt-1',
          petId: 'pet-1',
          weightKg: 18.5,
          bcsScore: const Value(5),
          recordedAtUtc: DateTime.utc(2026, 1, 2, 12),
        ),
      );
      final latestWeight = await db.weightLogsDao.getLatestWeightForPet('pet-1');
      expect(latestWeight, isNotNull);
      expect(latestWeight!.weightKg, 18.5);
      expect(latestWeight.bcsScore, 5);
    });
  });

  group('Cascade deletes', () {
    test('deleting a pet cascades to all child tables including attachments', () async {
      await seedPet('pet-1');
      await db.medicationsDao.insertMedication(
        MedicationsCompanion.insert(
          id: 'med-1',
          petId: 'pet-1',
          name: 'Apoquel',
          dosage: '16mg',
          scheduleType: 'daily',
          startDateUtc: DateTime.utc(2026, 1, 1),
        ),
      );
      await db.reminderLogsDao.insertLog(
        ReminderLogsCompanion.insert(
          id: 'log-1',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 8),
          actionAtUtc: DateTime.utc(2026, 1, 1, 8),
          status: 'taken',
        ),
      );
      await db.symptomLogsDao.insertSymptom(
        SymptomLogsCompanion.insert(
          id: 'sym-1',
          petId: 'pet-1',
          templateType: 'gi',
          symptomName: 'Vomiting',
          severity: 3,
          trend: 'worse',
          occurredAtUtc: DateTime.utc(2026, 1, 1, 9),
        ),
      );
      await db.attachmentsDao.insertAttachment(
        AttachmentsCompanion.insert(
          id: 'att-1',
          symptomLogId: 'sym-1',
          localFilePath: '/local/photo.jpg',
          mediaType: 'image',
          createdAtUtc: DateTime.utc(2026, 1, 1, 9, 5),
        ),
      );
      await db.weightLogsDao.insertWeightLog(
        WeightLogsCompanion.insert(
          id: 'wt-1',
          petId: 'pet-1',
          weightKg: 18.0,
          recordedAtUtc: DateTime.utc(2026, 1, 1, 10),
        ),
      );

      await db.petsDao.deletePet('pet-1');

      expect(await db.medicationsDao.getMedicationsForPet('pet-1'), isEmpty);
      expect(await db.reminderLogsDao.getLogsForPet('pet-1'), isEmpty);
      expect(await db.symptomLogsDao.getSymptomsForPet('pet-1'), isEmpty);
      expect(await db.attachmentsDao.getAllAttachments(), isEmpty);
      expect(await db.weightLogsDao.getWeightsForPet('pet-1'), isEmpty);
    });

    test('deleting a medication cascades to its reminder logs', () async {
      await seedPet('pet-1');
      await db.medicationsDao.insertMedication(
        MedicationsCompanion.insert(
          id: 'med-1',
          petId: 'pet-1',
          name: 'Vetmedin',
          dosage: '5mg',
          scheduleType: 'daily',
          startDateUtc: DateTime.utc(2026, 1, 1),
        ),
      );
      await db.reminderLogsDao.insertLog(
        ReminderLogsCompanion.insert(
          id: 'log-1',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 8),
          actionAtUtc: DateTime.utc(2026, 1, 1, 8),
          status: 'taken',
        ),
      );

      await db.medicationsDao.deleteMedication('med-1');
      expect(await db.reminderLogsDao.getLogsForMedication('med-1'), isEmpty);
    });
  });

  group('Stock decrement & double-dose check', () {
    test('taken decrements stock clamped at 0; skipped/snoozed do not decrement', () async {
      await seedPet('pet-1');
      await db.medicationsDao.insertMedication(
        MedicationsCompanion.insert(
          id: 'med-1',
          petId: 'pet-1',
          name: 'Insulin',
          dosage: '2 units',
          scheduleType: 'daily',
          startDateUtc: DateTime.utc(2026, 1, 1),
          stockRemaining: const Value(2),
          lowStockThreshold: const Value(1),
        ),
      );

      // Skipped -> stock stays 2
      final afterSkip = await db.reminderLogsDao.logDoseAndUpdateStock(
        ReminderLogsCompanion.insert(
          id: 'log-skip',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 8),
          actionAtUtc: DateTime.utc(2026, 1, 1, 8),
          status: 'skipped',
          note: const Value('Refused food'),
        ),
      );
      expect(afterSkip, 2);

      // Snoozed -> stock stays 2
      final afterSnooze = await db.reminderLogsDao.logDoseAndUpdateStock(
        ReminderLogsCompanion.insert(
          id: 'log-snooze',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 8),
          actionAtUtc: DateTime.utc(2026, 1, 1, 8, 5),
          status: 'snoozed',
        ),
      );
      expect(afterSnooze, 2);

      // Taken #1 -> stock becomes 1
      final afterTaken1 = await db.reminderLogsDao.logDoseAndUpdateStock(
        ReminderLogsCompanion.insert(
          id: 'log-taken-1',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 8),
          actionAtUtc: DateTime.utc(2026, 1, 1, 8, 20),
          status: 'taken',
        ),
      );
      expect(afterTaken1, 1);

      // Taken #2 -> stock becomes 0
      final afterTaken2 = await db.reminderLogsDao.logDoseAndUpdateStock(
        ReminderLogsCompanion.insert(
          id: 'log-taken-2',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 1, 20),
          actionAtUtc: DateTime.utc(2026, 1, 1, 20),
          status: 'taken',
        ),
      );
      expect(afterTaken2, 0);

      // Taken #3 -> stock remains clamped at 0
      final afterTaken3 = await db.reminderLogsDao.logDoseAndUpdateStock(
        ReminderLogsCompanion.insert(
          id: 'log-taken-3',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: DateTime.utc(2026, 1, 2, 8),
          actionAtUtc: DateTime.utc(2026, 1, 2, 8),
          status: 'taken',
        ),
      );
      expect(afterTaken3, 0);
      final med = await db.medicationsDao.getMedicationById('med-1');
      expect(med!.stockRemaining, 0);
    });

    test('findRecentTakenLog detects double-dose within minDoseGapMinutes only', () async {
      await seedPet('pet-1');
      await db.medicationsDao.insertMedication(
        MedicationsCompanion.insert(
          id: 'med-1',
          petId: 'pet-1',
          name: 'Gabapentin',
          dosage: '100mg',
          scheduleType: 'daily',
          startDateUtc: DateTime.utc(2026, 1, 1),
          minDoseGapMinutes: const Value(120),
        ),
      );

      final doseTime = DateTime.utc(2026, 1, 1, 8, 0);
      await db.reminderLogsDao.insertLog(
        ReminderLogsCompanion.insert(
          id: 'log-skip',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: doseTime,
          actionAtUtc: doseTime.add(const Duration(minutes: 10)),
          status: 'skipped',
        ),
      );

      // Skipped dose does NOT trigger double-dose warning
      expect(
        await db.reminderLogsDao.findRecentTakenLog(
          medicationId: 'med-1',
          referenceTimeUtc: doseTime.add(const Duration(minutes: 30)),
          minDoseGapMinutes: 120,
        ),
        isNull,
      );

      await db.reminderLogsDao.insertLog(
        ReminderLogsCompanion.insert(
          id: 'log-taken',
          medicationId: 'med-1',
          petId: 'pet-1',
          scheduledAtUtc: doseTime,
          actionAtUtc: doseTime,
          status: 'taken',
        ),
      );

      // 60 minutes later (< 120) -> triggers warning
      final recent = await db.reminderLogsDao.findRecentTakenLog(
        medicationId: 'med-1',
        referenceTimeUtc: doseTime.add(const Duration(minutes: 60)),
        minDoseGapMinutes: 120,
      );
      expect(recent, isNotNull);
      expect(recent!.id, 'log-taken');

      // Exactly 120 minutes later -> gap elapsed, safe
      final exactBoundary = await db.reminderLogsDao.findRecentTakenLog(
        medicationId: 'med-1',
        referenceTimeUtc: doseTime.add(const Duration(minutes: 120)),
        minDoseGapMinutes: 120,
      );
      expect(exactBoundary, isNull);
    });
  });
}
