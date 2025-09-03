// services/pdf_export_service.dart
import 'dart:typed_data';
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
    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                'NPC Directory',
                style: pw.TextStyle(font: fontBold, fontSize: 20),
              ),
            ),
            pw.SizedBox(height: 20),

            for (var npc in npcs)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 25),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      npc.name,
                      style: pw.TextStyle(font: fontBold, fontSize: 16),
                    ),
                    pw.Text(
                      npc.role,
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 12,
                        color: PdfColors.grey,
                      ),
                    ),
                    pw.SizedBox(height: 10),

                    if (npc.description.isNotEmpty)
                      pw.Paragraph(
                        text: npc.description,
                        style: pw.TextStyle(font: font, fontSize: 12),
                      ),

                    if (npc.images.isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'Images:',
                        style: pw.TextStyle(font: fontBold, fontSize: 12),
                      ),
                      pw.SizedBox(height: 5),
                      for (var imageData in npc.images.take(3))
                        pw.Container(
                          width: double.infinity,
                          margin: const pw.EdgeInsets.only(bottom: 10),
                          child: pw.Center(
                            child: pw.Container(
                              constraints: const pw.BoxConstraints(
                                maxWidth: 100,
                                maxHeight: 200,
                              ),
                              child: pw.Image(
                                pw.MemoryImage(imageData),
                                fit: pw.BoxFit.contain,
                              ),
                            ),
                          ),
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
