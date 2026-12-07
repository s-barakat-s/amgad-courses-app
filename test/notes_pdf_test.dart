import 'dart:io';
import 'dart:typed_data';

import 'package:amgad_courses_app/models/models.dart';
import 'package:amgad_courses_app/utils/notes_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ByteData> _fontBytes(String name) async {
  final bytes = await File('assets/fonts/$name').readAsBytes();
  return ByteData.sublistView(bytes);
}

List<Note> _sampleNotes() => [
      Note(
        id: 'n1',
        courseId: 'ramadan-1448',
        lessonId: 'ramadan-l1',
        second: 0,
        text: 'النية قبل العمل — الإخلاص أول خطوة في الاستعداد.',
        createdAt: DateTime(2026, 12, 7, 10, 0),
      ),
      Note(
        id: 'n2',
        courseId: 'ramadan-1448',
        lessonId: 'ramadan-l1',
        second: 125,
        text: 'الاستعداد يبدأ من رجب، وليس من أول رمضان.',
        createdAt: DateTime(2026, 12, 7, 10, 5),
      ),
      Note(
        id: 'n3',
        courseId: 'ramadan-1448',
        lessonId: 'ramadan-l1',
        second: 3725,
        text: 'تثبيت ورد يومي صغير خير من ورد كبير متقطع.',
        createdAt: DateTime(2026, 12, 7, 10, 9),
      ),
    ];

void main() {
  test('buildLessonNotesPdf produces a non-empty PDF', () async {
    final bytes = await buildLessonNotesPdf(
      courseTitle: 'الاستعداد لرمضان ١٤٤٨',
      lessonTitle: 'الدرس الأول: لماذا نستعد؟',
      notes: _sampleNotes(),
      regularFont: await _fontBytes('NotoNaskhArabic-Regular.ttf'),
      boldFont: await _fontBytes('NotoNaskhArabic-Bold.ttf'),
      latinFallbackFont: await _fontBytes('DejaVuSans.ttf'),
    );

    expect(bytes.lengthInBytes, greaterThan(1000));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');

    // Saved for visual inspection during development (VM only).
    await File('/tmp/sample-notes.pdf').writeAsBytes(bytes);
  });

  test('buildLessonNotesPdf handles an empty notes list', () async {
    final bytes = await buildLessonNotesPdf(
      courseTitle: 'الاستعداد لرمضان ١٤٤٨',
      lessonTitle: 'الدرس الأول: لماذا نستعد؟',
      notes: const [],
      regularFont: await _fontBytes('NotoNaskhArabic-Regular.ttf'),
      boldFont: await _fontBytes('NotoNaskhArabic-Bold.ttf'),
      latinFallbackFont: await _fontBytes('DejaVuSans.ttf'),
    );

    expect(bytes.lengthInBytes, greaterThan(500));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });
}
