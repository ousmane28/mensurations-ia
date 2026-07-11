import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/measurement.dart';

/// Génération et partage du PDF des mensurations.
class PdfService {
  static Future<Uint8List> buildPdf(Measurement m) async {
    final doc = pw.Document();
    final accent = PdfColor.fromHex('#4F46E5');

    doc.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // En-tête
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: accent,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Marem',
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold)),
                  pw.Text('Fiche de mesures',
                      style: const pw.TextStyle(
                          color: PdfColors.white, fontSize: 12)),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Infos client
            pw.Text('Client : ${m.clientName}',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            if (m.clientPhone.isNotEmpty)
              pw.Text('Téléphone : ${m.clientPhone}'),
            pw.Text('Taille : ${m.heightCm.toStringAsFixed(0)} cm'),
            pw.Text(
                'Date : ${m.createdAt.day}/${m.createdAt.month}/${m.createdAt.year}'),
            pw.SizedBox(height: 24),

            // Tableau des mesures
            pw.TableHelper.fromTextArray(
              headers: ['Mesure', 'Valeur (cm)'],
              data: m.values.entries
                  .map((e) => [e.key, e.value.toStringAsFixed(1)])
                  .toList(),
              headerDecoration: pw.BoxDecoration(color: accent),
              headerStyle: pw.TextStyle(
                  color: PdfColors.white, fontWeight: pw.FontWeight.bold),
              cellAlignments: {1: pw.Alignment.centerRight},
              cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
            ),

            pw.Spacer(),
            pw.Divider(),
            pw.Text('Document généré automatiquement par Marem',
                style: const pw.TextStyle(
                    fontSize: 9, color: PdfColors.grey600)),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// Ouvre la feuille de partage native avec le PDF.
  static Future<void> sharePdf(Measurement m) async {
    final bytes = await buildPdf(m);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'mensurations_${m.clientName.replaceAll(' ', '_')}.pdf',
    );
  }
}
