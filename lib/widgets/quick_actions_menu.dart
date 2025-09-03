// widgets/quick_actions_menu.dart
import 'package:flutter/material.dart';

class QuickActionsMenu extends StatelessWidget {
  final VoidCallback onAddEvent;
  final VoidCallback onAddNPC;
  final VoidCallback onAddCutscene;
  final VoidCallback onSetStart;
  final VoidCallback onViewNPCs;
  final VoidCallback onViewCutscenes;
  final VoidCallback onSetMainMap;
  final VoidCallback onViewMainMap;
  final VoidCallback onArrange;
  final VoidCallback onExportPDF; // Добавляем новый callback

  const QuickActionsMenu({
    super.key,
    required this.onAddEvent,
    required this.onAddNPC,
    required this.onAddCutscene,
    required this.onSetStart,
    required this.onViewNPCs,
    required this.onViewCutscenes,
    required this.onSetMainMap,
    required this.onViewMainMap,
    required this.onArrange,
    required this.onExportPDF,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildActionButton(
                icon: Icons.add,
                label: 'Add Event',
                onPressed: onAddEvent,
              ),
              _buildActionButton(
                icon: Icons.person_add,
                label: 'Add NPC',
                onPressed: onAddNPC,
              ),
              _buildActionButton(
                icon: Icons.movie,
                label: 'Add Cutscene',
                onPressed: onAddCutscene,
              ),
              _buildActionButton(
                icon: Icons.play_arrow,
                label: 'Set Start',
                onPressed: onSetStart,
              ),
              _buildActionButton(
                icon: Icons.people,
                label: 'View NPCs',
                onPressed: onViewNPCs,
              ),
              _buildActionButton(
                icon: Icons.movie_filter,
                label: 'View Cutscenes',
                onPressed: onViewCutscenes,
              ),
              _buildActionButton(
                icon: Icons.map,
                label: 'Set Main Map',
                onPressed: onSetMainMap,
              ),
              _buildActionButton(
                icon: Icons.map_outlined,
                label: 'View Main Map',
                onPressed: onViewMainMap,
              ),
              _buildActionButton(
                icon: Icons.auto_awesome,
                label: 'Arrange',
                onPressed: onArrange,
              ),
              _buildActionButton(
                icon: Icons.picture_as_pdf,
                label: 'Export PDF',
                onPressed: onExportPDF,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 100,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        ),
      ),
    );
  }
}