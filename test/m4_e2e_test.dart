import 'package:drift/drift.dart' show Value;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/app.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/food_scanner/domain/food_scan_result.dart';
import 'package:pawlog/features/food_scanner/domain/food_scanner_repository.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/symptoms/domain/media_picker_service.dart';
import 'package:pawlog/features/symptoms/providers/symptoms_providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'test_helpers.dart';

void main() {
  group('FoodScannerRepository v2 contract', () {
    test('PlaceholderFoodScannerRepository reports unsupported in v1 and returns safe stubs', () async {
      const FoodScannerRepository repo = PlaceholderFoodScannerRepository();
      expect(repo.isSupportedInCurrentVersion, isFalse);

      final barcodeResult = await repo.lookupByBarcode(
        eanBarcode: '4008429001234',
        petAllergies: const ['Chicken'],
        petConditions: const ['Diabetes'],
      );
      expect(barcodeResult, isNull);

      final labelResult = await repo.analyzeIngredientLabel(
        rawLabelText: 'Chicken meal, rice',
        petAllergies: const ['Chicken'],
        petConditions: const ['Diabetes'],
      );
      expect(labelResult.status, FoodScanSafetyStatus.unknown);
      expect(labelResult.hasWarnings, isFalse);
    });
  });

  group('Milestone 4 Scanner & End-to-End Widget Tests', () {
    late AppDatabase db;
    late NoOpNotificationService mockNotifications;
    late FakeMediaPickerService fakeMediaPicker;
    late DateTime fakeNowUtc;

    setUp(() {
      db = createTestDatabase();
      mockNotifications = NoOpNotificationService();
      fakeMediaPicker = FakeMediaPickerService();
      fakeNowUtc = DateTime.utc(2026, 6, 30, 9, 0);
    });

    Widget buildApp() {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(mockNotifications),
          mediaPickerServiceProvider.overrideWithValue(fakeMediaPicker),
          clockProvider.overrideWithValue(() => fakeNowUtc),
        ],
        child: const PawLogApp(),
      );
    }

    testWidgets(
        'Scanner tab shows Coming Soon (v2), empty state, and dynamically updates active pet allergies & conditions',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      // Open Scanner tab with no pets
      await tester.tap(find.text('Scanner'));
      await tester.pumpAndSettle();

      expect(find.text('Coming Soon (v2)'), findsOneWidget);
      expect(find.byKey(const Key('scanner_no_pet_card')), findsOneWidget);

      // Add 2 pets with different allergies/conditions
      await db.petsDao.insertPet(
        PetsCompanion.insert(
          id: 'p-dog',
          name: 'Max',
          species: 'dog',
          createdAtUtc: DateTime.utc(2026, 6, 1),
        ),
      );
      await db.petsDao.updatePet(
        const PetsCompanion(
          id: Value('p-dog'),
          allergiesJson: Value('["Chicken","Wheat"]'),
          conditionsJson: Value('["Pancreatitis"]'),
        ),
      );
      await db.petsDao.insertPet(
        PetsCompanion.insert(
          id: 'p-cat',
          name: 'Cleo',
          species: 'cat',
          createdAtUtc: DateTime.utc(2026, 6, 2),
        ),
      );
      await db.petsDao.updatePet(
        const PetsCompanion(
          id: Value('p-cat'),
          allergiesJson: Value('["Fish"]'),
          conditionsJson: Value('["CKD"]'),
        ),
      );
      await tester.pumpAndSettle();

      // First pet (Max) is active
      expect(find.text('Active Profile: Max'), findsOneWidget);
      expect(find.text('Chicken'), findsOneWidget);
      expect(find.text('Wheat'), findsOneWidget);
      expect(find.text('Pancreatitis'), findsOneWidget);

      // Switch to Cleo via Pets tab
      await tester.tap(find.text('Pets'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cleo'));
      await tester.pumpAndSettle();

      // Return to Scanner tab and verify Cleo's allergies & conditions appear
      await tester.tap(find.text('Scanner'));
      await tester.pumpAndSettle();
      expect(find.text('Active Profile: Cleo'), findsOneWidget);
      expect(find.text('Fish'), findsOneWidget);
      expect(find.text('CKD'), findsOneWidget);
      expect(find.text('Chicken'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    });

    testWidgets(
        'End-to-end journey: validation -> create pet -> add med -> log taken -> log symptom & weight -> QR card -> Scanner',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      // 1. Start from empty Today welcome state -> Add First Pet
      await tester.tap(find.byKey(const Key('welcome_add_pet_btn')));
      await tester.pumpAndSettle();

      // Form validation: submitting empty pet name shows validation error
      final savePetBtn = find.byKey(const Key('save_pet_button'));
      await tester.ensureVisible(savePetBtn);
      await tester.tap(savePetBtn);
      await tester.pumpAndSettle();
      expect(find.text("Please enter your pet's name"), findsOneWidget);

      // Fill valid pet profile
      await tester.enterText(find.byKey(const Key('pet_name_field')), 'Rocky');
      await tester.enterText(
        find.byKey(const Key('pet_allergies_field')),
        'Beef',
      );
      await tester.enterText(
        find.byKey(const Key('pet_conditions_field')),
        'Diabetes',
      );
      await tester.enterText(
        find.byKey(const Key('pet_vet_phone_field')),
        '+1-555-9999',
      );
      await tester.ensureVisible(savePetBtn);
      await tester.tap(savePetBtn);
      await tester.pumpAndSettle();

      // 2. Add Medication from Today FAB (check validation first)
      await tester.tap(find.byKey(const Key('add_med_fab')));
      await tester.pumpAndSettle();

      final saveMedBtn = find.byKey(const Key('save_med_button'));
      await tester.ensureVisible(saveMedBtn);
      await tester.tap(saveMedBtn);
      await tester.pumpAndSettle();
      expect(find.text('Enter medication name'), findsOneWidget);
      expect(find.text('Enter dosage'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('med_name_field')),
        'Lantus Insulin',
      );
      await tester.enterText(
        find.byKey(const Key('med_dosage_field')),
        '3 units',
      );
      await tester.enterText(find.byKey(const Key('med_stock_field')), '12');
      await tester.enterText(find.byKey(const Key('med_low_stock_field')), '3');
      await tester.ensureVisible(saveMedBtn);
      await tester.tap(saveMedBtn);
      await tester.pumpAndSettle();

      // 3. Log Taken on Today Dashboard -> stock decrements from 12 to 11
      final meds = await db.medicationsDao.getMedicationsForPet(
        (await db.petsDao.getAllPets()).single.id,
      );
      final medId = meds.single.id;
      await tester.tap(find.byKey(Key('dose_taken_btn_${medId}_0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Stock: 11'), findsOneWidget);

      // 4. Switch to Timeline -> log a Diabetes symptom & Weight
      await tester.tap(find.text('Timeline'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quick_symptom_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('preset_chip_diabetes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick_symptom_Blood glucose check')));
      await tester.enterText(
        find.byKey(const Key('symptom_numeric_field')),
        '185',
      );
      final saveSymptomBtn = find.byKey(const Key('save_symptom_button'));
      await tester.ensureVisible(saveSymptomBtn);
      await tester.tap(saveSymptomBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quick_weight_btn')));
      await tester.pumpAndSettle();
      // Validation: empty weight rejected
      await tester.tap(find.byKey(const Key('save_weight_button')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a weight greater than 0 kg'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('weight_kg_field')), '12.4');
      await tester.tap(find.byKey(const Key('save_weight_button')));
      await tester.pumpAndSettle();

      // Timeline displays all 3 log types
      expect(find.text('Blood glucose check'), findsOneWidget);
      expect(find.textContaining('Lantus Insulin — Taken'), findsOneWidget);
      expect(find.textContaining('12.40 kg'), findsOneWidget);

      // 5. Pets tab -> open Emergency QR card
      await tester.tap(find.text('Pets'));
      await tester.pumpAndSettle();
      final petId = (await db.petsDao.getAllPets()).single.id;
      await tester.tap(find.byKey(Key('qr_card_btn_$petId')));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.textContaining('Lantus Insulin (3 units)'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 6. Scanner tab -> shows Rocky's saved allergies & conditions
      await tester.tap(find.text('Scanner'));
      await tester.pumpAndSettle();
      expect(find.text('Active Profile: Rocky'), findsOneWidget);
      expect(find.text('Beef'), findsOneWidget);
      expect(find.text('Diabetes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    });
  });
}
