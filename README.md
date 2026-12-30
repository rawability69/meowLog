# PawLog — Offline-First Pet Medication & Illness Tracker (v1)

PawLog is a fast, reliable, 100% offline-first Flutter app (Android-first, Material 3, dynamic light & dark theme) for pet owners managing daily medication schedules, chronic/recurring illnesses, weight changes, and emergency veterinary information.

## Offline-First & Privacy Guarantee
- **100% local SQLite storage** via Drift (`AppDatabase`) with UTC timestamps and foreign-key cascade deletes.
- **Zero network permissions:** `android.permission.INTERNET` is intentionally absent from all Android manifests (`main`, `debug`, `profile`).
- **No accounts, no cloud sync, no AI/LLM calls (SOON), no ads.**

---

## Tech Stack
- **UI:** Flutter (Material 3, light & dark themes via `AppTheme`)
- **State Management:** `flutter_riverpod` (`Notifier`, `Provider`, `StreamProvider`)
- **Local Database:** `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `uuid`
- **Local Reminders:** `flutter_local_notifications`, `timezone` behind a mockable `NotificationService` interface
- **Media & QR:** `image_picker` (behind a mockable `MediaPickerService`), `qr_flutter`, `intl`

---

## Feature Modules

### Module A: Multi-Pet Profiles & Offline QR Emergency Card
- **Location:** `lib/features/pets/`
- Create, edit, switch, and delete multiple pet profiles (with SQLite foreign-key cascade delete across all child tables).
- Tracks species (`dog`/`cat`/`other`), breed, birth date/age, weight, microchip ID, allergies, chronic conditions, and veterinarian contact info.
- **Offline QR Emergency Card (`EmergencyQrScreen` & `EmergencyQrFormatter`):** Renders a plain-text QR code (`qr_flutter`) containing Pet Name, Species/Breed, Microchip ID, Allergies, Conditions, Active Medications + Dosages, and Vet Phone so ER veterinary staff can read critical info without internet or an account.

### Module B: Medication & Reminder Engine
- **Location:** `lib/features/medications/`
- Supports flexible schedules (`daily` 1x/2x/3x+, `interval_hours`, `every_other_day`, `weekly`, `as_needed`) and optional fixed-course `endDateUtc` (7/10/14-day quick presets or custom date).
- **Today Dashboard (`TodayDashboardScreen`):** 3-state logging per dose:
  - `Taken`: decrements `stockRemaining` by `1` (clamped at `0`).
  - `Skipped`: optional skip reason dialog; does **not** decrement stock.
  - `Snoozed (+15m)`: schedules a local +15 minute snooze reminder via `NotificationService`; disabled when `allowSnooze == false`; does **not** decrement stock.
- **Double-Dose Protection:** Checks for any `taken` log within `minDoseGapMinutes` (default `120`) and prompts a confirmation warning dialog before logging.
- **Inventory & Smart Refill Prediction (`MedicationLogic`):** Flags low stock when `stockRemaining <= lowStockThreshold` and computes estimated days of supply remaining (`stockRemaining / dailyDoseRate`).
- **30-Day Adherence Heat Map & Streak (`AdherenceCalculator` & `AdherenceHeatmapCard`):** Displays a 30-day grid (all taken / partial / missed / no schedule), consecutive-day streak counter, and 30-day adherence percentage.

### Module C: Illness, Symptom & Weight Tracker
- **Location:** `lib/features/symptoms/`, `lib/features/weight/`, `lib/features/timeline/`
- **Fast Symptom Logger (`SymptomLoggerSheet`):** 4 presets (`General`, `Epilepsy` with duration in seconds, `Diabetes` with `mg/dL` or `mmol/L`, and `GI / Allergy`), 1-tap quick symptoms, 1–5 severity, trend (`better`/`unchanged`/`worse`/`resolved`), recurring toggle, optional end time, notes, and local photo/video attachments.
- **Offline Emergency Keyword Detection (`EmergencyKeywordDetector`):** Automatically flags `isUrgent = true` when symptom name or notes contain `seizure`, `bloody stool`, `not breathing`, `collapse`, `poison`, `unconscious`, or `bloat`, and displays a prominent warning banner (*"Not a diagnosis — contact your vet immediately"*) with the saved `vetPhone`.
- **Weight & BCS Tracker (`WeightLoggerSheet` & `WeightDeviationEvaluator`):** Logs `weightKg` + optional Body Condition Score (`1`–`9`) and raises an alert whenever the latest weight deviates by `> 10%` from the previous recorded weight.
- **Unified Chronological Timeline (`TimelineScreen` & `TimelineMerger`):** Merges symptom logs (with media attachments), medication reminder logs, and weight logs into one reverse-chronological feed with filter chips (`All`, `Symptoms`, `Meds`, `Urgent`, `Weight`).

### Module D: EU Pet Food Scanner (v2 Placeholder)
- **Location:** `lib/features/food_scanner/`
- Dedicated 4th navigation tab (`ScannerScreen`) showing a clean **Coming Soon (v2)** screen that dynamically lists the active pet's saved allergies and conditions.
- Defines the v2 domain contracts (`FoodScannerRepository` and `FoodScanResult`) with a 100% offline placeholder implementation (`PlaceholderFoodScannerRepository`) and no barcode scanning or OCR in v1.

---

## Database Schema (Drift / SQLite)
Defined in `lib/core/database/tables/` with DAOs in `lib/core/database/daos/`:
1. `pets`
2. `medications` (FK -> `pets`, cascade delete)
3. `reminder_logs` (FK -> `medications` & `pets`, cascade delete)
4. `symptom_logs` (FK -> `pets`, cascade delete)
5. `attachments` (FK -> `symptom_logs`, cascade delete)
6. `weight_logs` (FK -> `pets`, cascade delete)

---

## Development & Verification

```bash
# Install dependencies
flutter pub get

# Regenerate Drift database & DAO code (after schema changes)
dart run build_runner build --delete-conflicting-outputs

# Static analysis (must report 0 issues)
flutter analyze

# Run full unit & widget test suite (uses in-memory SQLite)
flutter test
```
