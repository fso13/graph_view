// screens/adventure_graph_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:graphview/graphview.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/adventure_provider.dart';
import '../models/event.dart';
import '../models/npc.dart';
import '../models/cutscene.dart';
import '../widgets/event_node.dart';
import '../widgets/event_dialog.dart';
import '../widgets/npc_dialog.dart';
import '../widgets/cutscene_dialog.dart';
import '../widgets/quick_actions_menu.dart';
import '../widgets/event_details_dialog.dart';
import 'save_load_screen.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../services/pdf_export_service.dart';

class AdventureGraphScreen extends StatefulWidget {
  const AdventureGraphScreen({super.key});

  @override
  State<AdventureGraphScreen> createState() => _AdventureGraphScreenState();
}

class _AdventureGraphScreenState extends State<AdventureGraphScreen> {
  final Graph graph = Graph();
  FruchtermanReingoldAlgorithm? algorithm;
  Map<String, Offset> nodePositions = {};
  final Size _graphSize = const Size(3000, 3000);
  String? _draggedNodeId;
  Offset? _dragStartPosition;
  final TextEditingController _saveNameController = TextEditingController();
  TransformationController _transformationController =
      TransformationController();
  bool _isGraphBuilt = false;

  @override
  void initState() {
    super.initState();
    algorithm = FruchtermanReingoldAlgorithm(iterations: 1000);
    _transformationController = TransformationController();

    // Инициализируем граф после построения UI
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeGraph();
    });
  }

  void _initializeGraph() {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    if (mounted) {
      setState(() {
        _buildGraph(provider, centerOnStart: true);
        _isGraphBuilt = true;
      });
    }
  }

  void _buildGraph(AdventureProvider provider, {bool centerOnStart = true}) {
    graph.nodes.clear();
    graph.edges.clear();

    final oldPositions = Map<String, Offset>.from(nodePositions);

    // Добавляем все события в граф
    for (var event in provider.events.values) {
      graph.addNode(Node.Id(event.id));
    }

    // Строим связи между событиями
    for (var event in provider.events.values) {
      final eventNode = Node.Id(event.id);

      for (var nextEventId in event.nextEventIds) {
        if (provider.events.containsKey(nextEventId)) {
          final nextEventNode = Node.Id(nextEventId);
          graph.addEdge(eventNode, nextEventNode);
        }
      }
    }

    _initializeNodePositions(provider, oldPositions);

    // Центрируем на стартовом событии после построения графа
    if (centerOnStart && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _centerOnStartEvent(provider);
      });
    }
  }

  void _centerOnStartEvent(AdventureProvider provider) {
    // Получаем размеры экрана/окна
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;

    if (provider.startEventId != null &&
        nodePositions.containsKey(provider.startEventId)) {
      final startPosition = nodePositions[provider.startEventId]!;

      // Вычисляем смещение для центрирования на экране
      // Учитываем текущий масштаб трансформации
      final currentScale = _transformationController.value.getMaxScaleOnAxis();
      final scaledScreenCenter = Offset(
        screenWidth / 2 / currentScale,
        screenHeight / 2 / currentScale,
      );
      final offset = scaledScreenCenter - startPosition;

      _transformationController.value = Matrix4.identity()
        ..translate(offset.dx, offset.dy)
        ..scale(currentScale); // Сохраняем текущий масштаб
    } else if (provider.events.isNotEmpty) {
      // Если нет стартового события, центрируем на первом событии
      final firstEventId = provider.events.keys.first;
      if (nodePositions.containsKey(firstEventId)) {
        final firstPosition = nodePositions[firstEventId]!;

        final currentScale = _transformationController.value
            .getMaxScaleOnAxis();
        final scaledScreenCenter = Offset(
          screenWidth / 2 / currentScale,
          screenHeight / 2 / currentScale,
        );
        final offset = scaledScreenCenter - firstPosition;

        _transformationController.value = Matrix4.identity()
          ..translate(offset.dx, offset.dy)
          ..scale(currentScale);
      }
    }
  }

  void _initializeNodePositions(
    AdventureProvider provider,
    Map<String, Offset> oldPositions,
  ) {
    final nodes = graph.nodes;
    final center = Offset(_graphSize.width / 2, _graphSize.height / 2);

    for (var node in nodes) {
      final eventId = node.key?.value;
      if (eventId != null) {
        // Сохраняем старую позицию или создаем новую
        if (oldPositions.containsKey(eventId)) {
          nodePositions[eventId] = oldPositions[eventId]!;
        } else {
          // Распределяем узлы по кругу для начального размещения
          final index = nodes.toList().indexOf(node);
          final angle = 2 * 3.14159 * index / nodes.length;
          final radius = 400.0;
          final position = Offset(
            center.dx + radius * cos(angle),
            center.dy + radius * sin(angle),
          );
          nodePositions[eventId] = position;
        }
      }
    }
  }

  Offset _getNodePosition(Node node) {
    final eventId = node.key?.value;
    return eventId != null
        ? nodePositions[eventId] ?? Offset.zero
        : Offset.zero;
  }

  void _handleNodeDragStart(String eventId, Offset position) {
    setState(() {
      _draggedNodeId = eventId;
      _dragStartPosition = position;
    });
  }

  void _handleNodeDragUpdate(String eventId, Offset delta) {
    if (_draggedNodeId == eventId && _dragStartPosition != null) {
      setState(() {
        final newPosition = _dragStartPosition! + delta;
        nodePositions[eventId] = newPosition;
        _dragStartPosition = newPosition;
      });
    }
  }

  void _handleNodeDragEnd() {
    setState(() {
      _draggedNodeId = null;
      _dragStartPosition = null;
    });
  }

  void _saveGame(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    if (provider.currentSaveId == null) {
      _saveNameController.text = provider.currentSaveName;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Save Game'),
          content: TextField(
            controller: _saveNameController,
            decoration: const InputDecoration(labelText: 'Save Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_saveNameController.text.isNotEmpty) {
                  provider.saveGame(saveName: _saveNameController.text);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Game saved successfully')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } else {
      provider.saveGame();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Game saved successfully')));
    }
  }

  void _loadGame(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SaveLoadScreen(isSaveMode: false),
      ),
    );
  }

  void _arrangeNodes(AdventureProvider provider) {
    setState(() {
      nodePositions.clear();
      _buildGraph(provider, centerOnStart: true);
    });
  }

  void _showAddEventDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => EventDialog(
        onSave: (title, description, images) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          final event = Event(
            title: title,
            description: description,
            images: images,
          );
          provider.addEvent(event);

          // Если это первое событие, делаем его стартовым и центрируем
          if (provider.events.length == 1) {
            provider.setStartEvent(event.id);
            // Центрируем на новом событии
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  nodePositions[event.id] = Offset(
                    _graphSize.width / 2,
                    _graphSize.height / 2,
                  );
                  _transformationController.value = Matrix4.identity();
                  _buildGraph(provider, centerOnStart: false);
                });
              }
            });
          } else {
            setState(() {
              _buildGraph(provider, centerOnStart: false);
            });
          }
        },
      ),
    );
  }

  void _showAddNPCDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => NPCDialog(
        onSave: (name, description, role, images) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          final npc = NPC(
            name: name,
            description: description,
            role: role,
            images: images,
          );
          provider.addNPC(npc);
        },
      ),
    );
  }

  void _showAddCutsceneDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => CutsceneDialog(
        onSave: (title, description, dialogue, images) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          final cutscene = Cutscene(
            title: title,
            description: description,
            dialogue: dialogue,
            images: images,
          );
          provider.addCutscene(cutscene);
        },
      ),
    );
  }

  void _showEventDetails(BuildContext context, Event? event) {
    if (event == null) return;

    showDialog(
      context: context,
      builder: (context) => EventDetailsDialog(
        event: event,
        onUpdate: (updatedEvent) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          provider.updateEvent(event.id, updatedEvent);
          setState(() {
            _buildGraph(provider, centerOnStart: false);
          });
        },
        onDelete: () {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          provider.deleteEvent(event.id);
          setState(() {
            _buildGraph(provider, centerOnStart: true);
          });
          Navigator.pop(context);
        },
        provider: Provider.of<AdventureProvider>(context, listen: false),
      ),
    );
  }

  void _showAllNPCsDialog(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    final npcs = provider.npcs.values.toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('All NPCs'),
        content: SizedBox(
          width: 300,
          child: npcs.isEmpty
              ? const Text('No NPCs available')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: npcs.length,
                  itemBuilder: (context, index) {
                    final npc = npcs[index];
                    return ListTile(
                      leading: npc.images.isNotEmpty
                          ? Image.memory(
                              npc.images.first,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.person),
                      title: Text(npc.name),
                      subtitle: Text(npc.role),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, size: 20),
                        onPressed: () {
                          provider.deleteNPC(npc.id);
                          Navigator.pop(context);
                          _showAllNPCsDialog(context);
                        },
                      ),
                      onTap: () => _viewNPCDetails(context, npc),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewNPCDetails(BuildContext context, NPC npc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(npc.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (npc.images.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    itemCount: npc.images.length,
                    itemBuilder: (context, index) {
                      return Image.memory(npc.images[index]);
                    },
                  ),
                ),
              const SizedBox(height: 16),
              Text('Role: ${npc.role}'),
              const SizedBox(height: 8),
              if (npc.description.isNotEmpty) ...[
                Text('Description: ${npc.description}'),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAllCutscenesDialog(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    final cutscenes = provider.cutscenes.values.toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('All Cutscenes'),
        content: SizedBox(
          width: 300,
          child: cutscenes.isEmpty
              ? const Text('No cutscenes available')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: cutscenes.length,
                  itemBuilder: (context, index) {
                    final cutscene = cutscenes[index];
                    return ListTile(
                      leading: cutscene.images.isNotEmpty
                          ? Image.memory(
                              cutscene.images.first,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.movie),
                      title: Text(cutscene.title),
                      subtitle: cutscene.description.isNotEmpty
                          ? Text(
                              cutscene.description,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, size: 20),
                        onPressed: () {
                          provider.deleteCutscene(cutscene.id);
                          Navigator.pop(context);
                          _showAllCutscenesDialog(context);
                        },
                      ),
                      onTap: () => _viewCutsceneDetails(context, cutscene),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewCutsceneDetails(BuildContext context, Cutscene cutscene) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cutscene.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cutscene.images.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    itemCount: cutscene.images.length,
                    itemBuilder: (context, index) {
                      return Image.memory(cutscene.images[index]);
                    },
                  ),
                ),
              const SizedBox(height: 16),
              if (cutscene.description.isNotEmpty) ...[
                Text(cutscene.description),
                const SizedBox(height: 16),
              ],
              if (cutscene.dialogue.isNotEmpty) ...[
                const Text(
                  'Dialogue:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(cutscene.dialogue),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _setMainMapImage(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      final bytes = await image.readAsBytes();
      final provider = Provider.of<AdventureProvider>(context, listen: false);
      provider.setMainMapImage(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Main map image set successfully')),
      );
    }
  }

  void _viewMainMapImage(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    final mainMapImage = provider.mainMapImage;

    if (mainMapImage != null) {
      showDialog(
        context: context,
        builder: (context) => Dialog(child: Image.memory(mainMapImage)),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No main map image set')));
    }
  }

// Добавим метод экспорта
// screens/adventure_graph_screen.dart
void _exportToPDF(BuildContext context) async {
  final provider = Provider.of<AdventureProvider>(context, listen: false);
  
  try {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      const SnackBar(content: Text('Generating PDF...')),
    );

    // Даем время для показа snackbar
    await Future.delayed(const Duration(milliseconds: 100));

    final pdf = await PDFExportService.generateAdventurePDF(provider);
    
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );

    scaffoldMessenger.showSnackBar(
      const SnackBar(content: Text('PDF exported successfully!')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error exporting PDF: $e')),
    );
  }
}
// Обновим вызов QuickActionsMenu
void _showQuickActions(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (context) => QuickActionsMenu(
      onAddEvent: () => _showAddEventDialog(context),
      onAddNPC: () => _showAddNPCDialog(context),
      onAddCutscene: () => _showAddCutsceneDialog(context),
      onSetStart: () => _showSetStartEventDialog(context),
      onViewNPCs: () => _showAllNPCsDialog(context),
      onViewCutscenes: () => _showAllCutscenesDialog(context),
      onSetMainMap: () => _setMainMapImage(context),
      onViewMainMap: () => _viewMainMapImage(context),
      onArrange: () => _arrangeNodes(Provider.of<AdventureProvider>(context, listen: false)),
      onExportPDF: () => _exportToPDF(context),
    ),
  );
}

  void _showSetStartEventDialog(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    final events = provider.events.values.toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Start Event'),
        content: SizedBox(
          width: 300,
          child: events.isEmpty
              ? const Text('No events available')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return ListTile(
                      title: Text(event.title),
                      onTap: () {
                        provider.setStartEvent(event.id);
                        setState(() {
                          _buildGraph(provider, centerOnStart: true);
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = Provider.of<AdventureProvider>(context);

    // Перестраиваем граф при изменении данных (например, после загрузки)
    if (_isGraphBuilt && graph.nodes.length != provider.events.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _buildGraph(provider, centerOnStart: true);
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Consumer<AdventureProvider>(
          builder: (context, provider, child) => Text(
            provider.currentSaveName,
            style: const TextStyle(fontSize: 18),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () => _saveGame(context),
            tooltip: 'Save Game',
          ),
          IconButton(
            icon: const Icon(Icons.folder_open),
            onPressed: () => _loadGame(context),
            tooltip: 'Load Game',
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEventDialog(context),
            tooltip: 'Add Event',
          ),
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () => _showAddNPCDialog(context),
            tooltip: 'Add NPC',
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome_mosaic),
            onPressed: () {
              setState(() {
                _buildGraph(provider, centerOnStart: true);
              });
            },
            tooltip: 'Refresh Graph',
          ),
          IconButton(
            icon: const Icon(Icons.center_focus_strong),
            onPressed: () => _centerOnStartEvent(provider),
            tooltip: 'Center on Start',
          ),
        ],
      ),
      body: InteractiveViewer(
        transformationController: _transformationController,
        constrained: false,
        boundaryMargin: const EdgeInsets.all(500),
        minScale: 0.1,
        maxScale: 5.0,
        child: SizedBox(
          width: _graphSize.width,
          height: _graphSize.height,
          child: Stack(
            children: [
              // Рисуем связи между событиями
              CustomPaint(
                painter: _GraphConnectionsPainter(
                  graph: graph,
                  nodePositions: nodePositions,
                  provider: provider,
                ),
                size: _graphSize,
              ),
              // Рисуем узлы-события
              ...graph.nodes.map((node) {
                final eventId = node.key?.value;
                final event = eventId != null ? provider.events[eventId] : null;
                final position = _getNodePosition(node);

                return Positioned(
                  left:
                      position.dx -
                      80, // Увеличиваем отступ для большего размера
                  top: position.dy - 40,
                  child: Draggable(
                    feedback: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(12),
                      child: GestureDetector(
                        onTap: () => _showEventDetails(context, event),
                        child: EventNode(
                          event: event,
                          onTap: () => _showEventDetails(context, event),
                          isStart: eventId == provider.startEventId,
                          provider: provider, // Передаем провайдер
                        ),
                      ),
                    ),
                    childWhenDragging: EventNode(
                      event: event,
                      onTap: () {},
                      isStart: eventId == provider.startEventId,
                    ),
                    onDragStarted: () =>
                        _handleNodeDragStart(eventId!, position),
                    onDragUpdate: (details) =>
                        _handleNodeDragUpdate(eventId!, details.delta),
                    onDragEnd: (_) => _handleNodeDragEnd(),
                    child: GestureDetector(
                      onTap: () => _showEventDetails(context, event),
                      child: EventNode(
                        event: event,
                        onTap: () => _showEventDetails(context, event),
                        isStart: eventId == provider.startEventId,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "Arrange Nodes",
            onPressed: () => _arrangeNodes(provider),
            child: const Icon(Icons.auto_awesome),
            mini: true,
            tooltip: 'Arrange Nodes',
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: "Quick Actions",
            onPressed: () => _showQuickActions(context),
            child: const Icon(Icons.menu),
            tooltip: 'Quick Actions',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _saveNameController.dispose();
    _transformationController.dispose();
    super.dispose();
  }
}

// screens/adventure_graph_screen.dart
class _GraphConnectionsPainter extends CustomPainter {
  final Graph graph;
  final Map<String, Offset> nodePositions;
  final AdventureProvider provider;

  _GraphConnectionsPainter({
    required this.graph,
    required this.nodePositions,
    required this.provider,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final connectionPaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final arrowPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;

    final textBackgroundPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final textBorderPaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final edge in graph.edges) {
      final sourceId = edge.source.key?.value;
      final destinationId = edge.destination.key?.value;

      if (sourceId != null && destinationId != null) {
        final sourcePos = nodePositions[sourceId];
        final destinationPos = nodePositions[destinationId];

        if (sourcePos != null && destinationPos != null) {
          // Рисуем линию связи
          canvas.drawLine(sourcePos, destinationPos, connectionPaint);

          // Рисуем стрелочку
          _drawArrow(canvas, sourcePos, destinationPos, arrowPaint);

          // Рисуем текст связи
          final sourceEvent = provider.events[sourceId];
          if (sourceEvent != null) {
            final connectionText = sourceEvent.getConnectionText(destinationId);
            if (connectionText.isNotEmpty) {
              _drawConnectionText(
                canvas,
                sourcePos,
                destinationPos,
                connectionText,
                textBackgroundPaint,
                textBorderPaint,
              );
            }
          }
        }
      }
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    final direction = (end - start).normalized;
    const arrowSize = 10.0;
    const arrowAngle = 0.5; // Угол стрелки в радианах

    final arrowEnd1 = end - direction.rotated(arrowAngle) * arrowSize;
    final arrowEnd2 = end - direction.rotated(-arrowAngle) * arrowSize;

    // Рисуем треугольник стрелки
    final path = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(arrowEnd1.dx, arrowEnd1.dy)
      ..lineTo(arrowEnd2.dx, arrowEnd2.dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  void _drawConnectionText(
    Canvas canvas,
    Offset start,
    Offset end,
    String text,
    Paint backgroundPaint,
    Paint borderPaint,
  ) {
    // Позиция текста - 1/3 от начала линии (ближе к исходному событию)
    final t = 0.3;
    final textPosition = Offset(
      start.dx + (end.dx - start.dx) * t,
      start.dy + (end.dy - start.dy) * t,
    );

    // Создаем текстовый элемент
    final textStyle = const TextStyle(
      color: Colors.black,
      fontSize: 11,
      fontWeight: FontWeight.normal,
    );

    final textSpan = TextSpan(text: text, style: textStyle);
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Прямоугольник фона
    const padding = 4.0;
    final textWidth = textPainter.width + padding * 2;
    final textHeight = textPainter.height + padding * 2;

    final backgroundRect = Rect.fromCenter(
      center: textPosition,
      width: textWidth,
      height: textHeight,
    );

    // Рисуем фон и рамку
    canvas.drawRect(backgroundRect, backgroundPaint);
    canvas.drawRect(backgroundRect, borderPaint);

    // Рисуем текст
    textPainter.paint(
      canvas,
      textPosition - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

extension on Offset {
  Offset get normalized => distance > 0 ? this / distance : this;
  double get distance => sqrt(dx * dx + dy * dy);
  Offset rotated(double angle) => Offset(
    dx * cos(angle) - dy * sin(angle),
    dx * sin(angle) + dy * cos(angle),
  );
}
