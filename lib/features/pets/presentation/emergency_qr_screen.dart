// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';
import 'package:pawlog/features/pets/domain/emergency_qr_formatter.dart';
import 'package:qr_flutter/qr_flutter.dart';

class EmergencyQrScreen extends ConsumerWidget {
  const EmergencyQrScreen({super.key, required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final theme = Theme.of(context);
    final allergies = JsonListCodec.decode(pet.allergiesJson);
    final conditions = JsonListCodec.decode(pet.conditionsJson);

    return Scaffold(
      appBar: AppBar(
        title: Text('${pet.name} — Emergency Card'),
      ),
      body: StreamBuilder<List<Medication>>(
        stream: db.medicationsDao.watchMedicationsForPet(pet.id, activeOnly: true),
        builder: (context, snapshot) {
          final activeMeds = snapshot.data ?? const [];
          final qrPayload = EmergencyQrFormatter.format(
            pet: pet,
            activeMedications: activeMeds,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.medical_information,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Offline ER Vet Card — scannable without internet or an account.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: QrImageView(
                    key: const Key('emergency_qr_code'),
                    data: qrPayload,
                    version: QrVersions.auto,
                    size: 240,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'Species / Breed',
                        value: pet.breed != null && pet.breed!.isNotEmpty
                            ? '${pet.species.toUpperCase()} — ${pet.breed}'
                            : pet.species.toUpperCase(),
                      ),
                      _InfoRow(
                        label: 'Microchip ID',
                        value: pet.microchipId ?? 'Not recorded',
                      ),
                      _InfoRow(
                        label: 'Allergies',
                        value: allergies.isEmpty ? 'None' : allergies.join(', '),
                      ),
                      _InfoRow(
                        label: 'Conditions',
                        value: conditions.isEmpty ? 'None' : conditions.join(', '),
                      ),
                      _InfoRow(
                        label: 'Active Meds',
                        value: activeMeds.isEmpty
                            ? 'None'
                            : activeMeds
                                .map((m) => '${m.name} (${m.dosage})')
                                .join(', '),
                      ),
                      _InfoRow(
                        label: 'Vet Contact',
                        value: [
                          if (pet.vetName != null && pet.vetName!.isNotEmpty)
                            pet.vetName!,
                          if (pet.vetPhone != null && pet.vetPhone!.isNotEmpty)
                            pet.vetPhone!,
                        ].isEmpty
                            ? 'Not recorded'
                            : [
                                if (pet.vetName != null && pet.vetName!.isNotEmpty)
                                  pet.vetName!,
                                if (pet.vetPhone != null &&
                                    pet.vetPhone!.isNotEmpty)
                                  pet.vetPhone!,
                              ].join(' • '),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                title: const Text('Encoded Plain-Text QR Data'),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      qrPayload,
                      key: const Key('emergency_qr_payload_text'),
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
