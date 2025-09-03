// services/storage_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/save_file.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  static const String _savesDirectory = 'adventure_saves';
  static const String _savesListFile = 'saves_list.json';

  Future<Directory> _getSavesDirectory() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final Directory savesDir = Directory('${appDocDir.path}/$_savesDirectory');
    if (!await savesDir.exists()) {
      await savesDir.create(recursive: true);
    }
    return savesDir;
  }

  Future<void> saveGame(SaveFile saveFile) async {
    try {
      final Directory savesDir = await _getSavesDirectory();
      final File file = File('${savesDir.path}/${saveFile.id}.json');

      await file.writeAsString(saveFile.toJsonString());

      // Update saves list
      await _updateSavesList(saveFile);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving game: $e');
      }
      rethrow;
    }
  }

  Future<void> _updateSavesList(SaveFile saveFile) async {
    final Directory savesDir = await _getSavesDirectory();
    final File listFile = File('${savesDir.path}/$_savesListFile');

    List<Map<String, dynamic>> savesList = [];

    if (await listFile.exists()) {
      final String content = await listFile.readAsString();
      savesList = List<Map<String, dynamic>>.from(jsonDecode(content));
    }

    // Remove old entry if exists
    savesList.removeWhere((save) => save['id'] == saveFile.id);

    // Add new entry
    savesList.add({
      'id': saveFile.id,
      'name': saveFile.name,
      'lastModified': saveFile.lastModified.toIso8601String(),
    });

    await listFile.writeAsString(jsonEncode(savesList));
  }

  Future<List<Map<String, dynamic>>> getSaveFilesList() async {
    try {
      final Directory savesDir = await _getSavesDirectory();
      final File listFile = File('${savesDir.path}/$_savesListFile');

      if (!await listFile.exists()) {
        return [];
      }

      final String content = await listFile.readAsString();
      return List<Map<String, dynamic>>.from(jsonDecode(content));
    } catch (e) {
      if (kDebugMode) {
        print('Error reading saves list: $e');
      }
      return [];
    }
  }

  Future<SaveFile> loadGame(String saveId) async {
    try {
      final Directory savesDir = await _getSavesDirectory();
      final File saveFile = File('${savesDir.path}/$saveId.json');

      if (!await saveFile.exists()) {
        throw Exception('Save file not found');
      }

      final String content = await saveFile.readAsString();
      return SaveFile.fromJsonString(content);
    } catch (e) {
      if (kDebugMode) {
        print('Error loading game: $e');
      }
      rethrow;
    }
  }

  Future<void> deleteSave(String saveId) async {
    try {
      final Directory savesDir = await _getSavesDirectory();
      final File saveFile = File('${savesDir.path}/$saveId.json');

      if (await saveFile.exists()) {
        await saveFile.delete();
      }

      // Update saves list
      final File listFile = File('${savesDir.path}/$_savesListFile');
      if (await listFile.exists()) {
        final String content = await listFile.readAsString();
        List<Map<String, dynamic>> savesList = List<Map<String, dynamic>>.from(
          jsonDecode(content),
        );
        savesList.removeWhere((save) => save['id'] == saveId);
        await listFile.writeAsString(jsonEncode(savesList));
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting save: $e');
      }
      rethrow;
    }
  }

  Future<void> renameSave(String saveId, String newName) async {
    try {
      final Directory savesDir = await _getSavesDirectory();
      final File listFile = File('${savesDir.path}/$_savesListFile');

      if (await listFile.exists()) {
        final String content = await listFile.readAsString();
        List<Map<String, dynamic>> savesList = List<Map<String, dynamic>>.from(
          jsonDecode(content),
        );

        for (var save in savesList) {
          if (save['id'] == saveId) {
            save['name'] = newName;
            save['lastModified'] = DateTime.now().toIso8601String();
            break;
          }
        }

        await listFile.writeAsString(jsonEncode(savesList));
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error renaming save: $e');
      }
      rethrow;
    }
  }
}
