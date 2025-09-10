// widgets/event_details_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/event.dart';
import '../models/npc.dart';
import '../models/cutscene.dart';
import '../providers/adventure_provider.dart';
import 'cutscene_dialog.dart';
import 'image_gallery.dart';

class EventDetailsDialog extends StatefulWidget {
  final Event event;
  final Function(Event) onUpdate;
  final VoidCallback onDelete;
  final AdventureProvider provider;

  const EventDetailsDialog({
    super.key,
    required this.event,
    required this.onUpdate,
    required this.onDelete,
    required this.provider,
  });

  @override
  State<EventDetailsDialog> createState() => _EventDetailsDialogState();
}

class _EventDetailsDialogState extends State<EventDetailsDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late List<String> _selectedNPCs;
  late List<String> _selectedNextEvents;
  late List<String> _selectedCutscenes;
  late List<Uint8List> _images;
  final ImagePicker _picker = ImagePicker();
  late Map<String, String> _connectionTexts;
  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _descriptionController = TextEditingController(
      text: widget.event.description,
    );
    _selectedNPCs = List.from(widget.event.npcIds);
    _selectedNextEvents = List.from(widget.event.nextEventIds);
    _selectedCutscenes = List.from(widget.event.cutsceneIds);
    _images = List.from(widget.event.images);
    _connectionTexts = Map.from(widget.event.connectionTexts);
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

  void _editConnectionText(BuildContext context, Event targetEvent) {
    final currentText = _connectionTexts[targetEvent.id] ?? '';
    final textController = TextEditingController(text: currentText);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Connection to: ${targetEvent.title}'),
        content: TextField(
          controller: textController,
          decoration: const InputDecoration(
            labelText: 'Connection Text',
            hintText: 'Enter text for this connection',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _connectionTexts[targetEvent.id] = textController.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addCutscene() {
    showDialog(
      context: context,
      builder: (context) => CutsceneDialog(
        onSave: (title, description, dialogue, images) {
          final cutscene = Cutscene(
            title: title,
            description: description,
            dialogue: dialogue,
            images: images,
          );
          widget.provider.addCutscene(cutscene);
          setState(() {
            _selectedCutscenes.add(cutscene.id);
          });
        },
      ),
    );
  }

  void _editCutscene(Cutscene cutscene) {
    showDialog(
      context: context,
      builder: (context) => CutsceneDialog(
        initialCutscene: cutscene,
        onSave: (title, description, dialogue, images) {
          final updatedCutscene = Cutscene(
            id: cutscene.id,
            title: title,
            description: description,
            dialogue: dialogue,
            images: images,
          );
          widget.provider.updateCutscene(cutscene.id, updatedCutscene);
          setState(() {});
        },
      ),
    );
  }

  void _viewCutscene(Cutscene cutscene) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cutscene.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cutscene.images.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    itemCount: cutscene.images.length,
                    itemBuilder: (context, index) {
                      return Image.memory(cutscene.images[index]);
                    },
                  ),
                ),
              const SizedBox(height: 16),
              if (cutscene.description.isNotEmpty) ...[
                Text(cutscene.description),
                const SizedBox(height: 16),
              ],
              if (cutscene.dialogue.isNotEmpty) ...[
                const Text(
                  'Dialogue:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(cutscene.dialogue),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.pop(context);
              _editCutscene(cutscene);
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewNPC(NPC npc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(npc.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (npc.images.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    itemCount: npc.images.length,
                    itemBuilder: (context, index) {
                      return Image.memory(npc.images[index]);
                    },
                  ),
                ),
              const SizedBox(height: 16),
              Text('Role: ${npc.role}'),
              const SizedBox(height: 8),
              if (npc.description.isNotEmpty) ...[
                Text('Description: ${npc.description}'),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _setAsStartEvent() {
    final provider = widget.provider;
    provider.setStartEvent(widget.event.id);

    // Закрываем диалог и обновляем родительский экран
    Navigator.pop(context);
    widget.onUpdate(widget.event); // Уведомляем об обновлении
  }

  @override
  Widget build(BuildContext context) {
    final availableEvents = widget.provider.events.values
        .where((e) => e.id != widget.event.id)
        .toList();
    final availableNPCs = widget.provider.npcs.values.toList();
    final availableCutscenes = widget.provider.cutscenes.values.toList();
    final isStartEvent = widget.provider.startEventId == widget.event.id;

    return AlertDialog(
      title: Row(
        children: [
          const Text('Event Details'),
          const Spacer(),
          if (isStartEvent)
            const Icon(Icons.play_arrow, color: Colors.green, size: 20),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Images section
            ImageGallery(
              images: _images,
              onRemoveImage: _removeImage,
              onAddImage: _pickImage,
              emptyText: 'No event images',
            ),

            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Event Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Start Event:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                if (isStartEvent)
                  const Text('Yes', style: TextStyle(color: Colors.green)),
                if (!isStartEvent)
                  const Text('No', style: TextStyle(color: Colors.grey)),
                const Spacer(),
                if (!isStartEvent)
                  ElevatedButton(
                    onPressed: _setAsStartEvent,
                    child: const Text('Set as Start'),
                  ),
              ],
            ),

            const SizedBox(height: 16),
            const Text(
              'Connected NPCs:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...availableNPCs.map(
              (npc) => CheckboxListTile(
                title: Row(
                  children: [
                    if (npc.images.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Image.memory(
                          npc.images.first,
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(npc.name),
                          Text(
                            npc.role,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                value: _selectedNPCs.contains(npc.id),
                onChanged: (selected) {
                  setState(() {
                    if (selected == true) {
                      _selectedNPCs = List.from(_selectedNPCs)..add(npc.id);
                    } else {
                      _selectedNPCs = List.from(_selectedNPCs)..remove(npc.id);
                    }
                  });
                },
                secondary: IconButton(
                  icon: const Icon(Icons.visibility, size: 20),
                  onPressed: () => _viewNPC(npc),
                ),
              ),
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Cutscenes:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addCutscene,
                ),
              ],
            ),
            ...availableCutscenes.map(
              (cutscene) => ListTile(
                leading: cutscene.images.isNotEmpty
                    ? Image.memory(
                        cutscene.images.first,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.movie),
                title: Text(cutscene.title),
                subtitle: cutscene.description.isNotEmpty
                    ? Text(
                        cutscene.description,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                trailing: Checkbox(
                  value: _selectedCutscenes.contains(cutscene.id),
                  // В onChanged чекбокса Cutscenes:
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        _selectedCutscenes = List.from(_selectedCutscenes)
                          ..add(cutscene.id);
                      } else {
                        _selectedCutscenes = List.from(_selectedCutscenes)
                          ..remove(cutscene.id);
                      }
                    });
                  },
                ),
                onTap: () => _viewCutscene(cutscene),
              ),
            ),

            const SizedBox(height: 16),
            const Text(
              'Next Events:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...availableEvents.map(
              (targetEvent) => ListTile(
                leading: targetEvent.images.isNotEmpty
                    ? Image.memory(
                        targetEvent.images.first,
                        width: 30,
                        height: 30,
                        fit: BoxFit.cover,
                      )
                    : null,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(targetEvent.title),
                    if (_connectionTexts[targetEvent.id]?.isNotEmpty == true)
                      Text(
                        _connectionTexts[targetEvent.id]!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_note, size: 18),
                      onPressed: () =>
                          _editConnectionText(context, targetEvent),
                      tooltip: 'Edit connection text',
                    ),
                    Checkbox(
                      value: _selectedNextEvents.contains(targetEvent.id),
                      onChanged: (selected) {
                        setState(() {
                          if (selected == true) {
                            _selectedNextEvents = List.from(_selectedNextEvents)
                              ..add(targetEvent.id);
                          } else {
                            _selectedNextEvents = List.from(_selectedNextEvents)
                              ..remove(targetEvent.id);
                            _connectionTexts = Map.from(_connectionTexts)
                              ..remove(targetEvent.id);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: widget.onDelete,
          child: const Text('Delete', style: TextStyle(color: Colors.red)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final updatedEvent = Event(
              id: widget.event.id,
              title: _titleController.text,
              description: _descriptionController.text,
              connectionTexts: _connectionTexts,
              nextEventIds: _selectedNextEvents,
              npcIds: _selectedNPCs,
              cutsceneIds: _selectedCutscenes,
              images: _images,
            );
            widget.onUpdate(updatedEvent);
            Navigator.pop(context);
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
    super.dispose();
  }
}
