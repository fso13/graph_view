// widgets/npc_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/npc.dart';
import 'image_gallery.dart';

class NPCDialog extends StatefulWidget {
  final Function(
    String name,
    String description,
    String role,
    List<Uint8List> images,
  )
  onSave;
  final NPC? initialNPC;

  const NPCDialog({super.key, required this.onSave, this.initialNPC});

  @override
  State<NPCDialog> createState() => _NPCDialogState();
}

class _NPCDialogState extends State<NPCDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _roleController = TextEditingController(text: 'NPC');
  List<Uint8List> _images = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.initialNPC != null) {
      _nameController.text = widget.initialNPC!.name;
      _descriptionController.text = widget.initialNPC!.description;
      _roleController.text = widget.initialNPC!.role;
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
              widget.onSave(
                _nameController.text,
                _descriptionController.text,
                _roleController.text,
                _images,
              );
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
    super.dispose();
  }
}
