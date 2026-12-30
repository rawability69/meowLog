class SymptomTemplateType {
  const SymptomTemplateType._();

  static const String general = 'general';
  static const String epilepsy = 'epilepsy';
  static const String diabetes = 'diabetes';
  static const String gi = 'gi';

  static const List<String> all = [general, epilepsy, diabetes, gi];

  static String label(String type) {
    switch (type) {
      case general:
        return 'General';
      case epilepsy:
        return 'Epilepsy';
      case diabetes:
        return 'Diabetes';
      case gi:
        return 'GI / Allergy';
      default:
        return type;
    }
  }

  static List<String> quickSymptoms(String type) {
    switch (type) {
      case epilepsy:
        return const [
          'Seizure',
          'Focal tremor',
          'Post-ictal pacing',
          'Aura / restlessness',
        ];
      case diabetes:
        return const [
          'Blood glucose check',
          'Excessive thirst',
          'Frequent urination',
          'Lethargy',
        ];
      case gi:
        return const [
          'Vomiting',
          'Diarrhea',
          'Bloody stool',
          'Itching / hives',
          'Loss of appetite',
        ];
      case general:
      default:
        return const [
          'Lethargy',
          'Coughing',
          'Limping',
          'Fever',
          'Not eating',
        ];
    }
  }

  static String? defaultNumericUnit(String type) {
    switch (type) {
      case epilepsy:
        return 'seconds';
      case diabetes:
        return 'mg/dL';
      default:
        return null;
    }
  }

  static String? numericFieldLabel(String type) {
    switch (type) {
      case epilepsy:
        return 'Duration (seconds)';
      case diabetes:
        return 'Blood Glucose';
      default:
        return null;
    }
  }
}

class SymptomTrend {
  const SymptomTrend._();

  static const String better = 'better';
  static const String unchanged = 'unchanged';
  static const String worse = 'worse';
  static const String resolved = 'resolved';

  static const List<String> all = [better, unchanged, worse, resolved];

  static String label(String trend) {
    switch (trend) {
      case better:
        return 'Better';
      case unchanged:
        return 'Unchanged';
      case worse:
        return 'Worse';
      case resolved:
        return 'Resolved';
      default:
        return trend;
    }
  }
}
