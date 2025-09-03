// widgets/draggable_event_node.dart
import 'package:flutter/material.dart';
import 'package:graph_view/widgets/event_node.dart';
import '../models/event.dart';

class DraggableEventNode extends StatefulWidget {
  final Event? event;
  final bool isStart;
  final VoidCallback onTap;
  final Function(DragUpdateDetails, String?) onDragUpdate;

  const DraggableEventNode({
    super.key,
    required this.event,
    required this.isStart,
    required this.onTap,
    required this.onDragUpdate,
  });

  @override
  State<DraggableEventNode> createState() => _DraggableEventNodeState();
}

class _DraggableEventNodeState extends State<DraggableEventNode> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onPanStart: (details) {
        setState(() {
          _isDragging = true;
        });
      },
      onPanUpdate: (details) {
        widget.onDragUpdate(details, widget.event?.id);
      },
      onPanEnd: (details) {
        setState(() {
          _isDragging = false;
        });
      },
      onPanCancel: () {
        setState(() {
          _isDragging = false;
        });
      },
      child: Material(
        elevation: _isDragging ? 8 : 4,
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
        child: EventNode(
          event: widget.event,
          onTap: widget.onTap,
          isStart: widget.isStart,
        ),
      ),
    );
  }
}
