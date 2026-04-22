import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/photo_entry.dart';
import '../data/symptom_entry.dart';
import '../data/symptom_repository.dart';

class ReportService {
  final SymptomRepository _symptomRepository;

  ReportService({SymptomRepository? symptomRepository})
      : _symptomRepository = symptomRepository ?? SymptomRepository();

  Future<Uint8List> buildPdf({
    required List<PhotoEntry> photosChronological,
    String title = 'WoundChecker report',
    String? patientName,
    String? patientId,
    String? coverNotes,
  }) async {
    final doc = pw.Document();

    final symptomsByDate = <String, SymptomEntry?>{};
    for (final p in photosChronological) {
      symptomsByDate[p.date] =
          await _symptomRepository.getByDate(p.date, woundId: p.woundId);
    }

    final from = photosChronological.isEmpty ? null : photosChronological.first;
    final to = photosChronological.isEmpty ? null : photosChronological.last;
    final rangeText = (from == null || to == null)
        ? 'No photos'
        : '${from.date} to ${to.date}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(title, style: pw.TextStyle(fontSize: 26)),
              pw.SizedBox(height: 8),
              pw.Text('Timeline: $rangeText'),
              pw.Text('Generated: ${DateTime.now().toIso8601String()}'),
              pw.SizedBox(height: 16),
              if ((patientName ?? '').trim().isNotEmpty)
                pw.Text('Patient: ${patientName!.trim()}'),
              if ((patientId ?? '').trim().isNotEmpty)
                pw.Text('Patient ID: ${patientId!.trim()}'),
              if ((patientName ?? '').trim().isNotEmpty ||
                  (patientId ?? '').trim().isNotEmpty)
                pw.SizedBox(height: 12),
              if ((coverNotes ?? '').trim().isNotEmpty) ...[
                pw.Text('Notes', style: pw.TextStyle(fontSize: 14)),
                pw.SizedBox(height: 6),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                  ),
                  child: pw.Text(coverNotes!.trim()),
                ),
              ],
              pw.Spacer(),
              pw.Text(
                'This report is generated from locally stored photos and symptom logs.',
                style: pw.TextStyle(color: PdfColors.grey700),
              ),
            ],
          );
        },
      ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return [
            for (final photo in photosChronological) ...[
              pw.Text(photo.date, style: pw.TextStyle(fontSize: 16)),
              pw.SizedBox(height: 8),
              _photoBlock(photo.imagePath),
              pw.SizedBox(height: 8),
              _symptomBlock(symptomsByDate[photo.date]),
              pw.Divider(),
            ],
          ];
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _symptomBlock(SymptomEntry? s) {
    if (s == null) {
      return pw.Text('Symptoms: not logged');
    }

    final tempText =
        s.temperatureC == null ? '-' : '${s.temperatureC!.toStringAsFixed(1)} C';

    final rows = <List<String>>[
      ['Pain', '${s.pain.toStringAsFixed(0)}/10'],
      ['Redness', s.redness ? 'Yes' : 'No'],
      ['Heat', s.heat ? 'Yes' : 'No'],
      ['Discharge', s.discharge ? 'Yes' : 'No'],
      ['Temperature', tempText],
    ];

    if ((s.notes ?? '').trim().isNotEmpty) {
      rows.add(['Notes', s.notes!.trim()]);
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: const {
        0: pw.FlexColumnWidth(1),
        1: pw.FlexColumnWidth(2),
      },
      children: [
        for (final r in rows)
          pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(r[0]),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(r[1]),
              ),
            ],
          ),
      ],
    );
  }

  pw.Widget _photoBlock(String imagePath) {
    final bytes = _readImageBytes(imagePath);
    // Constrain image height so each day section reliably fits a page.
    // This avoids "Widget won't fit into the page" exceptions.
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
      ),
      padding: const pw.EdgeInsets.all(6),
      child: pw.SizedBox(
        height: 240,
        child: pw.Center(
          child: bytes.isEmpty
              ? pw.Text('Image missing: $imagePath')
              : pw.Image(
                  pw.MemoryImage(bytes),
                  fit: pw.BoxFit.contain,
                ),
        ),
      ),
    );
  }

  Uint8List _readImageBytes(String path) {
    final file = File(path);
    if (!file.existsSync()) return Uint8List(0);
    return file.readAsBytesSync();
  }
}

