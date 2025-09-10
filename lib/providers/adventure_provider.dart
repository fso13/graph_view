// providers/adventure_provider.dart
import 'package:flutter/foundation.dart';
import '../models/event.dart';
import '../models/npc.dart';
import '../models/cutscene.dart';
import '../models/adventure.dart';
import '../models/save_file.dart';
import '../services/storage_service.dart';

class AdventureProvider with ChangeNotifier {
  final Map<String, Event> _events = {};
  final Map<String, NPC> _npcs = {};
  final Map<String, Cutscene> _cutscenes = {};
  String? _startEventId;
  Adventure _adventure = Adventure();
  String? _currentSaveId;
  String _currentSaveName = 'Untitled Adventure';

  Map<String, Event> get events => _events;
  Map<String, NPC> get npcs => _npcs;
  Map<String, Cutscene> get cutscenes => _cutscenes;
  String? get startEventId => _startEventId;
  Adventure get adventure => _adventure;
  List<Uint8List> get mapImages => _adventure.mapImages;
  String? get currentSaveId => _currentSaveId;
  String get currentSaveName => _currentSaveName;

  // Save/load methods
  Future<void> saveGame({String? saveName}) async {
    if (saveName != null) {
      _currentSaveName = saveName;
    }

    final saveFile = SaveFile(
      name: _currentSaveName,
      events: Map.from(_events),
      npcs: Map.from(_npcs),
      cutscenes: Map.from(_cutscenes),
      startEventId: _startEventId,
      adventure: _adventure,
    );

    await StorageService().saveGame(saveFile);
    _currentSaveId = saveFile.id;
    
    notifyListeners();
  }

// В AdventureProvider добавьте в метод loadGame:
Future<void> loadGame(String saveId) async {
  final saveFile = await StorageService().loadGame(saveId);
  
  _events.clear();
  _events.addAll(saveFile.events);
  
  _npcs.clear();
  _npcs.addAll(saveFile.npcs);
  
  _cutscenes.clear();
  _cutscenes.addAll(saveFile.cutscenes);
  
  _startEventId = saveFile.startEventId;
  _adventure = saveFile.adventure;
  _currentSaveId = saveFile.id;
  _currentSaveName = saveFile.name;
  
  notifyListeners(); // Это уведомит AdventureGraphScreen о необходимости перестроить граф
}

  void newGame() {
    _events.clear();
    _npcs.clear();
    _cutscenes.clear();
    _startEventId = null;
    _adventure = Adventure();
    _currentSaveId = null;
    _currentSaveName = 'Untitled Adventure';
    
    notifyListeners();
  }

  Future<void> renameCurrentSave(String newName) async {
    if (_currentSaveId != null) {
      await StorageService().renameSave(_currentSaveId!, newName);
      _currentSaveName = newName;
      notifyListeners();
    }
  }

  Future<void> deleteSave(String saveId) async {
    await StorageService().deleteSave(saveId);
    if (_currentSaveId == saveId) {
      _currentSaveId = null;
      _currentSaveName = 'Untitled Adventure';
    }
    notifyListeners();
  }

  // Adventure methods
  void updateAdventure(Adventure adventure) {
    _adventure = adventure;
    notifyListeners();
  }

  void addMapImage(Uint8List image) {
    _adventure.mapImages.add(image);
    notifyListeners();
  }

  void removeMapImage(int index) {
    if (index >= 0 && index < _adventure.mapImages.length) {
      _adventure.mapImages.removeAt(index);
      notifyListeners();
    }
  }

  void setMainMapImage(Uint8List? image) {
    if (image != null) {
      _adventure.mapImages = [image];
    } else {
      _adventure.mapImages.clear();
    }
    notifyListeners();
  }

  Uint8List? get mainMapImage => _adventure.mapImages.isNotEmpty ? _adventure.mapImages.first : null;

  // Event methods
  void addEvent(Event event) {
    _events[event.id] = event;
    notifyListeners();
  }

// providers/adventure_provider.dart
void updateEvent(String id, Event newEvent) {
  if (_events.containsKey(id)) {
    // Создаем полностью новый объект Event
    final updatedEvent = Event(
      id: newEvent.id,
      title: newEvent.title,
      description: newEvent.description,
      connectionTexts: Map.from(newEvent.connectionTexts),
      nextEventIds: List.from(newEvent.nextEventIds),
      npcIds: List.from(newEvent.npcIds),
      cutsceneIds: List.from(newEvent.cutsceneIds),
      images: List.from(newEvent.images),
    );
    _events[id] = updatedEvent;
    notifyListeners();
  }
}
void deleteEvent(String id) {
  _events.remove(id);
  // Remove references from other events - создаем новые списки
  for (var event in _events.values) {
    if (event.nextEventIds.contains(id)) {
      final updatedNextEvents = List<String>.from(event.nextEventIds)..remove(id);
      final updatedEvent = Event(
        id: event.id,
        title: event.title,
        description: event.description,
        connectionTexts: Map.from(event.connectionTexts),
        nextEventIds: updatedNextEvents,
        npcIds: List.from(event.npcIds),
        cutsceneIds: List.from(event.cutsceneIds),
        images: List.from(event.images),
      );
      _events[event.id] = updatedEvent;
    }
  }
  if (_startEventId == id) {
    _startEventId = null;
  }
  notifyListeners();
}

  void addEventImage(String eventId, Uint8List image) {
    if (_events.containsKey(eventId)) {
      _events[eventId]!.images.add(image);
      notifyListeners();
    }
  }

  void removeEventImage(String eventId, int index) {
    if (_events.containsKey(eventId) && index >= 0 && index < _events[eventId]!.images.length) {
      _events[eventId]!.images.removeAt(index);
      notifyListeners();
    }
  }

  // NPC methods
  void addNPC(NPC npc) {
    _npcs[npc.id] = npc;
    notifyListeners();
  }

  void updateNPC(String id, NPC npc) {
    _npcs[id] = npc;
    notifyListeners();
  }

void deleteNPC(String id) {
  _npcs.remove(id);
  // Remove NPC from events - создаем новые списки
  for (var event in _events.values) {
    if (event.npcIds.contains(id)) {
      final updatedNpcIds = List<String>.from(event.npcIds)..remove(id);
      final updatedEvent = Event(
        id: event.id,
        title: event.title,
        description: event.description,
        connectionTexts: Map.from(event.connectionTexts),
        nextEventIds: List.from(event.nextEventIds),
        npcIds: updatedNpcIds,
        cutsceneIds: List.from(event.cutsceneIds),
        images: List.from(event.images),
      );
      _events[event.id] = updatedEvent;
    }
  }
  notifyListeners();
}

  void addNPCImage(String npcId, Uint8List image) {
    if (_npcs.containsKey(npcId)) {
      _npcs[npcId]!.images.add(image);
      notifyListeners();
    }
  }

  void removeNPCImage(String npcId, int index) {
    if (_npcs.containsKey(npcId) && index >= 0 && index < _npcs[npcId]!.images.length) {
      _npcs[npcId]!.images.removeAt(index);
      notifyListeners();
    }
  }

  // Cutscene methods
  void addCutscene(Cutscene cutscene) {
    _cutscenes[cutscene.id] = cutscene;
    notifyListeners();
  }

  void updateCutscene(String id, Cutscene cutscene) {
    _cutscenes[id] = cutscene;
    notifyListeners();
  }

void deleteCutscene(String id) {
  _cutscenes.remove(id);
  // Remove cutscene from events - создаем новые списки
  for (var event in _events.values) {
    if (event.cutsceneIds.contains(id)) {
      final updatedCutsceneIds = List<String>.from(event.cutsceneIds)..remove(id);
      final updatedEvent = Event(
        id: event.id,
        title: event.title,
        description: event.description,
        connectionTexts: Map.from(event.connectionTexts),
        nextEventIds: List.from(event.nextEventIds),
        npcIds: List.from(event.npcIds),
        cutsceneIds: updatedCutsceneIds,
        images: List.from(event.images),
      );
      _events[event.id] = updatedEvent;
    }
  }
  notifyListeners();
}

  void addCutsceneImage(String cutsceneId, Uint8List image) {
    if (_cutscenes.containsKey(cutsceneId)) {
      _cutscenes[cutsceneId]!.images.add(image);
      notifyListeners();
    }
  }

  void removeCutsceneImage(String cutsceneId, int index) {
    if (_cutscenes.containsKey(cutsceneId) && index >= 0 && index < _cutscenes[cutsceneId]!.images.length) {
      _cutscenes[cutsceneId]!.images.removeAt(index);
      notifyListeners();
    }
  }

  // Start event
  void setStartEvent(String? eventId) {
    _startEventId = eventId;
    notifyListeners();
  }

  // Get connected NPCs for an event
  List<NPC> getNPCsForEvent(String eventId) {
    final event = _events[eventId];
    if (event == null) return [];
    return event.npcIds.map((npcId) => _npcs[npcId]).whereType<NPC>().toList();
  }

  // Get cutscenes for an event
  List<Cutscene> getCutscenesForEvent(String eventId) {
    final event = _events[eventId];
    if (event == null) return [];
    return event.cutsceneIds.map((cutsceneId) => _cutscenes[cutsceneId]).whereType<Cutscene>().toList();
  }

  // Clear all data
  void clearAll() {
    _events.clear();
    _npcs.clear();
    _cutscenes.clear();
    _startEventId = null;
    _adventure = Adventure();
    notifyListeners();
  }
}