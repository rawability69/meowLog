// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';
import 'package:pawlog/features/medications/presentation/medication_form_screen.dart';
import 'package:pawlog/features/pets/domain/emergency_qr_formatter.dart';
import 'package:pawlog/features/pets/presentation/emergency_qr_screen.dart';
import 'package:pawlog/features/pets/presentation/pet_form_screen.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';

class PetsScreen extends ConsumerWidget {
  const PetsScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Pet pet,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${pet.name}?'),
        content: const Text(
          'This will permanently delete this pet profile along with all of '
          'their medications, reminder logs, symptoms, attachments, and weight logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(petActionsProvider).deletePet(pet.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petsAsync = ref.watch(petsStreamProvider);
    final activePet = ref.watch(activePetProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pets & Emergency Cards'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_pet_fab'),
        heroTag: 'pets_add_pet_fab',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PetFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Pet'),
      ),
      body: petsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading pets: $err')),
        data: (pets) {
          if (pets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.pets,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No pets added yet',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create a pet profile to manage medications, symptoms, '
                      'and generate an offline ER QR card.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            itemCount: pets.length,
            itemBuilder: (context, index) {
              final pet = pets[index];
              final isSelected = activePet?.id == pet.id;
              final allergies = JsonListCodec.decode(pet.allergiesJson);
              final conditions = JsonListCodec.decode(pet.conditionsJson);

              return Card(
                color: isSelected
                    ? theme.colorScheme.secondaryContainer.withValues(alpha: 0.45)
                    : null,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    ref.read(selectedPetIdProvider.notifier).select(pet.id);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              child: Icon(
                                pet.species == 'cat'
                                    ? Icons.cruelty_free
                                    : Icons.pets,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        pet.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 8),
                                        Chip(
                                          label: const Text('Active'),
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    [
                                      pet.species.toUpperCase(),
                                      if (pet.breed != null &&
                                          pet.breed!.isNotEmpty)
                                        pet.breed!,
                                      if (pet.birthDate != null)
                                        EmergencyQrFormatter.formatAge(
                                          pet.birthDate,
                                        ),
                                      if (pet.weightKg != null)
                                        '${pet.weightKg!.toStringAsFixed(1)} kg',
                                    ].join(' • '),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'edit') {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          PetFormScreen(existingPet: pet),
                                    ),
                                  );
                                } else if (action == 'delete') {
                                  _confirmDelete(context, ref, pet);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (allergies.isNotEmpty || conditions.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final a in allergies)
                                Chip(
                                  label: Text('Allergy: $a'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              for (final c in conditions)
                                Chip(
                                  label: Text(c),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              key: Key('qr_card_btn_${pet.id}'),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => EmergencyQrScreen(pet: pet),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.qr_code_2),
                              label: const Text('Emergency QR'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                ref
                                    .read(selectedPetIdProvider.notifier)
                                    .select(pet.id);
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        MedicationFormScreen(petId: pet.id),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.medication),
                              label: const Text('Add Med'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
