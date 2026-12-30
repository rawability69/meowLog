import 'package:drift/drift.dart' show Value;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/app.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'test_helpers.dart';

void main() {
  late AppDatabase db;
  late NoOpNotificationService mockNotifications;
  late DateTime fakeNowUtc;

  setUp(() {
    db = createTestDatabase();
    mockNotifications = NoOpNotificationService();
    fakeNowUtc = DateTime.utc(2026, 6, 30, 10, 0);
  });

  Future<void> disposeTestApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  }

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(mockNotifications),
        clockProvider.overrideWithValue(() => fakeNowUtc),
      ],
      child: const PawLogApp(),
    );
  }

  testWidgets('Create pet, switch pets, and display Offline Emergency QR Card',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Navigate to Pets tab
    await tester.tap(find.text('Pets'));
    await tester.pumpAndSettle();

    // Create first pet via form
    await tester.tap(find.byKey(const Key('add_pet_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('pet_name_field')), 'Luna');
    await tester.enterText(
      find.byKey(const Key('pet_breed_field')),
      'Border Collie',
    );
    await tester.enterText(
      find.byKey(const Key('pet_microchip_field')),
      '985112000123456',
    );
    await tester.enterText(
      find.byKey(const Key('pet_allergies_field')),
      'Chicken, Beef',
    );
    await tester.enterText(
      find.byKey(const Key('pet_conditions_field')),
      'Epilepsy',
    );
    await tester.enterText(
      find.byKey(const Key('pet_vet_phone_field')),
      '+1-555-0199',
    );

    final saveBtn = find.byKey(const Key('save_pet_button'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Luna'), findsOneWidget);
    expect(find.text('Allergy: Chicken'), findsOneWidget);

    // Seed an active medication for Luna
    final pets = await db.petsDao.getAllPets();
    final luna = pets.single;
    await db.medicationsDao.insertMedication(
      MedicationsCompanion.insert(
        id: 'med-qr',
        petId: luna.id,
        name: 'Keppra',
        dosage: '250mg',
        scheduleType: ScheduleType.daily,
        scheduleConfigJson:
            Value(const ScheduleConfig(times: ['08:00']).toJsonString()),
        startDateUtc: DateTime.utc(2026, 6, 1),
      ),
    );
    await tester.pumpAndSettle();

    // Open Offline Emergency QR Card
    await tester.tap(find.byKey(Key('qr_card_btn_${luna.id}')));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('Keppra (250mg)'), findsOneWidget);
    expect(find.textContaining('985112000123456'), findsOneWidget);
    expect(find.textContaining('+1-555-0199'), findsOneWidget);

    await disposeTestApp(tester);
  });

  testWidgets(
      'Today Dashboard 3-state logging, stock decrement, snooze guard, double-dose dialog, and adherence heat map',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await db.petsDao.insertPet(
      PetsCompanion.insert(
        id: 'pet-1',
        name: 'Milo',
        species: 'cat',
        createdAtUtc: DateTime.utc(2026, 6, 1),
      ),
    );
    await db.medicationsDao.insertMedication(
      MedicationsCompanion.insert(
        id: 'med-strict',
        petId: 'pet-1',
        name: 'Insulin',
        dosage: '2 units',
        scheduleType: ScheduleType.daily,
        scheduleConfigJson: Value(
          const ScheduleConfig(times: ['08:00', '20:00']).toJsonString(),
        ),
        startDateUtc: DateTime.utc(2026, 6, 25),
        stockRemaining: const Value(5),
        lowStockThreshold: const Value(5),
        minDoseGapMinutes: const Value(120),
        allowSnooze: const Value(false),
      ),
    );
    await db.medicationsDao.insertMedication(
      MedicationsCompanion.insert(
        id: 'med-flex',
        petId: 'pet-1',
        name: 'Probiotic',
        dosage: '1 sachet',
        scheduleType: ScheduleType.daily,
        scheduleConfigJson:
            Value(const ScheduleConfig(times: ['12:00']).toJsonString()),
        startDateUtc: DateTime.utc(2026, 6, 25),
        stockRemaining: const Value(10),
        lowStockThreshold: const Value(2),
        minDoseGapMinutes: const Value(120),
        allowSnooze: const Value(true),
      ),
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Low stock alert banner shown for Insulin (5 <= 5)
    expect(find.byKey(const Key('low_stock_banner')), findsOneWidget);
    expect(find.textContaining('2.5 days'), findsWidgets);

    // Snooze button on Insulin (allowSnooze == false) must be disabled
    final strictSnoozeBtn = tester.widget<OutlinedButton>(
      find.byKey(const Key('dose_snoozed_btn_med-strict_0')),
    );
    expect(strictSnoozeBtn.onPressed, isNull);

    // Log Insulin first dose as Taken -> stock decrements from 5 to 4
    await tester.tap(find.byKey(const Key('dose_taken_btn_med-strict_0')));
    await tester.pumpAndSettle();

    final afterFirstTaken =
        await db.medicationsDao.getMedicationById('med-strict');
    expect(afterFirstTaken!.stockRemaining, 4);

    // Tap Taken on Insulin again 30 minutes later -> triggers Double-Dose Warning dialog!
    fakeNowUtc = DateTime.utc(2026, 6, 30, 10, 30);
    await tester.tap(find.byKey(const Key('dose_taken_btn_med-strict_0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('double_dose_warning_dialog')), findsOneWidget);

    // Cancel double dose -> stock remains 4
    await tester.tap(find.byKey(const Key('double_dose_cancel_btn')));
    await tester.pumpAndSettle();

    final afterCancel = await db.medicationsDao.getMedicationById('med-strict');
    expect(afterCancel!.stockRemaining, 4);

    // Snooze Probiotic (index 1: 12:00 UTC between 08:00 and 20:00)
    final probioticSnooze = find.byKey(const Key('dose_snoozed_btn_med-flex_1'));
    await tester.ensureVisible(probioticSnooze);
    await tester.tap(probioticSnooze);
    await tester.pumpAndSettle();

    expect(mockNotifications.scheduledCalls.any((c) => c.isSnooze), isTrue);
    final probioticAfterSnooze =
        await db.medicationsDao.getMedicationById('med-flex');
    expect(probioticAfterSnooze!.stockRemaining, 10);

    // Advance clock 5 minutes and skip Probiotic with optional reason -> stock still 10
    fakeNowUtc = DateTime.utc(2026, 6, 30, 10, 35);
    final probioticSkip = find.byKey(const Key('dose_skipped_btn_med-flex_1'));
    await tester.ensureVisible(probioticSkip);
    await tester.tap(probioticSkip);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('skip_reason_field')),
      'Refused food',
    );
    await tester.tap(find.byKey(const Key('skip_confirm_btn')));
    await tester.pumpAndSettle();

    final probioticAfterSkip =
        await db.medicationsDao.getMedicationById('med-flex');
    expect(probioticAfterSkip!.stockRemaining, 10);
    expect(find.textContaining('Refused food'), findsOneWidget);

    // Adherence heat map card is rendered with 30 cells
    final heatmapCard = find.byKey(const Key('adherence_heatmap_card'));
    await tester.ensureVisible(heatmapCard);
    expect(heatmapCard, findsOneWidget);
    expect(find.byKey(const Key('adherence_streak_chip')), findsOneWidget);
    expect(find.byKey(const Key('adherence_percent_text')), findsOneWidget);

    await disposeTestApp(tester);
  });
}
