// models/cutscene.dart
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

class Cutscene {
  final String id;
  String title;
  String description;
  String dialogue;
  List<Uint8List> images; // Множественные изображения
  Map<String, dynamic> metadata;

  Cutscene({
    String? id,
    required this.title,
    this.description = '',
    this.dialogue = '',
    this.images = const [],
    this.metadata = const {},
  }) : id = id ?? const Uuid().v4();

  factory Cutscene.fromJson(Map<String, dynamic> json) {
    return Cutscene(
      id: json['id'],
      title: json['title'],
      description: json['description'] ?? '',
      dialogue: json['dialogue'] ?? '',
      images: json['images'] != null
          ? List<Uint8List>.from(
              json['images'].map((x) => Uint8List.fromList(List<int>.from(x))),
            )
          : [],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dialogue': dialogue,
      'images': images.map((x) => x.toList()).toList(),
      'metadata': metadata,
    };
  }
}
