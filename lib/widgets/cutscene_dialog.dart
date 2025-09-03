// widgets/cutscene_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/cutscene.dart';
import 'image_gallery.dart';

class CutsceneDialog extends StatefulWidget {
  final Function(
    String title,
    String description,
    String dialogue,
    List<Uint8List> images,
  )
  onSave;
  final Cutscene? initialCutscene;

  const CutsceneDialog({super.key, required this.onSave, this.initialCutscene});

  @override
  State<CutsceneDialog> createState() => _CutsceneDialogState();
}

class _CutsceneDialogState extends State<CutsceneDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dialogueController = TextEditingController();
  List<Uint8List> _images = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.initialCutscene != null) {
      _titleController.text = widget.initialCutscene!.title;
      _descriptionController.text = widget.initialCutscene!.description;
      _dialogueController.text = widget.initialCutscene!.dialogue;
      _images = List.from(widget.initialCutscene!.images);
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
      title: Text(
        widget.initialCutscene == null ? 'Add Cutscene' : 'Edit Cutscene',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Cutscene Title'),
            ),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            TextField(
              controller: _dialogueController,
              decoration: const InputDecoration(labelText: 'Dialogue'),
              maxLines: 4,
            ),
            const SizedBox(height: 16),
            ImageGallery(
              images: _images,
              onRemoveImage: _removeImage,
              onAddImage: _pickImage,
              emptyText: 'No cutscene images',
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
            if (_titleController.text.isNotEmpty) {
              widget.onSave(
                _titleController.text,
                _descriptionController.text,
                _dialogueController.text,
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
    _titleController.dispose();
    _descriptionController.dispose();
    _dialogueController.dispose();
    super.dispose();
  }
}
