// screens/adventure_graph_screen.dart
import 'dart:math';
import 'dart:math' as math;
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

    // Строим граф с учетом иерархии
    _buildGraphHierarchy(provider);

    _initializeNodePositions(provider, oldPositions, centerOnStart);
  }

  // screens/adventure_graph_screen.dart
  void _buildGraphHierarchy(AdventureProvider provider) {
    final visited = <String>{};
    final levels = <int, List<String>>{};

    // Определяем уровни иерархии (теперь это колонки)
    void assignLevels(String eventId, int level) {
      if (visited.contains(eventId)) return;
      visited.add(eventId);

      if (!levels.containsKey(level)) {
        levels[level] = [];
      }
      levels[level]!.add(eventId);

      final event = provider.events[eventId];
      if (event != null) {
        for (var nextEventId in event.nextEventIds) {
          assignLevels(
            nextEventId,
            level + 1,
          ); // Следующий уровень - следующая колонка
        }
      }
    }

    // Начинаем со стартового события или первого доступного
    if (provider.startEventId != null &&
        provider.events.containsKey(provider.startEventId)) {
      assignLevels(provider.startEventId!, 0);
    } else if (provider.events.isNotEmpty) {
      assignLevels(provider.events.keys.first, 0);
    }

    // Добавляем узлы в граф
    for (var levelEvents in levels.values) {
      for (var eventId in levelEvents) {
        graph.addNode(Node.Id(eventId));
      }
    }

    // Добавляем связи
    for (var event in provider.events.values) {
      final sourceNode = Node.Id(event.id);
      for (var nextEventId in event.nextEventIds) {
        if (provider.events.containsKey(nextEventId)) {
          final targetNode = Node.Id(nextEventId);
          graph.addEdge(sourceNode, targetNode);
        }
      }
    }
  }

  void _initializeNodePositions(
    AdventureProvider provider,
    Map<String, Offset> oldPositions,
    bool centerOnStart,
  ) {
    final nodes = graph.nodes.toList();

    // Определяем уровни (колонки)
    final levels = _calculateLevels(provider);
    final levelWidths = _calculateLevelWidths(levels, provider);

    double currentX = 100; // Начальная позиция X

    for (var levelEntry in levels.entries) {
      final level = levelEntry.key;
      final eventIds = levelEntry.value;

      final levelHeight = _graphSize.height - 2400; // Высота с отступами
      final nodeHeight = 60; // Высота узла
      final spacing =
          (levelHeight - (eventIds.length * nodeHeight)) /
          (eventIds.length + 1);

      double currentY = spacing + 100; // Начальная позиция Y с отступом

      for (var eventId in eventIds) {
        if (oldPositions.containsKey(eventId)) {
          // Сохраняем старую позицию
          nodePositions[eventId] = oldPositions[eventId]!;
        } else {
          // Располагаем узлы по колонкам слева направо
          final position = Offset(currentX, currentY);
          nodePositions[eventId] = position;
          currentY += nodeHeight + spacing;
        }
      }

      currentX += levelWidths[level]!; // Отступ между колонками
    }

    // Центрируем по вертикали
    _centerVertically(provider);
  }

  Map<int, double> _calculateLevelWidths(
    Map<int, List<String>> levels,
    AdventureProvider provider,
  ) {
    final levelWidths = <int, double>{};
    const baseWidth = 100.0; // Базовая ширина узла
    const horizontalSpacing = 40.0; // Пространство для текста

    for (var entry in levels.entries) {
      final level = entry.key;
      final events = entry.value;

      // Ширина уровня зависит от самого широкого узла
      double maxWidth = baseWidth;
      for (var eventId in events) {
        final event = provider.events[eventId];
        if (event != null) {
          // Учитываем длину названия и количество контента
          final titleLength = event.title.length * 6; // Примерная ширина текста
          final contentComplexity =
              (event.npcIds.length + event.cutsceneIds.length) * 6;
          maxWidth = math.max(
            maxWidth,
            baseWidth + titleLength + contentComplexity,
          );
        }
      }

      levelWidths[level] = maxWidth + horizontalSpacing;
    }

    return levelWidths;
  }

  void _centerVertically(AdventureProvider provider) {
    // Находим общие границы всех узлов
    double minY = double.infinity;
    double maxY = 0;

    for (var position in nodePositions.values) {
      minY = math.min(minY, position.dy);
      maxY = math.max(maxY, position.dy);
    }

    final totalHeight = maxY - minY;
    final centerY = _graphSize.height / 2;
    final offsetY = centerY - (minY + totalHeight / 2);

    // Центрируем все узлы по вертикали
    for (var entry in nodePositions.entries) {
      final newY = nodePositions[entry.key]!.dy + offsetY;
      nodePositions[entry.key] = Offset(nodePositions[entry.key]!.dx, newY);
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

  Map<int, List<String>> _calculateLevels(AdventureProvider provider) {
    final levels = <int, List<String>>{};
    final visited = <String>{};

    void traverse(String eventId, int level) {
      if (visited.contains(eventId)) return;
      visited.add(eventId);

      if (!levels.containsKey(level)) {
        levels[level] = [];
      }
      levels[level]!.add(eventId);

      final event = provider.events[eventId];
      if (event != null) {
        for (var nextEventId in event.nextEventIds) {
          traverse(nextEventId, level + 1);
        }
      }
    }

    // Начинаем обход
    if (provider.startEventId != null) {
      traverse(provider.startEventId!, 0);
    }

    // Добавляем несвязанные события
    for (var event in provider.events.values) {
      if (!visited.contains(event.id)) {
        if (!levels.containsKey(0)) {
          levels[0] = [];
        }
        levels[0]!.add(event.id);
      }
    }

    return levels;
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
        onSave: (npc) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          provider.addNPC(npc);
        },
      ),
    );
  }

  void _showEditNPCDialog(BuildContext context, NPC npc) {
    showDialog(
      context: context,
      builder: (context) => NPCDialog(
        initialNPC: npc,
        onSave: (updatedNPC) {
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          provider.updateNPC(npc.id, updatedNPC);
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
        width: 400,
        child: npcs.isEmpty
            ? const Text('No NPCs available')
            : ConstrainedBox( // Ограничиваем высоту
                constraints: const BoxConstraints(maxHeight: 400),
                child: ListView.builder(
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
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () {
                              Navigator.pop(context);
                              _showEditNPCDialog(context, npc);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20),
                            onPressed: () {
                              provider.deleteNPC(npc.id);
                              Navigator.pop(context);
                              _showAllNPCsDialog(context);
                            },
                          ),
                        ],
                      ),
                      onTap: () => _viewNPCDetails(context, npc),
                    );
                  },
                ),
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
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        child: SingleChildScrollView( // Добавляем прокрутку
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  npc.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Role: ${npc.role}'),

                if (npc.images.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      itemCount: npc.images.length,
                      itemBuilder: (context, index) {
                        return Image.memory(npc.images[index]);
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // D&D характеристики
                if (npc.armorClass.isNotEmpty ||
                    npc.hitPoints.isNotEmpty ||
                    npc.speed.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'D&D Stats:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (npc.armorClass.isNotEmpty)
                        Text('AC: ${npc.armorClass}'),
                      if (npc.hitPoints.isNotEmpty)
                        Text('HP: ${npc.hitPoints}'),
                      if (npc.speed.isNotEmpty) Text('Speed: ${npc.speed}'),
                      const SizedBox(height: 8),
                    ],
                  ),

                // Ability scores
                if (npc.strength.isNotEmpty ||
                    npc.dexterity.isNotEmpty ||
                    npc.constitution.isNotEmpty ||
                    npc.intelligence.isNotEmpty ||
                    npc.wisdom.isNotEmpty ||
                    npc.charisma.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ability Scores:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Wrap(
                        spacing: 16,
                        children: [
                          if (npc.strength.isNotEmpty)
                            Text('STR: ${npc.strength}'),
                          if (npc.dexterity.isNotEmpty)
                            Text('DEX: ${npc.dexterity}'),
                          if (npc.constitution.isNotEmpty)
                            Text('CON: ${npc.constitution}'),
                          if (npc.intelligence.isNotEmpty)
                            Text('INT: ${npc.intelligence}'),
                          if (npc.wisdom.isNotEmpty) Text('WIS: ${npc.wisdom}'),
                          if (npc.charisma.isNotEmpty)
                            Text('CHA: ${npc.charisma}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),

                // Other D&D fields
                if (npc.savingThrows.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Saving Throws:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(npc.savingThrows),
                      const SizedBox(height: 8),
                    ],
                  ),

                if (npc.skills.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Skills:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(npc.skills),
                      const SizedBox(height: 8),
                    ],
                  ),

                if (npc.abilities.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Abilities:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(npc.abilities),
                      const SizedBox(height: 8),
                    ],
                  ),

                if (npc.attacks.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Attacks:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(npc.attacks),
                      const SizedBox(height: 8),
                    ],
                  ),

                if (npc.spells.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Spells:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(npc.spells),
                      const SizedBox(height: 8),
                    ],
                  ),

                if (npc.description.isNotEmpty) ...[
                  const Text(
                    'Description:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(npc.description),
                ],

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _showEditNPCDialog(context, npc);
                      },
                      child: const Text('Edit'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
            : ConstrainedBox( // Ограничиваем высоту
                constraints: const BoxConstraints(maxHeight: 400),
                child: ListView.builder(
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
  // Замените _viewCutsceneDetails на эту версию:
void _viewCutsceneDetails(BuildContext context, Cutscene cutscene) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 700),
        child: SingleChildScrollView( // Добавляем прокрутку
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cutscene.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (cutscene.images.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      itemCount: cutscene.images.length,
                      itemBuilder: (context, index) {
                        return Image.memory(cutscene.images[index]);
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                if (cutscene.description.isNotEmpty) ...[
                  const Text(
                    'Description:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(cutscene.description),
                  const SizedBox(height: 16),
                ],

                if (cutscene.dialogue.isNotEmpty) ...[
                  const Text(
                    'Dialogue:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      cutscene.dialogue,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _editCutscene(cutscene);
                      },
                      child: const Text('Edit'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
  void _editCutscene(Cutscene cutscene) {
    showDialog(
      context: context,
      builder: (context) => CutsceneDialog(
        initialCutscene: cutscene,
        onSave: (title, description, dialogue, images) {
          final updatedCutscene = Cutscene(
            id: cutscene.id,
            title: title,
            description: description,
            dialogue: dialogue,
            images: images,
          );
          final provider = Provider.of<AdventureProvider>(
            context,
            listen: false,
          );
          provider.updateCutscene(cutscene.id, updatedCutscene);
        },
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

  // Замените _viewMainMapImage на эту версию:
  void _viewMainMapImage(BuildContext context) {
    final provider = Provider.of<AdventureProvider>(context, listen: false);
    final mainMapImage = provider.mainMapImage;

    if (mainMapImage != null) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800, maxHeight: 800),
            child: InteractiveViewer(
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.1,
              maxScale: 4.0,
              child: Image.memory(mainMapImage),
            ),
          ),
        ),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error exporting PDF: $e')));
    }
  }

  // Обновим вызов QuickActionsMenu
  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => QuickActionsMenu(
        onAddEvent: () => _showAddEventDialog(context),
        onAddNPC: () => _showAddNPCDialog(context), // Исправленный вызов
        onAddCutscene: () => _showAddCutsceneDialog(context),
        onSetStart: () => _showSetStartEventDialog(context),
        onViewNPCs: () => _showAllNPCsDialog(context),
        onViewCutscenes: () => _showAllCutscenesDialog(context),
        onSetMainMap: () => _setMainMapImage(context),
        onViewMainMap: () => _viewMainMapImage(context),
        onArrange: () => _arrangeNodes(
          Provider.of<AdventureProvider>(context, listen: false),
        ),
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
            : ConstrainedBox( // Ограничиваем высоту
                constraints: const BoxConstraints(maxHeight: 400),
                child: ListView.builder(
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
              }),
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
            mini: true,
            tooltip: 'Arrange Nodes',
            child: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: "Quick Actions",
            onPressed: () => _showQuickActions(context),
            tooltip: 'Quick Actions',
            child: const Icon(Icons.menu),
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
