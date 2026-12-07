/// Certificate of completion as a shareable Arabic PDF (Phase 5).
///
/// Wording mirrors the site's certificate (see QUESTIONS.md Q6): it opens
/// when all AVAILABLE lessons are complete, is issued in a name the student
/// types by hand (no accounts in V1), and is dated with the Hijri issue
/// date — the actual completion day, rather than the site's fixed course-end
/// date (30 Sha'ban 1448), since a student may finish earlier.
library;

import 'dart:typed_data';

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const _fontRegularAsset = 'assets/fonts/NotoNaskhArabic-Regular.ttf';
const _fontBoldAsset = 'assets/fonts/NotoNaskhArabic-Bold.ttf';

/// Latin fallback: Noto Naskh Arabic has no glyphs for `/`, `—`, `–`,
/// `-`, `(`, `)`, `…`, so any of those render from DejaVu Sans instead
/// of tofu boxes.
const _fontLatinFallbackAsset = 'assets/fonts/DejaVuSans.ttf';

/// Loads the bundled fonts. Called once per export.
Future<({ByteData regular, ByteData bold, ByteData latinFallback})>
    loadCertificatePdfFonts() async {
  final regular = await rootBundle.load(_fontRegularAsset);
  final bold = await rootBundle.load(_fontBoldAsset);
  final latinFallback = await rootBundle.load(_fontLatinFallbackAsset);
  return (regular: regular, bold: bold, latinFallback: latinFallback);
}

/// Pure builder: returns the certificate PDF bytes.
///
/// Takes the font bytes as parameters so it can be unit-tested without
/// the asset bundle.
Future<Uint8List> buildCertificatePdf({
  required String courseTitle,
  required String studentName,
  required String issueDateLabel,
  required ByteData regularFont,
  required ByteData boldFont,
  required ByteData latinFallbackFont,
}) async {
  final base = pw.Font.ttf(regularFont);
  final bold = pw.Font.ttf(boldFont);
  final latinFallback = pw.Font.ttf(latinFallbackFont);
  final theme = pw.ThemeData.withFont(
    base: base,
    bold: bold,
    fontFallback: [latinFallback],
  );

  const deepBlue = PdfColor.fromInt(0xFF0D3B66);
  const gold = PdfColor.fromInt(0xFFB8914A);
  const muted = PdfColor.fromInt(0xFF5A6470);

  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      theme: theme,
      build: (context) => pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: gold, width: 3),
        ),
        padding: const pw.EdgeInsets.all(10),
        child: pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: gold, width: 0.75),
          ),
          padding: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 28),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'شهادة إتمام',
                style: pw.TextStyle(
                  fontSize: 40,
                  fontWeight: pw.FontWeight.bold,
                  color: deepBlue,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(width: 120, height: 2, color: gold),
              pw.SizedBox(height: 20),
              pw.Text(
                'تُمنح هذه الشهادة إلى',
                style: const pw.TextStyle(fontSize: 16, color: muted),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                studentName,
                style: pw.TextStyle(
                  fontSize: 32,
                  fontWeight: pw.FontWeight.bold,
                  color: deepBlue,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'لإتمامه دورة',
                style: const pw.TextStyle(fontSize: 16, color: muted),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                courseTitle,
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: deepBlue,
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'نسأل الله أن ينفع بها وأن يبارك في علمه وعمله',
                style: const pw.TextStyle(fontSize: 14, color: muted),
              ),
              pw.SizedBox(height: 28),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'أمجد سمير',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: deepBlue,
                    ),
                  ),
                  pw.Text(
                    'صدرت في $issueDateLabel',
                    style: const pw.TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return doc.save();
}

/// Builds the certificate PDF and opens the platform share sheet so the
/// student can save it (Files / Drive) or send it. Throws on failure;
/// callers show a SnackBar.
Future<void> exportCertificatePdf({
  required String courseId,
  required String courseTitle,
  required String studentName,
  required String issueDateLabel,
}) async {
  final fonts = await loadCertificatePdfFonts();
  final bytes = await buildCertificatePdf(
    courseTitle: courseTitle,
    studentName: studentName,
    issueDateLabel: issueDateLabel,
    regularFont: fonts.regular,
    boldFont: fonts.bold,
    latinFallbackFont: fonts.latinFallback,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'certificate_$courseId.pdf',
  );
}
