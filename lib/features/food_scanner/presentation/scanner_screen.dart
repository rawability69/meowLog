// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';
import 'package:pawlog/features/pets/presentation/pet_form_screen.dart';
import 'package:pawlog/features/pets/presentation/pet_switcher_chip.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';

class ScannerScreen extends ConsumerWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePet = ref.watch(activePetProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final allergies = activePet == null
        ? const <String>[]
        : JsonListCodec.decode(activePet.allergiesJson);
    final conditions = activePet == null
        ? const <String>[]
        : JsonListCodec.decode(activePet.conditionsJson);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner'),
        actions: const [
          PetSwitcherChip(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            key: const Key('scanner_coming_soon_card'),
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.qr_code_scanner,
                        size: 32,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EU Pet Food Scanner',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Coming Soon (v2)',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'In v2, scan EU pet food EAN barcodes or ingredient labels to automatically '
                    'cross-check every ingredient against your pet\'s saved allergies and chronic conditions. '
                    'PawLog v1 stays 100% offline with zero network permissions.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (activePet == null)
            Card(
              key: const Key('scanner_no_pet_card'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.pets, size: 44, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(
                      'No active pet profile',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add a pet profile with allergies and chronic conditions so your food safety rules are ready for v2.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PetFormScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Pet Profile'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Card(
              key: const Key('scanner_active_pet_profile_card'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Active Profile: ${activePet.name}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('scanner_edit_pet_btn'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    PetFormScreen(existingPet: activePet),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Saved Allergies to Flag',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (allergies.isEmpty)
                      Text(
                        'No allergies recorded for ${activePet.name}.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final allergy in allergies)
                            Chip(
                              avatar: Icon(
                                Icons.no_food_outlined,
                                size: 16,
                                color: colors.error,
                              ),
                              label: Text(allergy),
                            ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'Saved Conditions to Watch',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (conditions.isEmpty)
                      Text(
                        'No chronic conditions recorded for ${activePet.name}.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final condition in conditions)
                            Chip(
                              avatar: Icon(
                                Icons.medical_services_outlined,
                                size: 16,
                                color: colors.primary,
                              ),
                              label: Text(condition),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Planned v2 Capabilities',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _RoadmapRow(
                      icon: Icons.barcode_reader,
                      text: 'EU EAN-13 pet food barcode lookup',
                    ),
                    const _RoadmapRow(
                      icon: Icons.document_scanner_outlined,
                      text: 'On-device ingredient label cross-checking',
                    ),
                    const _RoadmapRow(
                      icon: Icons.verified_user_outlined,
                      text: 'Instant warnings for allergies & dietary conditions',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoadmapRow extends StatelessWidget {
  const _RoadmapRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
