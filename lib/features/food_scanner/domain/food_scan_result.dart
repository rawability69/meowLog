enum FoodScanSafetyStatus {
  safe,
  caution,
  allergenDetected,
  unknown,
}

class FoodScanResult {
  const FoodScanResult({
    required this.barcode,
    required this.productName,
    this.brand,
    this.ingredients = const [],
    this.matchedAllergens = const [],
    this.matchedConditionWarnings = const [],
    this.status = FoodScanSafetyStatus.unknown,
    required this.scannedAtUtc,
  });

  final String barcode;
  final String productName;
  final String? brand;
  final List<String> ingredients;
  final List<String> matchedAllergens;
  final List<String> matchedConditionWarnings;
  final FoodScanSafetyStatus status;
  final DateTime scannedAtUtc;

  bool get hasWarnings =>
      matchedAllergens.isNotEmpty || matchedConditionWarnings.isNotEmpty;
}
