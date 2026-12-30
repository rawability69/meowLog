import 'package:drift/drift.dart' show Value;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/app.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/symptoms/domain/media_picker_service.dart';
import 'package:pawlog/features/symptoms/providers/symptoms_providers.dart';

import 'test_helpers.dart';

void main() {
  late AppDatabase db;
  late FakeMediaPickerService fakeMediaPicker;
  late DateTime fakeNowUtc;

  setUp(() {
    db = createTestDatabase();
    fakeMediaPicker = FakeMediaPickerService(
      nextImage: const PickedMedia(
        localFilePath: '/storage/emulated/0/pawlog/rash.jpg',
        mediaType: 'image',
      ),
      nextVideo: const PickedMedia(
        localFilePath: '/storage/emulated/0/pawlog/seizure.mp4',
        mediaType: 'video',
      ),
    );
    fakeNowUtc = DateTime.utc(2026, 6, 30, 14, 0);
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider
            .overrideWithValue(NoOpNotificationService()),
        mediaPickerServiceProvider.overrideWithValue(fakeMediaPicker),
        clockProvider.overrideWithValue(() => fakeNowUtc),
      ],
      child: const PawLogApp(),
    );
  }

  testWidgets(
      'Symptom logger presets, offline emergency keyword banner, media attachment, weight >10% alert, and timeline filters',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await db.petsDao.insertPet(
      PetsCompanion.insert(
        id: 'pet-1',
        name: 'Bella',
        species: 'dog',
        vetName: const Value('Dr. Chen'),
        vetPhone: const Value('+49-30-123456'),
        createdAtUtc: DateTime.utc(2026, 6, 1),
      ),
    );
    await db.weightLogsDao.insertWeightLog(
      WeightLogsCompanion.insert(
        id: 'w-prev',
        petId: 'pet-1',
        weightKg: 20.0,
        bcsScore: const Value(5),
        recordedAtUtc: DateTime.utc(2026, 6, 15, 9, 0),
      ),
    );
    await db.medicationsDao.insertMedication(
      MedicationsCompanion.insert(
        id: 'med-1',
        petId: 'pet-1',
        name: 'Keppra',
        dosage: '250mg',
        scheduleType: 'daily',
        startDateUtc: DateTime.utc(2026, 6, 1),
      ),
    );
    await db.reminderLogsDao.insertLog(
      ReminderLogsCompanion.insert(
        id: 'rem-1',
        medicationId: 'med-1',
        petId: 'pet-1',
        scheduledAtUtc: DateTime.utc(2026, 6, 30, 8, 0),
        actionAtUtc: DateTime.utc(2026, 6, 30, 8, 5),
        status: 'taken',
      ),
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Switch to Timeline tab
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();

    // Open Symptom Logger modal
    await tester.tap(find.byKey(const Key('quick_symptom_btn')));
    await tester.pumpAndSettle();

    // Choose Epilepsy preset & tap quick 'Seizure' chip
    await tester.tap(find.byKey(const Key('preset_chip_epilepsy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_symptom_Seizure')));
    await tester.pumpAndSettle();

    // Emergency keyword warning banner appears live with vet phone
    expect(find.byKey(const Key('symptom_emergency_banner')), findsOneWidget);
    expect(
      find.textContaining('Not a diagnosis — contact your vet immediately'),
      findsOneWidget,
    );
    expect(find.textContaining('+49-30-123456'), findsOneWidget);

    // Enter duration in seconds and attach a video
    await tester.enterText(find.byKey(const Key('symptom_numeric_field')), '60');
    await tester.tap(find.byKey(const Key('attach_video_btn')));
    await tester.pumpAndSettle();
    expect(find.text('seizure.mp4'), findsOneWidget);

    // Save symptom
    final saveSymptomBtn = find.byKey(const Key('save_symptom_button'));
    await tester.ensureVisible(saveSymptomBtn);
    await tester.tap(saveSymptomBtn);
    await tester.pumpAndSettle();

    // Verify symptom and attachment persisted with isUrgent == true
    final symptoms = await db.symptomLogsDao.getSymptomsForPet('pet-1');
    expect(symptoms.length, 1);
    expect(symptoms.single.isUrgent, isTrue);
    expect(symptoms.single.numericValue, 60.0);
    expect(symptoms.single.numericUnit, 'seconds');
    final atts =
        await db.attachmentsDao.getAttachmentsForSymptom(symptoms.single.id);
    expect(atts.length, 1);
    expect(atts.single.mediaType, 'video');

    // Now open Weight Logger and enter 17.0 kg (-15% from 20.0 kg -> >10% alert!)
    fakeNowUtc = DateTime.utc(2026, 6, 30, 15, 0);
    await tester.tap(find.byKey(const Key('quick_weight_btn')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('weight_kg_field')), '17.0');
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('weight_deviation_alert_banner')),
      findsOneWidget,
    );
    expect(find.textContaining('-15.0%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bcs_chip_4')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save_weight_button')));
    await tester.pumpAndSettle();

    // Verify timeline shows All (weight 17.0, symptom Seizure, med Keppra, weight 20.0)
    expect(find.textContaining('17.00 kg'), findsOneWidget);
    expect(find.text('Seizure'), findsOneWidget);
    expect(find.textContaining('Keppra — Taken'), findsOneWidget);

    // Filter by Urgent
    await tester.tap(find.byKey(const Key('timeline_filter_urgent')));
    await tester.pumpAndSettle();
    expect(find.text('Seizure'), findsOneWidget);
    expect(find.textContaining('17.00 kg'), findsOneWidget);
    expect(find.textContaining('Keppra — Taken'), findsNothing);

    // Filter by Meds
    await tester.tap(find.byKey(const Key('timeline_filter_meds')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Keppra — Taken'), findsOneWidget);
    expect(find.text('Seizure'), findsNothing);

    // Filter by Weight
    await tester.tap(find.byKey(const Key('timeline_filter_weight')));
    await tester.pumpAndSettle();
    expect(find.textContaining('17.00 kg'), findsOneWidget);
    expect(find.textContaining('20.00 kg'), findsOneWidget);
    expect(find.textContaining('Keppra — Taken'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
