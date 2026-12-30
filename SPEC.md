# PawLog — Offline-First Pet Medication & Illness Tracker (v1)

## 1. Product Vision & Strict Non-Goals
A fast, reliable, offline-first Flutter app (Android-first, Material 3, light/dark mode) for pet owners managing daily medication schedules and chronic/recurring illnesses.

### Strict Non-Goals (DO NOT BUILD)
- **NO** backend, cloud sync, multi-caregiver sync, login, or user accounts.
- **NO** AI APIs, LLM calls, or `android.permission.INTERNET` in `AndroidManifest.xml`.
- **NO** PDF generation, home-screen widgets, expense tracking, vaccination vault, or ads.
- **NO** live barcode scanning or OCR in v1 (keep the Food Scanner tab as a v2 placeholder + abstract interface only).

---

## 2. Tech Stack
- **Flutter** (stable, Material 3, dynamic light & dark theme)
- **State:** `flutter_riverpod` (`Notifier` / `AsyncNotifier`)
- **Database:** `drift`, `drift_dev`, `sqlite3_flutter_libs`, `path_provider`, `path`, `uuid` (UTC timestamps)
- **Notifications:** `flutter_local_notifications`, `timezone` (behind a mockable `NotificationService` interface)
- **Media & QR:** `image_picker`, `qr_flutter`, `intl`

---

## 3. Data Model (Drift / SQLite)
1. **`pets`**: `id` (UUID PK), `name`, `species` (`dog`/`cat`/`other`), `breed`?, `birthDate`?, `weightKg`?, `microchipId`?, `allergiesJson` (`[]`), `conditionsJson` (`[]`), `vetName`?, `vetPhone`?, `createdAtUtc`.
2. **`medications`**: `id` (UUID PK), `petId` (FK cascade), `name`, `dosage`, `scheduleType` (`daily`/`interval_hours`/`every_other_day`/`weekly`/`as_needed`), `scheduleConfigJson`, `startDateUtc`, `endDateUtc`? (for fixed courses like 10 days), `stockRemaining`?, `lowStockThreshold`?, `minDoseGapMinutes` (default `120` for double-dose warning), `allowSnooze` (bool, default `true`), `isActive` (bool, default `true`), `notes`?.
3. **`reminder_logs`**: `id` (UUID PK), `medicationId` (FK cascade), `petId` (FK cascade), `scheduledAtUtc`, `actionAtUtc`, `status` (`taken`/`skipped`/`snoozed`), `note`?.
4. **`symptom_logs`**: `id` (UUID PK), `petId` (FK cascade), `templateType` (`general`/`epilepsy`/`diabetes`/`gi`), `symptomName`, `severity` (Int `1`–`5`), `trend` (`better`/`unchanged`/`worse`/`resolved`), `isRecurring` (bool, default `false`), `isUrgent` (bool, default `false`), `numericValue`?, `numericUnit`?, `occurredAtUtc`, `endedAtUtc`?, `notes`?.
5. **`attachments`**: `id` (UUID PK), `symptomLogId` (FK cascade), `localFilePath`, `mediaType` (`image`/`video`), `createdAtUtc`.
6. **`weight_logs`**: `id` (UUID PK), `petId` (FK cascade), `weightKg` (Real), `bcsScore` (Int `1`–`9`, nullable), `recordedAtUtc`, `notes`?.

---

## 4. Feature Modules (User Stories & Acceptance Criteria)

### Module A: Multi-Pet Profiles & Offline QR Emergency Card
*User Story:* As a pet owner, I want to manage multiple pets and display an offline QR emergency card so an ER vet can instantly read allergies, conditions, and active meds without needing an account.
- **Acceptance Criteria:**
  - Create, edit, delete, and switch between multiple pets (with cascade delete).
  - Store species, breed, age, weight, microchip ID, allergies, conditions, and vet contact.
  - Generate an offline plain-text QR code (`qr_flutter`) containing: Pet Name, Species/Breed, Microchip ID, Allergies, Conditions, Active Medications + Dosages, and Vet Phone.

### Module B: Medication & Reminder Engine
*User Story:* As a pet owner, I want flexible medication schedules with inventory tracking and double-dose protection so I never miss or accidentally double-dose critical meds.
- **Acceptance Criteria:**
  - Support schedules: `daily` (1x/2x/3x), `interval_hours`, `every_other_day`, `weekly`, `as_needed`, plus optional `endDateUtc` for fixed courses.
  - 3-state logging on Today Dashboard: `Taken`, `Skipped` (optional reason), `Snoozed` (+15m; disabled if `allowSnooze == false`).
  - **Double-dose prevention:** If a `taken` log exists for the same medication within `minDoseGapMinutes`, show a confirmation warning dialog before logging.
  - **Inventory & Smart Refill Prediction:** Logging `taken` decrements `stockRemaining` by `1` (clamped at `0`). `skipped`/`snoozed` do NOT decrement stock. Show low-stock warning when `stockRemaining <= lowStockThreshold`, and display estimated days of supply remaining (`stockRemaining / dailyDoseRate`).
  - **Adherence Heat Map & Streak:** 30-day calendar/grid view per pet showing daily adherence status (all taken / partial / missed) + consecutive-day streak counter + 30-day adherence %.

### Module C: Illness, Symptom & Weight Tracker
*User Story:* As a pet owner, I want to log symptoms in under 10 seconds, attach photos/videos, and track weight changes so I can spot patterns and share clear timelines with my vet.
- **Acceptance Criteria:**
  - Fast logger modal with 4 presets: `General`, `Epilepsy` (duration in seconds), `Diabetes` (`mg/dL` or `mmol/L`), and `GI / Allergy`.
  - Fields: 1–5 severity, trend, recurring toggle, optional end time, and local photo/video attachment picker.
  - **Offline Emergency Keyword Detection:** If symptom name or notes contain urgent keywords (`seizure`, `bloody stool`, `not breathing`, `collapse`, `poison`, `unconscious`, `bloat`), automatically set `isUrgent = true` and display a prominent warning banner ("Not a diagnosis — contact your vet immediately") with the saved `vetPhone`.
  - **Weight & BCS Log:** Log `weightKg` + optional BCS (`1`–`9`). Flag an alert if the latest weight deviates by `> 10%` from the previous recorded weight.
  - **Unified Chronological Timeline:** Merge `symptom_logs`, `reminder_logs`, and `weight_logs` into one reverse-chronological feed with filter chips (`All`, `Symptoms`, `Meds`, `Urgent`, `Weight`).

### Module D: EU Pet Food Scanner (v2 Placeholder)
*User Story:* As a pet owner, I want to see where the upcoming EU pet food scanner will live so the app is ready for v2 allergy cross-checking.
- **Acceptance Criteria:**
  - Dedicated 4th bottom-nav tab (`Scanner`) showing a clean "Coming Soon (v2)" UI that dynamically lists the active pet's saved allergies/conditions.
  - Define abstract `FoodScannerRepository` and `FoodScanResult` model in `lib/features/food_scanner/domain/`.

---

## 5. Milestones & Verification Gates
After **EVERY** milestone, run:
1. `dart run build_runner build --delete-conflicting-outputs` (when Drift changes)
2. `flutter analyze` (must pass with 0 errors)
3. `flutter test` (all unit & widget tests must pass using `NativeDatabase.memory()`)
4. Clean `git commit`.

- **M1: Scaffold, Theme & Database** — `flutter create . --platforms=android`, remove `INTERNET` permission, Material 3 light/dark theme, all 6 Drift tables + DAOs, and unit tests for CRUD, cascade deletes, stock decrement, refill prediction, double-dose check, emergency keyword detector, and >10% weight deviation.
- **M2: Pet Profiles, QR Card & Medication Engine** — Pet CRUD/switcher, Offline QR Emergency Card screen, Medication CRUD, `NotificationService` (mockable), Today Dashboard with 3-state logging, double-dose warning dialog, stock countdowns, and 30-day adherence heat map + streak. Add unit + widget tests.
- **M3: Illness, Symptom & Weight Tracker** — <10s Symptom Logger with 4 presets, emergency keyword warning banner, media attachments, Weight/BCS logger with >10% deviation alert, and Unified Timeline with filters. Add unit + widget tests.
- **M4: Scanner (v2 Placeholder) & Polish** — Scanner tab + `FoodScannerRepository`, empty states, form validation, and end-to-end widget tests.
- **M5: Final Audit & README** — Confirm zero `INTERNET` permission in `AndroidManifest.xml`, 0 analyzer issues, 100% passing tests, and write a clean `README.md` structured by module.
