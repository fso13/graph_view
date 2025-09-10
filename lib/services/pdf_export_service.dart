// services/pdf_export_service.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart';
import '../models/event.dart';
import '../models/npc.dart';
import '../models/cutscene.dart';
import '../providers/adventure_provider.dart';

class PDFExportService {
  static Future<pw.Document> generateAdventurePDF(
    AdventureProvider provider,
  ) async {
    final pdf = pw.Document();
    final events = provider.events.values.toList();
    final npcs = provider.npcs.values.toList();

    // // Используем стандартные шрифты
    // final font = pw.Font.courier();
    // final fontBold = pw.Font.courierBold();

    // Загружаем шрифты
    final fontData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    final font = pw.Font.ttf(fontData);
    final fontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );

    // Титульная страница
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  provider.currentSaveName,
                  style: pw.TextStyle(font: fontBold, fontSize: 24),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Adventure Documentation',
                  style: pw.TextStyle(font: font, fontSize: 16),
                ),
                pw.SizedBox(height: 40),
                pw.Text(
                  'Generated on: ${DateTime.now().toString()}',
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Содержание
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Table of Contents',
                style: pw.TextStyle(font: fontBold, fontSize: 18),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                '1. Events Timeline',
                style: pw.TextStyle(font: font, fontSize: 14),
              ),
              for (var i = 0; i < events.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 20),
                  child: pw.Text(
                    '${i + 2}. ${events[i].title}',
                    style: pw.TextStyle(font: font, fontSize: 12),
                  ),
                ),
              pw.SizedBox(height: 10),
              pw.Text(
                '${events.length + 2}. NPCs Directory',
                style: pw.TextStyle(font: font, fontSize: 14),
              ),
            ],
          );
        },
      ),
    );

    // Страницы событий в порядке их связей
    final List<Event> orderedEvents = _getOrderedEvents(events, provider);

    for (var event in orderedEvents) {
      pdf.addPage(
        pw.MultiPage(
          build: (pw.Context context) {
            // Получаем NPC для события
            final eventNpcs = <NPC>[];
            for (var npcId in event.npcIds) {
              final npc = provider.npcs[npcId];
              if (npc != null) {
                eventNpcs.add(npc);
              }
            }

            // Получаем катсцены для события
            final eventCutscenes = <Cutscene>[];
            for (var cutsceneId in event.cutsceneIds) {
              final cutscene = provider.cutscenes[cutsceneId];
              if (cutscene != null) {
                eventCutscenes.add(cutscene);
              }
            }

            // Получаем следующие события
            final nextEvents = <Event>[];
            for (var nextEventId in event.nextEventIds) {
              final nextEvent = provider.events[nextEventId];
              if (nextEvent != null) {
                nextEvents.add(nextEvent);
              }
            }

            return [
              // Заголовок события
              pw.Header(
                level: 0,
                child: pw.Text(
                  event.title,
                  style: pw.TextStyle(font: fontBold, fontSize: 20),
                ),
              ),
              pw.SizedBox(height: 10),

              // Описание
              if (event.description.isNotEmpty)
                pw.Paragraph(
                  text: event.description,
                  style: pw.TextStyle(font: font, fontSize: 12),
                ),

              // Изображения события
              if (event.images.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text(
                  'Event Images:',
                  style: pw.TextStyle(font: fontBold, fontSize: 14),
                ),
                pw.SizedBox(height: 10),
                for (var imageData in event.images)
                  pw.Container(
                    width: double.infinity,
                    child: pw.Center(
                      child: pw.Container(
                        constraints: const pw.BoxConstraints(
                          maxWidth: 600, // Максимальная ширина изображения
                          maxHeight: 800, // Максимальная высота изображения
                        ),
                        child: pw.Image(
                          pw.MemoryImage(imageData),
                          fit: pw.BoxFit.contain, // Сохраняем пропорции
                        ),
                      ),
                    ),
                  ),
              ],

              // Привязанные NPC
              if (eventNpcs.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text(
                  'Involved NPCs:',
                  style: pw.TextStyle(font: fontBold, fontSize: 14),
                ),
                pw.SizedBox(height: 10),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    for (var npc in eventNpcs)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 5),
                        child: pw.Text(
                          '• ${npc.name} (${npc.role})',
                          style: pw.TextStyle(font: font, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ],

              // Привязанные катсцены
              if (eventCutscenes.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text(
                  'Cutscenes:',
                  style: pw.TextStyle(font: fontBold, fontSize: 14),
                ),
                pw.SizedBox(height: 10),
                for (var cutscene in eventCutscenes)
                  pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 15),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          cutscene.title,
                          style: pw.TextStyle(font: fontBold, fontSize: 13),
                        ),
                        if (cutscene.description.isNotEmpty)
                          pw.Paragraph(
                            text: cutscene.description,
                            style: pw.TextStyle(font: font, fontSize: 11),
                          ),
                        if (cutscene.dialogue.isNotEmpty) ...[
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'Dialogue:',
                            style: pw.TextStyle(font: fontBold, fontSize: 11),
                          ),
                          pw.Paragraph(
                            text: cutscene.dialogue,
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 11,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],

              // Следующие события
              if (nextEvents.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text(
                  'Next Events:',
                  style: pw.TextStyle(font: fontBold, fontSize: 14),
                ),
                pw.SizedBox(height: 10),
                for (var nextEvent in nextEvents)
                  pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '>> ${nextEvent.title}',
                          style: pw.TextStyle(font: fontBold, fontSize: 12),
                        ),
                        if (event.getConnectionText(nextEvent.id).isNotEmpty)
                          pw.Text(
                            'Condition: ${event.getConnectionText(nextEvent.id)}',
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 11,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ];
          },
        ),
      );
    }

    // Страница со всеми NPC
// Страница со всеми NPC с D&D характеристиками
pdf.addPage(
  pw.MultiPage(
    build: (pw.Context context) {
      return [
        pw.Header(
          level: 0,
          child: pw.Text(
            'NPC Directory - D&D Statistics',
            style: pw.TextStyle(
              font: fontBold,
              fontSize: 20,
            ),
          ),
        ),
        pw.SizedBox(height: 20),

        for (var npc in npcs)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 30),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Basic Info
                pw.Text(
                  npc.name,
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 18,
                  ),
                ),
                pw.Text(
                  npc.role,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 14,
                    color: PdfColors.grey,
                  ),
                ),
                pw.SizedBox(height: 10),

                if (npc.description.isNotEmpty)
                  pw.Paragraph(
                    text: npc.description,
                    style: pw.TextStyle(font: font, fontSize: 12),
                  ),

                // D&D Statistics
                pw.SizedBox(height: 15),
                pw.Text(
                  'D&D Statistics:',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 14,
                  ),
                ),
                pw.SizedBox(height: 10),

                // Ability Scores Table
                pw.Table(
                  border: pw.TableBorder.all(),
                  children: [
                    pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('AC', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('HP', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('Speed', style: pw.TextStyle(font: fontBold))),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(npc.armorClass)),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(npc.hitPoints)),
                        pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(npc.speed)),
                      ],
                    ),
                  ],
                ),

                pw.SizedBox(height: 10),
                pw.Text('Ability Scores:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                pw.Table(
                  border: pw.TableBorder.all(),
                  children: [
                    pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('STR', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('DEX', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('CON', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('INT', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('WIS', style: pw.TextStyle(font: fontBold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text('CHA', style: pw.TextStyle(font: fontBold))),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.strength)),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.dexterity)),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.constitution)),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.intelligence)),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.wisdom)),
                        pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text(npc.charisma)),
                      ],
                    ),
                  ],
                ),

                // Other D&D fields
                if (npc.savingThrows.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Text('Saving Throws:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  pw.Paragraph(text: npc.savingThrows, style: pw.TextStyle(font: font, fontSize: 11)),
                ],

                if (npc.skills.isNotEmpty) ...[
                  pw.SizedBox(height: 5),
                  pw.Text('Skills:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  pw.Paragraph(text: npc.skills, style: pw.TextStyle(font: font, fontSize: 11)),
                ],

                if (npc.abilities.isNotEmpty) ...[
                  pw.SizedBox(height: 5),
                  pw.Text('Abilities:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  pw.Paragraph(text: npc.abilities, style: pw.TextStyle(font: font, fontSize: 11)),
                ],

                if (npc.attacks.isNotEmpty) ...[
                  pw.SizedBox(height: 5),
                  pw.Text('Attacks:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  pw.Paragraph(text: npc.attacks, style: pw.TextStyle(font: font, fontSize: 11)),
                ],

                if (npc.spells.isNotEmpty) ...[
                  pw.SizedBox(height: 5),
                  pw.Text('Spells:', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                  pw.Paragraph(text: npc.spells, style: pw.TextStyle(font: font, fontSize: 11)),
                ],

                // Images
                if (npc.images.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Images:',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 12,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (var imageData in npc.images.take(2))
                        pw.Container(
                          width: 100,
                          height: 100,
                          child: pw.Image(
                            pw.MemoryImage(imageData),
                            fit: pw.BoxFit.cover,
                          ),
                        ),
                    ],
                  ),
                ],

                pw.Divider(),
              ],
            ),
          ),
      ];
    },
  ),
);

    return pdf;
  }

  static List<Event> _getOrderedEvents(
    List<Event> events,
    AdventureProvider provider,
  ) {
    final orderedEvents = <Event>[];
    final visited = <String>{};

    void traverseEvents(String? eventId) {
      if (eventId == null || visited.contains(eventId)) return;

      final event = provider.events[eventId];
      if (event != null) {
        orderedEvents.add(event);
        visited.add(eventId);

        for (var nextEventId in event.nextEventIds) {
          traverseEvents(nextEventId);
        }
      }
    }

    // Начинаем со стартового события
    traverseEvents(provider.startEventId);

    // Добавляем оставшиеся события (если есть несвязанные)
    for (var event in events) {
      if (!visited.contains(event.id)) {
        orderedEvents.add(event);
        visited.add(event.id);
      }
    }

    return orderedEvents;
  }
}
