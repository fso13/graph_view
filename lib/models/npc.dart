// models/npc.dart
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

class NPC {
  final String id;
  String name;
  String description;
  String role;
  Map<String, dynamic> attributes;
  List<Uint8List> images; // Множественные изображения

  NPC({
    String? id,
    required this.name,
    this.description = '',
    this.role = 'NPC',
    this.attributes = const {},
    this.images = const [],
  }) : id = id ?? const Uuid().v4();

  factory NPC.fromJson(Map<String, dynamic> json) {
    return NPC(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      role: json['role'] ?? 'NPC',
      attributes: Map<String, dynamic>.from(json['attributes'] ?? {}),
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
      'name': name,
      'description': description,
      'role': role,
      'attributes': attributes,
      'images': images.map((x) => x.toList()).toList(),
    };
  }
}
