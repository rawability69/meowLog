// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/features/pets/presentation/pet_form_screen.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';

class PetSwitcherChip extends ConsumerWidget {
  const PetSwitcherChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(petsStreamProvider).asData?.value ?? const [];
    final activePet = ref.watch(activePetProvider);

    if (pets.isEmpty) {
      return TextButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PetFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Pet'),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Switch active pet',
      onSelected: (value) {
        if (value == '__add__') {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PetFormScreen()),
          );
        } else {
          ref.read(selectedPetIdProvider.notifier).select(value);
        }
      },
      itemBuilder: (context) => [
        for (final pet in pets)
          PopupMenuItem<String>(
            value: pet.id,
            child: Row(
              children: [
                Icon(
                  _speciesIcon(pet.species),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(pet.name)),
                if (activePet?.id == pet.id)
                  const Icon(Icons.check, size: 18),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: '__add__',
          child: Row(
            children: [
              Icon(Icons.add, size: 18),
              SizedBox(width: 8),
              Text('Add New Pet'),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Chip(
          avatar: Icon(
            _speciesIcon(activePet?.species ?? 'other'),
            size: 18,
          ),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(activePet?.name ?? 'Select Pet'),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _speciesIcon(String species) {
    switch (species) {
      case 'dog':
        return Icons.pets;
      case 'cat':
        return Icons.cruelty_free;
      default:
        return Icons.favorite;
    }
  }
}
