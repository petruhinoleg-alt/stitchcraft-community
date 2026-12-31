import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as im;

const maxPhotoBytes = 25000000;
const maxBackupBytes = 2000000;
const maxPhotoPixels = 16000000;

/// Check the actual file length before allocating memory. Never extend the
/// read if a file provider changes the file after the initial size check.
Future<Uint8List> readBounded(String path, int limit) async {
  final file = await File(path).open();
  try {
    final length = await file.length();
    if (length <= 0 || length > limit) throw const FormatException();
    final bytes = await file.read(length);
    if (bytes.length != length || await file.length() != length) {
      throw const FormatException();
    }
    return bytes;
  } finally {
    await file.close();
  }
}

void checkPhotoSize(int width, int height) {
  if (width < 1 || height < 1 || width > maxPhotoPixels ~/ height) {
    throw const FormatException();
  }
}

/// Only try supported decoders. Inspect the header before either the Flutter
/// preview or the conversion worker can decode a full frame.
im.Decoder checkedDecoder(Uint8List bytes) {
  if (bytes.length < 8 || bytes.length > maxPhotoBytes) {
    throw const FormatException();
  }
  final im.Decoder decoder;
  if (bytes[0] == 0xff && bytes[1] == 0xd8) {
    decoder = im.JpegDecoder();
  } else if (bytes[0] == 0x89 && bytes[1] == 0x50) {
    decoder = im.PngDecoder();
  } else {
    throw const FormatException();
  }
  final info = decoder.startDecode(bytes);
  if (info == null) throw const FormatException();
  checkPhotoSize(info.width, info.height);
  return decoder;
}

Future<Uint8List> readPhoto(String path) async {
  final bytes = await readBounded(path, maxPhotoBytes);
  checkedDecoder(bytes);
  return bytes;
}
