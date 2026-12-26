import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treninoo/utils/apple_wallet.dart';

Uint8List zip(Map<String, List<int>> files) {
  final a = Archive();
  files.forEach((name, bytes) => a.addFile(ArchiveFile.bytes(name, bytes)));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  final pass = zip({'pass.json': utf8.encode('{}'), 'icon.png': [1, 2]});

  test('single pkpass is returned as is', () {
    expect(AppleWallet.passesIn(pass), [pass]);
  });

  test('bundle yields its pkpass files', () {
    final bundle = zip({'1-1.pkpass': pass, '1-2.PKPASS': pass, 'x.txt': [1]});
    final passes = AppleWallet.passesIn(bundle);
    expect(passes, hasLength(2));
    expect(passes.first, pass);
  });

  test('not a zip yields nothing', () {
    expect(AppleWallet.passesIn(Uint8List.fromList(utf8.encode('nope'))), isEmpty);
  });
}
