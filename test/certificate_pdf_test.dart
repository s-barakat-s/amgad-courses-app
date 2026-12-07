import 'dart:io';
import 'dart:typed_data';

import 'package:amgad_courses_app/utils/certificate_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ByteData> _fontBytes(String name) async {
  final bytes = await File('assets/fonts/$name').readAsBytes();
  return ByteData.sublistView(bytes);
}

void main() {
  test('buildCertificatePdf produces a non-empty PDF', () async {
    final bytes = await buildCertificatePdf(
      courseTitle: 'الاستعداد لرمضان ١٤٤٨',
      studentName: 'سيف بركات',
      issueDateLabel: '١ رجب ١٤٤٨ هـ',
      regularFont: await _fontBytes('NotoNaskhArabic-Regular.ttf'),
      boldFont: await _fontBytes('NotoNaskhArabic-Bold.ttf'),
      latinFallbackFont: await _fontBytes('DejaVuSans.ttf'),
    );

    expect(bytes.lengthInBytes, greaterThan(1000));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');

    // Saved for visual inspection during development (VM only).
    await File('/tmp/sample-certificate.pdf').writeAsBytes(bytes);
  });
}
