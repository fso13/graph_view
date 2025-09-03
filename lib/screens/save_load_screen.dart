// screens/save_load_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/adventure_provider.dart';
import '../services/storage_service.dart';
import 'adventure_graph_screen.dart';

class SaveLoadScreen extends StatefulWidget {
  final bool isSaveMode;

  const SaveLoadScreen({super.key, this.isSaveMode = false});

  @override
  State<SaveLoadScreen> createState() => _SaveLoadScreenState();
}

class _SaveLoadScreenState extends State<SaveLoadScreen> {
  final TextEditingController _saveNameController = TextEditingController();
  List<Map<String, dynamic>> _savesList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavesList();
  }

  Future<void> _loadSavesList() async {
    setState(() => _isLoading = true);
    _savesList = await StorageService().getSaveFilesList();
    setState(() => _isLoading = false);
  }

  Future<void> _saveGame(BuildContext context, String name) async {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    await provider.saveGame(saveName: name);

    // Возвращаемся к редактору после сохранения
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AdventureGraphScreen()),
    );
  }

  // В методе _loadGame SaveLoadScreen:
  Future<void> _loadGame(BuildContext context, String saveId) async {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    await provider.loadGame(saveId);

    // Даем время для обновления состояния перед навигацией
    await Future.delayed(const Duration(milliseconds: 100));

    // Возвращаемся к редактору после загрузки
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const AdventureGraphScreen()),
    );
  }

  Future<void> _deleteSave(String saveId) async {
    await StorageService().deleteSave(saveId);
    await _loadSavesList();
  }

  Future<void> _renameSave(String saveId, String newName) async {
    await StorageService().renameSave(saveId, newName);
    await _loadSavesList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isSaveMode ? 'Save Game' : 'Load Game'),
        actions: [
          if (widget.isSaveMode)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                _saveNameController.text = provider.currentSaveName;
                showDialog(
                  context: context,
                  builder: (context) => _buildSaveDialog(context),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              // Возвращаемся к редактору
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdventureGraphScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _savesList.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.isSaveMode ? 'No saves yet' : 'No saved games',
                    style: const TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  if (!widget.isSaveMode)
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AdventureGraphScreen(),
                          ),
                        );
                      },
                      child: const Text('Create New Adventure'),
                    ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _savesList.length,
              itemBuilder: (context, index) {
                final save = _savesList[index];
                return ListTile(
                  leading: const Icon(Icons.save),
                  title: Text(save['name']),
                  subtitle: Text(
                    'Last modified: ${DateTime.parse(save['lastModified']).toString()}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!widget.isSaveMode)
                        IconButton(
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => _loadGame(context, save['id']),
                        ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () {
                          _saveNameController.text = save['name'];
                          showDialog(
                            context: context,
                            builder: (context) =>
                                _buildRenameDialog(context, save['id']),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteSave(save['id']),
                      ),
                    ],
                  ),
                  onTap: widget.isSaveMode
                      ? null
                      : () => _loadGame(context, save['id']),
                );
              },
            ),
    );
  }

  Widget _buildSaveDialog(BuildContext context) {
    return AlertDialog(
      title: const Text('Save Game'),
      content: TextField(
        controller: _saveNameController,
        decoration: const InputDecoration(labelText: 'Save Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_saveNameController.text.isNotEmpty) {
              _saveGame(context, _saveNameController.text);
              Navigator.pop(context);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _buildRenameDialog(BuildContext context, String saveId) {
    return AlertDialog(
      title: const Text('Rename Save'),
      content: TextField(
        controller: _saveNameController,
        decoration: const InputDecoration(labelText: 'New Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_saveNameController.text.isNotEmpty) {
              _renameSave(saveId, _saveNameController.text);
              Navigator.pop(context);
            }
          },
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
