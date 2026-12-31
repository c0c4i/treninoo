import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:treninoo/utils/ticket_pdf.dart';

String url(String content) =>
    'data:application/pdf;base64,${base64Encode(utf8.encode(content))}';

void main() {
  test('keeps every PDF of a round trip, in order', () {
    final pdfs = TicketPdf.decode([url('%PDF-out'), url('%PDF-back')]);
    expect(pdfs.map(utf8.decode), ['%PDF-out', '%PDF-back']);
    expect(TicketPdf.names(2).toSet(), hasLength(2));
  });

  test('rejects anything that is not a list of PDFs', () {
    for (final bad in [
      null,
      <String>[],
      [null],
      [url('<html>')],
      [url('%PDF-ok'), url('')],
    ]) {
      expect(() => TicketPdf.decode(bad), throwsFormatException);
    }
  });
}
