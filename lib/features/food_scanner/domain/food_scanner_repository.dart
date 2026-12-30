import 'package:pawlog/features/food_scanner/domain/food_scan_result.dart';

/// Abstract v2 contract for the upcoming EU Pet Food Scanner.
///
/// v1 strictly does NOT perform barcode scanning, OCR, or network lookups.
abstract class FoodScannerRepository {
  /// Whether live scanning is available in this build (always `false` in v1).
  bool get isSupportedInCurrentVersion;

  /// Looks up an EU pet food product by EAN barcode and cross-checks its
  /// ingredients against [petAllergies] and [petConditions].
  Future<FoodScanResult?> lookupByBarcode({
    required String eanBarcode,
    required List<String> petAllergies,
    required List<String> petConditions,
  });

  /// Cross-checks parsed ingredient text against [petAllergies] and
  /// [petConditions].
  Future<FoodScanResult> analyzeIngredientLabel({
    required String rawLabelText,
    required List<String> petAllergies,
    required List<String> petConditions,
  });
}

/// v1 placeholder implementation that keeps the app 100% offline.
class PlaceholderFoodScannerRepository implements FoodScannerRepository {
  const PlaceholderFoodScannerRepository();

  @override
  bool get isSupportedInCurrentVersion => false;

  @override
  Future<FoodScanResult?> lookupByBarcode({
    required String eanBarcode,
    required List<String> petAllergies,
    required List<String> petConditions,
  }) async {
    return null;
  }

  @override
  Future<FoodScanResult> analyzeIngredientLabel({
    required String rawLabelText,
    required List<String> petAllergies,
    required List<String> petConditions,
  }) async {
    return FoodScanResult(
      barcode: '',
      productName: 'Unavailable in v1',
      status: FoodScanSafetyStatus.unknown,
      scannedAtUtc: DateTime.now().toUtc(),
    );
  }
}
