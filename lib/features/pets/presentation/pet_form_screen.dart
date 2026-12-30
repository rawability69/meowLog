// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';

class PetFormScreen extends ConsumerStatefulWidget {
  const PetFormScreen({super.key, this.existingPet});

  final Pet? existingPet;

  @override
  ConsumerState<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends ConsumerState<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _breedController;
  late final TextEditingController _weightController;
  late final TextEditingController _microchipController;
  late final TextEditingController _allergiesController;
  late final TextEditingController _conditionsController;
  late final TextEditingController _vetNameController;
  late final TextEditingController _vetPhoneController;

  String _species = 'dog';
  DateTime? _birthDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final pet = widget.existingPet;
    _nameController = TextEditingController(text: pet?.name ?? '');
    _breedController = TextEditingController(text: pet?.breed ?? '');
    _weightController = TextEditingController(
      text: pet?.weightKg != null ? pet!.weightKg!.toString() : '',
    );
    _microchipController = TextEditingController(text: pet?.microchipId ?? '');
    _allergiesController = TextEditingController(
      text: pet != null
          ? JsonListCodec.decode(pet.allergiesJson).join(', ')
          : '',
    );
    _conditionsController = TextEditingController(
      text: pet != null
          ? JsonListCodec.decode(pet.conditionsJson).join(', ')
          : '',
    );
    _vetNameController = TextEditingController(text: pet?.vetName ?? '');
    _vetPhoneController = TextEditingController(text: pet?.vetPhone ?? '');
    _species = pet?.species ?? 'dog';
    _birthDate = pet?.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    _microchipController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    _vetNameController.dispose();
    _vetPhoneController.dispose();
    super.dispose();
  }

  List<String> _parseCommaList(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate?.toLocal() ?? DateTime(now.year - 2, now.month, now.day),
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = DateTime.utc(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final weightText = _weightController.text.trim();
    final weightKg = weightText.isEmpty ? null : double.tryParse(weightText);
    final actions = ref.read(petActionsProvider);

    try {
      if (widget.existingPet == null) {
        await actions.createPet(
          name: _nameController.text,
          species: _species,
          breed: _breedController.text,
          birthDate: _birthDate,
          weightKg: weightKg,
          microchipId: _microchipController.text,
          allergies: _parseCommaList(_allergiesController.text),
          conditions: _parseCommaList(_conditionsController.text),
          vetName: _vetNameController.text,
          vetPhone: _vetPhoneController.text,
        );
      } else {
        await actions.updatePet(
          id: widget.existingPet!.id,
          name: _nameController.text,
          species: _species,
          breed: _breedController.text,
          birthDate: _birthDate,
          weightKg: weightKg,
          microchipId: _microchipController.text,
          allergies: _parseCommaList(_allergiesController.text),
          conditions: _parseCommaList(_conditionsController.text),
          vetName: _vetNameController.text,
          vetPhone: _vetPhoneController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingPet != null;
    final dateFormat = DateFormat.yMMMd();

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Pet' : 'Add Pet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('pet_name_field'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Pet Name *',
                hintText: 'e.g., Luna',
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your pet\'s name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'dog', label: Text('Dog'), icon: Icon(Icons.pets)),
                ButtonSegment(value: 'cat', label: Text('Cat'), icon: Icon(Icons.cruelty_free)),
                ButtonSegment(value: 'other', label: Text('Other'), icon: Icon(Icons.favorite)),
              ],
              selected: {_species},
              onSelectionChanged: (selection) {
                setState(() => _species = selection.first);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_breed_field'),
              controller: _breedController,
              decoration: const InputDecoration(
                labelText: 'Breed',
                hintText: 'e.g., Border Collie',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('pet_weight_field'),
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Weight (kg)',
                      hintText: 'e.g., 14.5',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final parsed = double.tryParse(value.trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Enter valid kg';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickBirthDate,
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(
                      _birthDate == null
                          ? 'Birth Date'
                          : dateFormat.format(_birthDate!.toLocal()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_microchip_field'),
              controller: _microchipController,
              decoration: const InputDecoration(
                labelText: 'Microchip ID',
                hintText: '15-digit ISO microchip',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_allergies_field'),
              controller: _allergiesController,
              decoration: const InputDecoration(
                labelText: 'Allergies (comma-separated)',
                hintText: 'e.g., Chicken, Beef, Pollen',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_conditions_field'),
              controller: _conditionsController,
              decoration: const InputDecoration(
                labelText: 'Chronic Conditions (comma-separated)',
                hintText: 'e.g., Epilepsy, Diabetes',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_vet_name_field'),
              controller: _vetNameController,
              decoration: const InputDecoration(
                labelText: 'Veterinarian / Clinic Name',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_vet_phone_field'),
              controller: _vetPhoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Vet Emergency Phone',
                hintText: 'e.g., +1-555-0199',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('save_pet_button'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(isEdit ? 'Save Changes' : 'Create Pet Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
