import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

/// Apple Wallet, through PassKit's "Add to Wallet" sheet (AppDelegate.swift).
class AppleWallet {
  static const _channel = MethodChannel('treninoo/wallet');

  /// The passes in a download: a single .pkpass (itself a zip with
  /// pass.json), or a .pkpasses / zip bundle of .pkpass files. Empty if it's
  /// neither.
  static List<Uint8List> passesIn(Uint8List bytes) {
    // archive 4.0.2's decoder never returns on bytes that aren't a zip.
    const magic = [0x50, 0x4B, 0x03, 0x04]; // PK\x03\x04
    if (bytes.length < 4 || !magic.indexed.every((e) => bytes[e.$1] == e.$2)) {
      return [];
    }
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return [];
    }
    if (zip.findFile('pass.json') != null) return [bytes];
    return [
      for (final f in zip.files)
        if (f.isFile && f.name.toLowerCase().endsWith('.pkpass')) f.content,
    ];
  }

  /// Shows the sheet; throws a [PlatformException] if a pass is invalid.
  static Future<void> add(List<Uint8List> passes) =>
      _channel.invokeMethod('addPasses', passes);
}
