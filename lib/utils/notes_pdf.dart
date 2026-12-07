import 'dart:typed_data';

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/models.dart';
import 'time_format.dart';

/// Arabic PDF export of one lesson's timestamped notes.
///
/// The PDF is built with the `pdf` package and a bundled Naskh font
/// (Noto Naskh Arabic, OFL), so it renders correctly offline and on any
/// device. Layout is RTL: lesson title + course title header, then one
/// row per note — timestamp chip (mm:ss) + note text, in lesson order.
///
/// Scope (see QUESTIONS.md Q5): per-lesson export only. Course-wide
/// export and bundling summaries/mindmaps are still open questions.

const _fontRegularAsset = 'assets/fonts/NotoNaskhArabic-Regular.ttf';
const _fontBoldAsset = 'assets/fonts/NotoNaskhArabic-Bold.ttf';

/// Latin fallback: Noto Naskh Arabic has no glyphs for `/`, `—`, `–`,
/// `-`, `(`, `)`, `…`, so any of those (including inside a student's own
/// note text) render from DejaVu Sans instead of tofu boxes.
const _fontLatinFallbackAsset = 'assets/fonts/DejaVuSans.ttf';

/// Loads the bundled fonts. Called once per export.
Future<({ByteData regular, ByteData bold, ByteData latinFallback})>
    loadNotesPdfFonts() async {
  final regular = await rootBundle.load(_fontRegularAsset);
  final bold = await rootBundle.load(_fontBoldAsset);
  final latinFallback = await rootBundle.load(_fontLatinFallbackAsset);
  return (regular: regular, bold: bold, latinFallback: latinFallback);
}

/// Pure builder: returns the PDF bytes for [notes] of one lesson.
///
/// Takes the font bytes as parameters so it can be unit-tested without
/// the asset bundle. [notes] should already be sorted by second
/// (see [AppStore.notesForLesson]); they are re-sorted defensively.
Future<Uint8List> buildLessonNotesPdf({
  required String courseTitle,
  required String lessonTitle,
  required List<Note> notes,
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

  final sorted = List<Note>.of(notes)
    ..sort((a, b) => a.second.compareTo(b.second));
  final now = DateTime.now();
  const arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final dateLabel = '${now.day} ${arabicMonths[now.month - 1]} ${now.year}';

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 28, 36, 36),
      textDirection: pw.TextDirection.rtl,
      theme: theme,
      header: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            courseTitle,
            style: pw.TextStyle(fontSize: 12, color: muted),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            lessonTitle,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: deepBlue,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'ملاحظاتي على الدرس — $dateLabel',
            style: pw.TextStyle(fontSize: 11, color: muted),
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: gold, thickness: 2),
          pw.SizedBox(height: 4),
        ],
      ),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'أمجد سمير',
            style: pw.TextStyle(fontSize: 10, color: muted),
          ),
          pw.Text(
            'صفحة ${context.pageNumber} من ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 10, color: muted),
          ),
        ],
      ),
      build: (context) {
        if (sorted.isEmpty) {
          return [
            pw.SizedBox(height: 24),
            pw.Text(
              'لا توجد ملاحظات بعد في هذا الدرس.',
              style: const pw.TextStyle(fontSize: 14),
            ),
          ];
        }
        return [
          pw.Text(
            'عدد الملاحظات: ${sorted.length}',
            style: pw.TextStyle(fontSize: 12, color: muted),
          ),
          pw.SizedBox(height: 12),
          for (final note in sorted) ...[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: deepBlue),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(6),
                    ),
                  ),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: pw.Text(
                    formatPosition(note.second),
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: deepBlue,
                    ),
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Text(
                    note.text,
                    style: const pw.TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Divider(color: PdfColors.grey300, thickness: 0.5),
            pw.SizedBox(height: 8),
          ],
        ];
      },
    ),
  );
  return doc.save();
}

/// Builds the PDF for one lesson and opens the platform share sheet so
/// the student can save it (Files / Drive) or send it. Throws on failure;
/// callers show a SnackBar.
Future<void> exportLessonNotesPdf({
  required String courseTitle,
  required String lessonTitle,
  required String lessonId,
  required List<Note> notes,
}) async {
  final fonts = await loadNotesPdfFonts();
  final bytes = await buildLessonNotesPdf(
    courseTitle: courseTitle,
    lessonTitle: lessonTitle,
    notes: notes,
    regularFont: fonts.regular,
    boldFont: fonts.bold,
    latinFallbackFont: fonts.latinFallback,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'notes_$lessonId.pdf',
  );
}
