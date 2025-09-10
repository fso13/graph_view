// models/event.dart
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

class Event {
  final String id;
  String title;
  String description;
  Map<String, String> connectionTexts; // Текст для каждой связи
  List<String> nextEventIds;
  List<String> npcIds;
  List<String> cutsceneIds;
  Map<String, dynamic> conditions;
  List<Uint8List> images;

  Event({
    String? id,
    required this.title,
    this.description = '',
    this.connectionTexts = const {},
    this.nextEventIds = const [],
    this.npcIds = const [],
    this.cutsceneIds = const [],
    this.conditions = const {},
    this.images = const [],
  }) : id = id ?? const Uuid().v4();

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'],
      title: json['title'],
      description: json['description'] ?? '',
      connectionTexts: Map<String, String>.from(json['connectionTexts'] ?? {}),
      nextEventIds: List<String>.from(json['nextEventIds'] ?? []),
      npcIds: List<String>.from(json['npcIds'] ?? []),
      cutsceneIds: List<String>.from(json['cutsceneIds'] ?? []),
      conditions: Map<String, dynamic>.from(json['conditions'] ?? {}),
      images: json['images'] != null
          ? List<Uint8List>.from(
              json['images'].map((x) => Uint8List.fromList(List<int>.from(x))),
            )
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'connectionTexts': connectionTexts,
      'nextEventIds': nextEventIds,
      'npcIds': npcIds,
      'cutsceneIds': cutsceneIds,
      'conditions': conditions,
      'images': images.map((x) => x.toList()).toList(),
    };
  }

  String getConnectionText(String targetEventId) {
    return connectionTexts[targetEventId] ?? '';
  }

// models/event.dart
void setConnectionText(String targetEventId, String text) {
  // Создаем новую map вместо изменения существующей
  final newConnectionTexts = Map<String, String>.from(connectionTexts);
  newConnectionTexts[targetEventId] = text;
  connectionTexts = newConnectionTexts;
}
}
