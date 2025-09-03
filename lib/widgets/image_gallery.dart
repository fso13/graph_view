// widgets/image_gallery.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';

class ImageGallery extends StatelessWidget {
  final List<Uint8List> images;
  final Function(int index) onRemoveImage;
  final Function() onAddImage;
  final String emptyText;

  const ImageGallery({
    super.key,
    required this.images,
    required this.onRemoveImage,
    required this.onAddImage,
    this.emptyText = 'No images',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Images:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: onAddImage,
              child: const Text('Add Image'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        images.isEmpty
            ? Text(emptyText, style: const TextStyle(color: Colors.grey))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: images.asMap().entries.map((entry) {
                  final index = entry.key;
                  final image = entry.value;
                  return Stack(
                    children: [
                      GestureDetector(
                        onTap: () => _showImageDialog(context, image),
                        child: Image.memory(
                          image,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 12,
                              color: Colors.white,
                            ),
                            onPressed: () => onRemoveImage(index),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
      ],
    );
  }

  void _showImageDialog(BuildContext context, Uint8List image) {
    showDialog(
      context: context,
      builder: (context) => Dialog(child: Image.memory(image)),
    );
  }
}
