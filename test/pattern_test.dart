import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:stitchcraft_community/pattern.dart' as sc;
import 'package:stitchcraft_community/render.dart';

void main() {
  const thread = sc.Floss('DMC', 'B5200', 'Snow white', 0xFFFFFF);

  test('A 20 by 15 chart keeps empty cells and exact progress through backup', () {
    final p = sc.Pattern(20, 15, 14, [thread]);
    p.cells.fillRange(12, 300, 1);
    for (int i = 12; i < 22; i++) {
      p.done[i] = 1;
    }
    final encoded = jsonEncode(p.pack());
    final restored = sc.Pattern.read(jsonDecode(encoded));
    expect(restored.distribution(), [12, 288]);
    expect(restored.distribution(true), [12, 278]);
    expect(restored.done, orderedEquals(p.done));
    expect(restored.rgba()[3], 0);
    expect(restored.rgba()[12 * 4 + 3], 255);
    expect(jsonDecode(encoded)['completed'], 10);
  });

  test('The documented four-cell example imports with exact progress', () {
    final guide = File('FORMAT.md').readAsStringSync();
    final json = guide.split('```json').last.split('```').first;
    final p = sc.Pattern.read(jsonDecode(json));
    expect([p.w, p.h, p.ct], [2, 2, 14]);
    expect(p.cells, orderedEquals([1, 0, 2, 1]));
    expect(p.done, orderedEquals([1, 0, 0, 0]));
    expect(p.distribution(true), [1, 1, 1]);
    expect(p.pack(thumbnail: false), equals(jsonDecode(json)));
  });

  test('Invalid thread IDs and marks on blank cells are rejected', () {
    final p = sc.Pattern(2, 1, 14, [thread]);
    final saved = p.pack();
    expect(() => sc.Pattern.read({...saved, 'cells': base64Encode([2, 0])}),
        throwsFormatException);
    expect(() => sc.Pattern.read({...saved, 'done': base64Encode([1, 0])}),
        throwsFormatException);
  });

  test('Fill respects a blank boundary and clears old marks', () {
    final p = sc.Pattern(3, 1, 14, [thread],
        Uint8List.fromList([1, 0, 1]), Uint8List.fromList([1, 0, 1]));
    p.flood(0, 0);
    expect(p.cells, orderedEquals([0, 0, 1]));
    expect(p.done, orderedEquals([0, 0, 1]));
  });

  test('Bundled palettes contain distinct thread IDs', () {
    final c = sc.readThreads(File('assets/floss.json').readAsStringSync());
    expect(c.where((f) => f.maker == 'DMC'), hasLength(489));
    expect(c.where((f) => f.maker == 'Anchor'), hasLength(101));
    expect(c.map((t) => t.id).toSet().length, c.length);
  });

  test('Transparent pixels stay blank and opaque white is a stitch', () {
    final raw = im.Image(width:2,height:1,numChannels:4);
    raw.setPixelRgba(0,0,255,255,255,0);
    raw.setPixelRgba(1,0,255,255,255,255);
    final p = sc.generate(raw,2,1,14,[thread],1);
    expect(p.cells,orderedEquals([0,1]));
  });

  test('Irises can be generated, opened, edited and exported', () async {
    final src = im.decodeJpg(File('assets/irises.jpg').readAsBytesSync())!;
    final c = sc.readThreads(File('assets/floss.json').readAsStringSync());
    final made = sc.generate(src,36,28,14,c.where((t)=>t.maker=='DMC').toList(),12);
    expect(made.threads.length, inInclusiveRange(1,12));
    expect(made.distribution().first,0);
    final p = sc.Pattern.read(jsonDecode(File('assets/irises.json').readAsStringSync()));
    expect([p.w,p.h,p.threads.length],[90,60,28]);
    expect(p.distribution()[0],0);
    expect(p.done.every((v)=>v==0),isTrue);
    expect(utf8.decode(svg(p)),startsWith('<svg'));
    expect(utf8.decode(materials(p)),contains('Stitches;Remaining'));
    expect(im.decodePng(p.preview())!.width,90);
    final font = File('assets/Regular.ttf').readAsBytesSync();
    final pdf = await chartPdf(p,ByteData.sublistView(font));
    expect(ascii.decode(pdf.sublist(0,5)),'%PDF-');
  });

  test('Every chart cell appears on one print tile', () {
    final plan = SheetPlan(127, 145, 510, 688, 11, false, overlap: 0);
    final visits = List.filled(plan.w * plan.h, 0);
    for (int i=0;i<plan.pages;i++) {
      final tile=plan.tile(i);
      for (int y=tile.top.toInt();y<tile.bottom;y++) {
        for (int x=tile.left.toInt();x<tile.right;x++) {
          visits[y*plan.w+x]++;
        }
      }
    }
    expect(visits.every((n)=>n==1),isTrue);
  });
}
