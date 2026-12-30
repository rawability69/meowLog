class EmergencyKeywordDetector {
  const EmergencyKeywordDetector._();

  static const List<String> urgentKeywords = [
    'seizure',
    'bloody stool',
    'not breathing',
    'collapse',
    'poison',
    'unconscious',
    'bloat',
  ];

  /// Returns all urgent keywords matched (case-insensitive) in [symptomName] or [notes].
  static List<String> detectMatches({
    required String symptomName,
    String? notes,
  }) {
    final combined = '${symptomName.toLowerCase()} ${(notes ?? '').toLowerCase()}';
    return urgentKeywords
        .where((keyword) => combined.contains(keyword))
        .toList();
  }

  /// Returns `true` if any emergency keyword is detected.
  static bool isUrgent({
    required String symptomName,
    String? notes,
  }) {
    return detectMatches(symptomName: symptomName, notes: notes).isNotEmpty;
  }
}
