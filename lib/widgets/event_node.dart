// widgets/event_node.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../providers/adventure_provider.dart';

class EventNode extends StatelessWidget {
  final Event? event;
  final VoidCallback onTap;
  final bool isStart;
  final AdventureProvider? provider;

  const EventNode({
    super.key,
    required this.event,
    required this.onTap,
    this.isStart = false,
    this.provider,
  });

  // widgets/event_node.dart
  @override
  Widget build(BuildContext context) {
    final effectiveProvider =
        provider ?? Provider.of<AdventureProvider>(context, listen: false);
    final npcs = event != null
        ? effectiveProvider.getNPCsForEvent(event!.id)
        : [];
    final cutscenes = event != null
        ? effectiveProvider.getCutscenesForEvent(event!.id)
        : [];

    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 160, // Немного шире для лучшего отображения
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isStart ? Colors.blue[50] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isStart ? Colors.blue : Colors.grey[300]!,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок события
            Row(
              children: [
                if (isStart)
                  const Icon(Icons.play_arrow, size: 16, color: Colors.blue),
                Expanded(
                  child: Text(
                    event?.title ?? 'Unknown Event',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: isStart ? Colors.blue[900] : Colors.black,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            // NPC
            if (npcs.isNotEmpty)
              Text(
                'NPC: ${npcs.map((npc) => npc.name).take(2).join(', ')}${npcs.length > 2 ? '...' : ''}',
                style: const TextStyle(fontSize: 10, color: Colors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

            // Cutscenes
            if (cutscenes.isNotEmpty)
              Text(
                'Scenes: ${cutscenes.length}',
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),

            // Исходящие связи
            if (event?.nextEventIds.isNotEmpty == true)
              Text(
                'Connections: ${event!.nextEventIds.length}',
                style: const TextStyle(fontSize: 10, color: Colors.blue),
              ),
          ],
        ),
      ),
    );
  }
}
