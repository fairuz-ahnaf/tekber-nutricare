import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/expert_models.dart';

Future<Uint8List> buildResumePdf(
  ExpertPatient patient,
  ExpertRow session,
  ExpertRow expert,
  ResumeInput input,
) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Manrope-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Manrope-Bold.ttf'),
  );
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      header: (_) => pw.Text(
        'NUTRICARE • Resume Diet Pasien',
        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
      ),
      footer: (c) => pw.Text(
        'Halaman ${c.pageNumber} dari ${c.pagesCount}',
        style: const pw.TextStyle(fontSize: 9),
      ),
      build: (_) => [
        pw.SizedBox(height: 24),
        pw.Text(
          patient.name,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text('NRP ${patient.nrp} • ${patient.student['prodi'] ?? '-'}'),
        pw.Text(
          'Tanggal sesi: ${(session['schedule'] as ExpertRow)['tanggal']}',
        ),
        pw.Text(
          'Ahli gizi: ${expert['nama_lengkap']} ${expert['gelar'] ?? ''}',
        ),
        pw.SizedBox(height: 24),
        for (final section in [
          ('1. Evaluasi Food Diary', input.evaluation),
          ('2. Rencana diet', input.diet),
          ('3. Evaluasi lanjutan', 'Evaluasi ulang dalam ${input.days} hari.'),
        ]) ...[
          pw.Text(
            section.$1,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          // Separate blocks let MultiPage paginate even long unbroken notes.
          for (final block in _textBlocks(section.$2)) pw.Text(block),
          pw.SizedBox(height: 24),
        ],
      ],
    ),
  );
  return doc.save();
}

Iterable<String> _textBlocks(String text) sync* {
  for (final paragraph in text.split('\n')) {
    var remaining = paragraph;
    while (remaining.length > 500) {
      final space = remaining.lastIndexOf(' ', 500);
      final cut = space > 0 ? space : 500;
      yield remaining.substring(0, cut);
      remaining = remaining.substring(cut).trimLeft();
    }
    yield remaining;
  }
}
