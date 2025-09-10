// widgets/npc_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/npc.dart';
import 'image_gallery.dart';

class NPCDialog extends StatefulWidget {
  final Function(NPC) onSave;
  final NPC? initialNPC;

  const NPCDialog({
    super.key,
    required this.onSave,
    this.initialNPC,
  });

  @override
  State<NPCDialog> createState() => _NPCDialogState();
}

class _NPCDialogState extends State<NPCDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _roleController = TextEditingController();
  final _armorClassController = TextEditingController();
  final _hitPointsController = TextEditingController();
  final _speedController = TextEditingController();
  final _strengthController = TextEditingController();
  final _dexterityController = TextEditingController();
  final _constitutionController = TextEditingController();
  final _intelligenceController = TextEditingController();
  final _wisdomController = TextEditingController();
  final _charismaController = TextEditingController();
  final _savingThrowsController = TextEditingController();
  final _skillsController = TextEditingController();
  final _abilitiesController = TextEditingController();
  final _attacksController = TextEditingController();
  final _spellsController = TextEditingController();

  List<Uint8List> _images = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.initialNPC != null) {
      _nameController.text = widget.initialNPC!.name;
      _descriptionController.text = widget.initialNPC!.description;
      _roleController.text = widget.initialNPC!.role;
      _armorClassController.text = widget.initialNPC!.armorClass;
      _hitPointsController.text = widget.initialNPC!.hitPoints;
      _speedController.text = widget.initialNPC!.speed;
      _strengthController.text = widget.initialNPC!.strength;
      _dexterityController.text = widget.initialNPC!.dexterity;
      _constitutionController.text = widget.initialNPC!.constitution;
      _intelligenceController.text = widget.initialNPC!.intelligence;
      _wisdomController.text = widget.initialNPC!.wisdom;
      _charismaController.text = widget.initialNPC!.charisma;
      _savingThrowsController.text = widget.initialNPC!.savingThrows;
      _skillsController.text = widget.initialNPC!.skills;
      _abilitiesController.text = widget.initialNPC!.abilities;
      _attacksController.text = widget.initialNPC!.attacks;
      _spellsController.text = widget.initialNPC!.spells;
      _images = List.from(widget.initialNPC!.images);
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _images.add(bytes);
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialNPC == null ? 'Add New NPC' : 'Edit NPC'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Basic Info
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'NPC Name'),
            ),
            TextField(
              controller: _roleController,
              decoration: const InputDecoration(labelText: 'Role'),
            ),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),

            const SizedBox(height: 16),
            ImageGallery(
              images: _images,
              onRemoveImage: _removeImage,
              onAddImage: _pickImage,
              emptyText: 'No NPC images',
            ),

            const SizedBox(height: 20),
            const Text('D&D Characteristics', style: TextStyle(fontWeight: FontWeight.bold)),
            
            // D&D Stats
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _armorClassController,
                    decoration: const InputDecoration(labelText: 'AC'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _hitPointsController,
                    decoration: const InputDecoration(labelText: 'HP'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _speedController,
                    decoration: const InputDecoration(labelText: 'Speed'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Text('Ability Scores', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                Expanded(child: TextField(controller: _strengthController, decoration: const InputDecoration(labelText: 'STR'))),
                SizedBox(width: 5),
                Expanded(child: TextField(controller: _dexterityController, decoration: const InputDecoration(labelText: 'DEX'))),
                SizedBox(width: 5),
                Expanded(child: TextField(controller: _constitutionController, decoration: const InputDecoration(labelText: 'CON'))),
              ],
            ),
            Row(
              children: [
                Expanded(child: TextField(controller: _intelligenceController, decoration: const InputDecoration(labelText: 'INT'))),
                SizedBox(width: 5),
                Expanded(child: TextField(controller: _wisdomController, decoration: const InputDecoration(labelText: 'WIS'))),
                SizedBox(width: 5),
                Expanded(child: TextField(controller: _charismaController, decoration: const InputDecoration(labelText: 'CHA'))),
              ],
            ),

            const SizedBox(height: 10),
            TextField(
              controller: _savingThrowsController,
              decoration: const InputDecoration(labelText: 'Saving Throws'),
              maxLines: 2,
            ),
            TextField(
              controller: _skillsController,
              decoration: const InputDecoration(labelText: 'Skills'),
              maxLines: 2,
            ),
            TextField(
              controller: _abilitiesController,
              decoration: const InputDecoration(labelText: 'Abilities'),
              maxLines: 3,
            ),
            TextField(
              controller: _attacksController,
              decoration: const InputDecoration(labelText: 'Attacks'),
              maxLines: 3,
            ),
            TextField(
              controller: _spellsController,
              decoration: const InputDecoration(labelText: 'Spells'),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_nameController.text.isNotEmpty) {
              final npc = NPC(
                id: widget.initialNPC?.id,
                name: _nameController.text,
                description: _descriptionController.text,
                role: _roleController.text,
                images: _images,
                armorClass: _armorClassController.text,
                hitPoints: _hitPointsController.text,
                speed: _speedController.text,
                strength: _strengthController.text,
                dexterity: _dexterityController.text,
                constitution: _constitutionController.text,
                intelligence: _intelligenceController.text,
                wisdom: _wisdomController.text,
                charisma: _charismaController.text,
                savingThrows: _savingThrowsController.text,
                skills: _skillsController.text,
                abilities: _abilitiesController.text,
                attacks: _attacksController.text,
                spells: _spellsController.text,
              );
              widget.onSave(npc);
              Navigator.pop(context);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _roleController.dispose();
    _armorClassController.dispose();
    _hitPointsController.dispose();
    _speedController.dispose();
    _strengthController.dispose();
    _dexterityController.dispose();
    _constitutionController.dispose();
    _intelligenceController.dispose();
    _wisdomController.dispose();
    _charismaController.dispose();
    _savingThrowsController.dispose();
    _skillsController.dispose();
    _abilitiesController.dispose();
    _attacksController.dispose();
    _spellsController.dispose();
    super.dispose();
  }
}