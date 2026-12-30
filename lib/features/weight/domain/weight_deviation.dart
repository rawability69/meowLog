class WeightDeviationResult {
  const WeightDeviationResult({
    required this.hasAlert,
    this.percentChange,
  });

  final bool hasAlert;

  /// Signed percentage change from previous weight (e.g. `-12.5` or `+15.0`).
  /// Null if there is no previous weight to compare against.
  final double? percentChange;

  double? get absPercentChange => percentChange?.abs();
}

class WeightDeviationEvaluator {
  const WeightDeviationEvaluator._();

  /// Evaluates whether [currentWeightKg] deviates by strictly more than
  /// [thresholdPercent] (default `10.0%`) from [previousWeightKg].
  static WeightDeviationResult evaluate({
    required double currentWeightKg,
    required double? previousWeightKg,
    double thresholdPercent = 10.0,
  }) {
    if (previousWeightKg == null || previousWeightKg <= 0) {
      return const WeightDeviationResult(hasAlert: false);
    }
    final pct = ((currentWeightKg - previousWeightKg) / previousWeightKg) * 100.0;
    return WeightDeviationResult(
      hasAlert: pct.abs() > thresholdPercent,
      percentChange: pct,
    );
  }
}
