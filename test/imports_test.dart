import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:stitchcraft_community/imports.dart';

void main() {
  test('The file length must be positive and fit the byte budget', () async {
    final tmp = await Directory.systemTemp.createTemp('stitchcraft-test-');
    addTearDown(() => tmp.delete(recursive: true));
    final file = File('${tmp.path}/photo')..createSync();
    await expectLater(readBounded(file.path, 4), throwsFormatException);
    await file.writeAsBytes([1, 2, 3, 4]);
    expect(await readBounded(file.path, 4), orderedEquals([1, 2, 3, 4]));
    await expectLater(readBounded(file.path, 3), throwsFormatException);
    await expectLater(readPhoto(file.path), throwsFormatException);
  });

  test('Photo size is limited before preview, including extreme dimensions', () {
    checkPhotoSize(4000, 4000);
    checkPhotoSize(8000, 2000);
    expect(() => checkPhotoSize(4001, 4000), throwsFormatException);
    expect(() => checkPhotoSize(1, 16000001), throwsFormatException);
    expect(() => checkPhotoSize(0, 20), throwsFormatException);
    expect(() => checkPhotoSize(20, 0), throwsFormatException);
  });

  test('The checked decoder can read PNG and JPEG but rejects other data', () async {
    final bytes = await readPhoto('assets/irises.jpg');
    expect(checkedDecoder(bytes).decodeFrame(0), isNotNull);
    final png = im.encodePng(im.Image(width: 4, height: 7));
    final frame = checkedDecoder(png).decodeFrame(0)!;
    expect([frame.width, frame.height], [4, 7]);
    expect(() => checkedDecoder(Uint8List(20)), throwsFormatException);
  });
}
