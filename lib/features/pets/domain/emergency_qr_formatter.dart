import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';

class EmergencyQrFormatter {
  const EmergencyQrFormatter._();

  /// Generates an offline plain-text QR payload for ER veterinary staff.
  static String format({
    required Pet pet,
    required List<Medication> activeMedications,
  }) {
    final allergies = JsonListCodec.decode(pet.allergiesJson);
    final conditions = JsonListCodec.decode(pet.conditionsJson);
    final speciesBreed = pet.breed != null && pet.breed!.trim().isNotEmpty
        ? '${_capitalize(pet.species)} / ${pet.breed!.trim()}'
        : _capitalize(pet.species);

    final activeMeds = activeMedications.where((m) => m.isActive).toList();
    final medsText = activeMeds.isEmpty
        ? 'None'
        : activeMeds.map((m) => '${m.name} (${m.dosage})').join('; ');

    final lines = <String>[
      'PAWLOG EMERGENCY CARD',
      'Pet: ${pet.name}',
      'Species/Breed: $speciesBreed',
      'Microchip: ${_orNone(pet.microchipId)}',
      'Allergies: ${allergies.isEmpty ? 'None' : allergies.join(', ')}',
      'Conditions: ${conditions.isEmpty ? 'None' : conditions.join(', ')}',
      'Active Meds: $medsText',
      if (pet.vetName != null && pet.vetName!.trim().isNotEmpty)
        'Vet: ${pet.vetName!.trim()}',
      'Vet Phone: ${_orNone(pet.vetPhone)}',
    ];
    return lines.join('\n');
  }

  static String formatAge(DateTime? birthDate, {DateTime? nowUtc}) {
    if (birthDate == null) return 'Unknown age';
    final now = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    final birth = birthDate.toUtc();
    if (birth.isAfter(now)) return 'Newborn';

    int years = now.year - birth.year;
    int months = now.month - birth.month;
    if (now.day < birth.day) {
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years <= 0) {
      return months <= 0 ? '< 1 mo' : '$months mo';
    }
    if (months == 0) {
      return '$years yr';
    }
    return '$years yr $months mo';
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  static String _orNone(String? value) {
    if (value == null || value.trim().isEmpty) return 'None';
    return value.trim();
  }
}
