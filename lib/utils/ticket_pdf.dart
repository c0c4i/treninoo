import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// Ticket PDFs downloaded from lefrecce, handed to the system share sheet
/// (save, print, send). They hold personal data: never log or upload them.
class TicketPdf {
  /// The PDFs in a list of `data:<type>;base64,<bytes>` URLs. Throws if there
  /// are none or one isn't a PDF.
  static List<Uint8List> decode(Object? urls) {
    if (urls is! List || urls.isEmpty) throw const FormatException('no-pdfs');
    return [for (final url in urls) _decode(url)];
  }

  static Uint8List _decode(Object? url) {
    if (url is! String) throw const FormatException('not-a-string');
    final bytes = base64Decode(url.substring(url.indexOf(',') + 1));
    if (bytes.length < 5 ||
        ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-') {
      throw const FormatException('not-a-pdf');
    }
    return bytes;
  }

  /// Our own names, numbered: lefrecce's could clash or hold a path.
  static List<String> names(int count) => [
        for (var i = 1; i <= count; i++)
          count == 1
              ? 'biglietto-trenitalia.pdf'
              : 'biglietto-trenitalia-$i.pdf',
      ];

  /// [origin] anchors the sheet; iPads refuse to show it without one.
  static Future<void> share(List<Uint8List> pdfs, Rect origin) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          for (final pdf in pdfs)
            XFile.fromData(
              pdf,
              mimeType: 'application/pdf',
            ),
        ],
        fileNameOverrides: names(pdfs.length),
        sharePositionOrigin: origin,
      ),
    );
  }
}
