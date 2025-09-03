// models/adventure.dart
import 'dart:typed_data';

class Adventure {
  String title;
  String description;
  List<Uint8List> mapImages; // Множественные карты

  Adventure({
    this.title = 'New Adventure',
    this.description = '',
    this.mapImages = const [],
  });

  factory Adventure.fromJson(Map<String, dynamic> json) {
    return Adventure(
      title: json['title'] ?? 'New Adventure',
      description: json['description'] ?? '',
      mapImages: json['mapImages'] != null
          ? List<Uint8List>.from(
              json['mapImages'].map(
                (x) => Uint8List.fromList(List<int>.from(x)),
              ),
            )
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'mapImages': mapImages.map((x) => x.toList()).toList(),
    };
  }
}
