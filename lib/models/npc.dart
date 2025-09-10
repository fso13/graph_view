// models/npc.dart
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

class NPC {
  final String id;
  String name;
  String description;
  String role;
  List<Uint8List> images;
  Map<String, dynamic> attributes;

  // D&D характеристики
  String armorClass;
  String hitPoints;
  String speed;
  String strength;
  String dexterity;
  String constitution;
  String intelligence;
  String wisdom;
  String charisma;
  String savingThrows;
  String skills;
  String abilities;
  String attacks;
  String spells;

  NPC({
    String? id,
    required this.name,
    this.description = '',
    this.role = 'NPC',
    this.images = const [],
    this.attributes = const {},
    // D&D характеристики по умолчанию
    this.armorClass = '',
    this.hitPoints = '',
    this.speed = '',
    this.strength = '',
    this.dexterity = '',
    this.constitution = '',
    this.intelligence = '',
    this.wisdom = '',
    this.charisma = '',
    this.savingThrows = '',
    this.skills = '',
    this.abilities = '',
    this.attacks = '',
    this.spells = '',
  }) : id = id ?? const Uuid().v4();

  factory NPC.fromJson(Map<String, dynamic> json) {
    return NPC(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      role: json['role'] ?? 'NPC',
      images: json['images'] != null 
          ? List<Uint8List>.from(json['images'].map((x) => Uint8List.fromList(List<int>.from(x))))
          : [],
      attributes: Map<String, dynamic>.from(json['attributes'] ?? {}),
      armorClass: json['armorClass'] ?? '',
      hitPoints: json['hitPoints'] ?? '',
      speed: json['speed'] ?? '',
      strength: json['strength'] ?? '',
      dexterity: json['dexterity'] ?? '',
      constitution: json['constitution'] ?? '',
      intelligence: json['intelligence'] ?? '',
      wisdom: json['wisdom'] ?? '',
      charisma: json['charisma'] ?? '',
      savingThrows: json['savingThrows'] ?? '',
      skills: json['skills'] ?? '',
      abilities: json['abilities'] ?? '',
      attacks: json['attacks'] ?? '',
      spells: json['spells'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'role': role,
      'images': images.map((x) => x.toList()).toList(),
      'attributes': attributes,
      'armorClass': armorClass,
      'hitPoints': hitPoints,
      'speed': speed,
      'strength': strength,
      'dexterity': dexterity,
      'constitution': constitution,
      'intelligence': intelligence,
      'wisdom': wisdom,
      'charisma': charisma,
      'savingThrows': savingThrows,
      'skills': skills,
      'abilities': abilities,
      'attacks': attacks,
      'spells': spells,
    };
  }
}