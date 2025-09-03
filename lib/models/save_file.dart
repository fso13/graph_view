// models/save_file.dart
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'event.dart';
import 'npc.dart';
import 'cutscene.dart';
import 'adventure.dart';

class SaveFile {
  final String id;
  final String name;
  final DateTime lastModified;
  final Map<String, Event> events;
  final Map<String, NPC> npcs;
  final Map<String, Cutscene> cutscenes;
  final String? startEventId;
  final Adventure adventure;

  SaveFile({
    String? id,
    required this.name,
    DateTime? lastModified,
    required this.events,
    required this.npcs,
    required this.cutscenes,
    this.startEventId,
    required this.adventure,
  }) : id = id ?? const Uuid().v4(),
       lastModified = lastModified ?? DateTime.now();

  factory SaveFile.fromJson(Map<String, dynamic> json) {
    return SaveFile(
      id: json['id'],
      name: json['name'],
      lastModified: DateTime.parse(json['lastModified']),
      events: Map<String, Event>.from(
        json['events'].map(
          (key, value) => MapEntry(key, Event.fromJson(value)),
        ),
      ),
      npcs: Map<String, NPC>.from(
        json['npcs'].map((key, value) => MapEntry(key, NPC.fromJson(value))),
      ),
      cutscenes: Map<String, Cutscene>.from(
        json['cutscenes'].map(
          (key, value) => MapEntry(key, Cutscene.fromJson(value)),
        ),
      ),
      startEventId: json['startEventId'],
      adventure: Adventure.fromJson(json['adventure']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lastModified': lastModified.toIso8601String(),
      'events': events.map((key, value) => MapEntry(key, value.toJson())),
      'npcs': npcs.map((key, value) => MapEntry(key, value.toJson())),
      'cutscenes': cutscenes.map((key, value) => MapEntry(key, value.toJson())),
      'startEventId': startEventId,
      'adventure': adventure.toJson(),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  static SaveFile fromJsonString(String jsonString) =>
      SaveFile.fromJson(jsonDecode(jsonString));
}
