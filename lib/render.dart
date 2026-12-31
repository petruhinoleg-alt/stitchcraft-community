import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'pattern.dart' as sc;

const shades = [
  0xfff7f2e7,
  0xffffffff,
  0xffd7c6ab,
  0xffc7dae3,
  0xff32373b,
  0xff1a1b24,
  0xff8a9b71,
  0xff9f4652,
  0xffc28e37,
];
const markAlphabet = 'ABCDEFGJKLMPQRSWZ0123456789*=#%@&?!<>/abcdefgy';
const legacyAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ0123456789+*=#%@&?!<>/';
String symbolText(int i) {
  if (i >= 216) return legacyAlphabet[(i - 216) % 46];
  if (i < 16) {
    return [
      'o',
      '[]',
      '/\\',
      '<>',
      '+',
      'X',
      '•',
      'U',
      'V',
      '||',
      '//',
      'T',
      '-',
      'H',
      'N',
      'Y',
    ][i];
  }
  return markAlphabet[(i - 16) % 46];
}

final _markContrast = <int, int>{};
int contrastOn(int c) => _markContrast.putIfAbsent(
  c,
  () => Color(0xff000000 | c).computeLuminance() > .179 ? 0x000000 : 0xffffff,
);

abstract class SheetInk {
  void segment(double x, double y, double x2, double y2, int rgb, double width);
  void disk(double x, double y, double r, int rgb);
  void text(String v, double x, double y, double s, int rgb);
  void rect(double x, double y, double w, double h, int rgb);
  void glyph(int id, double x, double y, double s, int rgb) {
    void l(double a, double b, double c, double d) =>
        segment(x + s * a, y + s * b, x + s * c, y + s * d, rgb, s * .085);
    if (id >= 16) {
      final mod = (id % 200 - 16) ~/ 46;
      text(symbolText(id), x, y, s * .74, rgb);
      if (mod == 1 || mod == 3) disk(x - .35 * s, y - .32 * s, s * .071, rgb);
      if (mod == 2 || mod == 3) disk(x + .35 * s, y + .32 * s, s * .071, rgb);
      return;
    }
    if (id == 0) {
      for (int a = 0; a < 16; a++) {
        final z = math.pi * a / 8, t = z + math.pi / 8;
        l(
          .3 * math.cos(z),
          .3 * math.sin(z),
          .3 * math.cos(t),
          .3 * math.sin(t),
        );
      }
    } else if (id == 6) {
      disk(x, y, .23 * s, rgb);
    } else {
      final paths = const [
        '',
        '06820',
        '1681',
        '13751',
        '17 35',
        '08 26',
        '',
        '06782',
        '072',
        '06 28',
        '61 72',
        '02 17',
        '35',
        '06 28 35',
        '0628',
        '047 24',
      ];
      // 3 x 3 vertices; each subpath is a pen stroke.
      for (final path in paths[id].split(' ')) {
        for (int j = 1; j < path.length; j++) {
          int i = path.codeUnitAt(j - 1) - 48, k = path.codeUnitAt(j) - 48;
          l(
            (i % 3 - 1) * .29,
            (i ~/ 3 - 1) * .3,
            (k % 3 - 1) * .29,
            (k ~/ 3 - 1) * .3,
          );
        }
      }
    }
  }
}

class CanvasInk extends SheetInk {
  final Canvas canvas;
  CanvasInk(this.canvas);
  final pen = Paint();
  final cache = <String, TextPainter>{};
  @override
  void segment(
    double x,
    double y,
    double x2,
    double y2,
    int rgb,
    double width,
  ) {
    canvas.drawLine(
      Offset(x, y),
      Offset(x2, y2),
      pen
        ..color = Color(0xff000000 | rgb)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void rect(double x, double y, double w, double h, int rgb) {
    canvas.drawRect(
      Rect.fromLTWH(x, y, w, h),
      pen
        ..color = Color(rgb | 0xff000000)
        ..isAntiAlias = false,
    );
    pen.isAntiAlias = true;
  }

  @override
  void disk(double x, double y, double r, int rgb) =>
      canvas.drawCircle(Offset(x, y), r, pen..color = Color(rgb | 0xff000000));
  @override
  void text(String v, double x, double y, double s, int rgb) {
    final t = cache.putIfAbsent(
      '$v/$s/$rgb',
      () => TextPainter(
        text: TextSpan(
          text: v,
          style: TextStyle(
            fontFamily: 'ChartFont',
            fontSize: s,
            color: Color(rgb | 0xff000000),
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(),
    );
    t.paint(canvas, Offset(x - t.width / 2, y - t.height / 2));
  }
}

class ThreadMark extends CustomPainter {
  final int symbol, rgb;
  ThreadMark(this.symbol, this.rgb);
  @override
  void paint(Canvas canvas, Size size) => CanvasInk(canvas).glyph(
    symbol,
    size.width / 2,
    size.height / 2,
    size.shortestSide,
    contrastOn(rgb),
  );
  @override
  bool shouldRepaint(ThreadMark old) => old.symbol != symbol || old.rgb != rgb;
}

String f2(num n) => n.toStringAsFixed(2);

class PdfInk extends SheetInk {
  final PdfGraphics a;
  final PdfFont font;
  final double height;
  PdfInk(this.a, this.font, this.height);
  @override
  void glyph(int id, double x, double y, double s, int rgb) {
    if (id == 0) {
      a
        ..setStrokeColor(col(rgb))
        ..setLineWidth(s * .085)
        ..drawEllipse(x, height - y, s * .3, s * .3)
        ..strokePath();
    } else {
      super.glyph(id, x, y, s, rgb);
    }
  }

  PdfColor col(int n) => PdfColor.fromInt(0xff000000 | n);
  @override
  void segment(
    double x,
    double y,
    double x2,
    double y2,
    int rgb,
    double width,
  ) {
    a
      ..setStrokeColor(col(rgb))
      ..setLineWidth(width)
      ..drawLine(x, height - y, x2, height - y2)
      ..strokePath();
  }

  @override
  void disk(double x, double y, double r, int rgb) {
    a
      ..setFillColor(col(rgb))
      ..drawEllipse(x, height - y, r, r)
      ..fillPath();
  }

  @override
  void rect(double x, double y, double w, double h, int rgb) {
    a
      ..setFillColor(col(rgb))
      ..drawRect(x, height - y - h, w, h)
      ..fillPath();
  }

  @override
  void text(String v, double x, double y, double s, int rgb) {
    a
      ..setFillColor(col(rgb))
      ..drawString(
        font,
        s,
        v,
        x - font.stringMetrics(v).width * s / 2,
        y.isNaN ? 0 : height - y - s * .35,
      );
  }
}

class SvgInk extends SheetInk {
  final out = StringBuffer();
  final defined = <String>{};
  @override
  void glyph(int id, double x, double y, double s, int rgb) {
    final key = 'g${id}_$rgb';
    if (defined.add(key)) {
      out.write('<defs><g id="$key">');
      super.glyph(id, 0, 0, s, rgb);
      out.write('</g></defs>');
    }
    out.write('<use xlink:href="#$key" x="${f2(x)}" y="${f2(y)}"/>');
  }

  String col(int c) => '#${(c & 0xffffff).toRadixString(16).padLeft(6, '0')}';
  @override
  void segment(
    double x,
    double y,
    double x2,
    double y2,
    int rgb,
    double width,
  ) => out.write(
    '<path stroke="${col(rgb)}" stroke-width="${f2(width)}" d="M${f2(x)} ${f2(y)}L${f2(x2)} ${f2(y2)}"/>',
  );
  @override
  void disk(double x, double y, double r, int rgb) =>
      out.write('<circle fill="${col(rgb)}" cx="$x" cy="$y" r="$r"/>');
  @override
  void rect(double x, double y, double w, double h, int rgb) => out.write(
    '<rect x="$x" y="$y" width="$w" height="$h" fill="${col(rgb)}"/>',
  );
  @override
  void text(String v, double x, double y, double s, int rgb) => out.write(
    '<text x="$x" y="${y + s * .35}" font-size="$s" text-anchor="middle" fill="${col(rgb)}">${const HtmlEscape().convert(v)}</text>',
  );
}

class SheetPlan {
  final int w, h;
  final double areaW, areaH;
  final bool single;
  final int overlap;
  final double symbolScale;
  late final double cell;
  late final int cols, rows, nx, ny;
  SheetPlan(
    this.w,
    this.h,
    this.areaW,
    this.areaH,
    double unit,
    this.single, {
    this.overlap = 1,
    this.symbolScale = 1,
  }) {
    cell = single ? math.min((areaW - 44) / w, (areaH - 44) / h) : unit;
    cols = single ? w : ((areaW - 44) / cell).floor() - overlap;
    rows = single ? h : ((areaH - 44) / cell).floor() - overlap;
    if (cols < 1 || rows < 1) throw const FormatException();
    nx = (w / cols).ceil();
    ny = (h / rows).ceil();
  }
  int get pages => nx * ny;
  Rect tile(int index) {
    // Share residual rows/columns across pages. Keep the requested cell
    // size and leave space for the overlap outside each owned rectangle.
    final x = index % nx, y = index ~/ nx;
    return Rect.fromLTRB(
      (x * w ~/ nx).toDouble(),
      (y * h ~/ ny).toDouble(),
      ((x + 1) * w ~/ nx).toDouble(),
      ((y + 1) * h ~/ ny).toDouble(),
    );
  }
}

String safeCsv(Object v) {
  var s = v.toString();
  if (RegExp(r'^[=+@\-\t\r]').hasMatch(s)) s = "'$s";
  return '"${s.replaceAll('"', '""')}"';
}

// Render the same symbols on the canvas, SVG chart and printed pages.
void drawGrid(SheetInk out, sc.Pattern p, Rect bounds, double step, {
  bool marks = false, bool symbols = true, double margin = 0,
}) {
  final left = bounds.left.toInt(), top = bounds.top.toInt();
  final right = bounds.right.toInt(), bottom = bounds.bottom.toInt();
  for (int y = top; y < bottom; y++) {
    for (int x = left; x < right; x++) {
      final i = y * p.w + x, k = p.cells[i];
      if (k == 0) continue;
      final a = margin + (x - left) * step, b = margin + (y - top) * step;
      final rgb = p.threads[k - 1].rgb;
      final finished = marks && p.done[i] == 1;
      out.rect(a, b, step, step, finished ? 0xDCE8DF : rgb);
      if (finished) {
        out.segment(a + .2*step,b + .5*step,a + .44*step,b + .74*step,0x235438,step*.09);
        out.segment(a + .44*step,b + .74*step,a + .8*step,b + .24*step,0x235438,step*.09);
      } else if (symbols) {
        out.glyph(k - 1, a + step / 2, b + step / 2, step, contrastOn(rgb));
      }
    }
  }
  for (int x = left; x <= right; x++) {
    final a = margin + (x - left)*step;
    out.segment(a,margin,a,margin + bounds.height*step,0x897E72,x % 10 == 0 ? 1 : .25);
    if (margin > 0 && x % 10 == 0) out.text('$x',a,margin/2,8,0x413C38);
  }
  for (int y = top; y <= bottom; y++) {
    final b = margin + (y - top)*step;
    out.segment(margin,b,margin + bounds.width*step,b,0x897E72,y % 10 == 0 ? 1 : .25);
    if (margin > 0 && y % 10 == 0) out.text('$y',margin/2,b,8,0x413C38);
  }
}

class ChartPainter extends CustomPainter {
  final sc.Pattern chart;
  final bool symbols;
  ChartPainter(this.chart, this.symbols);
  @override
  void paint(Canvas canvas, Size size) {
    final ink = CanvasInk(canvas);
    drawGrid(ink,chart,Rect.fromLTWH(0,0,chart.w.toDouble(),chart.h.toDouble()),
        size.width/chart.w,marks:true,symbols:symbols);
    for (final painter in ink.cache.values) {
      painter.dispose();
    }
  }
  @override
  bool shouldRepaint(ChartPainter oldDelegate) => true;
}

Uint8List svg(sc.Pattern p) {
  final ink = SvgInk(), w = p.w*20 + 44, h = p.h*20 + 44;
  ink.out.write('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 $w $h" font-family="sans-serif">');
  drawGrid(ink,p,Rect.fromLTWH(0,0,p.w.toDouble(),p.h.toDouble()),20,margin:22);
  ink.out.write('</svg>');
  return Uint8List.fromList(utf8.encode(ink.out.toString()));
}

Uint8List materials(sc.Pattern p) {
  final all = p.distribution(), left = p.distribution(true);
  final s = StringBuffer('\ufeffBrand;Code;Name;RGB;Stitches;Remaining;ApproxMetres\r\n');
  for (int i=0;i<p.threads.length;i++) {
    final n=all[i+1];
    if(n==0) continue;
    s.write([...p.threads[i].data,n,left[i+1],f2(sc.metres(n,p.ct))].map(safeCsv).join(';'));
    s.write('\r\n');
  }
  return Uint8List.fromList(utf8.encode(s.toString()));
}

Future<Uint8List> chartPdf(sc.Pattern p, ByteData face) async {
  final font = pw.Font.ttf(face);
  final doc = pw.Document(title:'StitchCraft Community');
  final plan = SheetPlan(p.w,p.h,510,688,11,false,overlap:0);
  final count = p.distribution();
  pw.Widget line(String s, [double size=11]) => pw.Text(s,style:pw.TextStyle(font:font,fontSize:size));
  void page(String title, List<pw.Widget> Function(pw.Context) body) {
    doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(32),
      build:(c)=>pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
        line('StitchCraft Community    /    $title',16),pw.SizedBox(height:10),
        ...body(c),
        pw.SizedBox(height:8),
        line('Floss data adapted from ChartAStitch © 2026   •   chartastitch.com/dmc-color-chart   •   CC BY 4.0',8),
        line('https://creativecommons.org/licenses/by/4.0/',8),
      ])));
  }
  for(int start=0; start<p.threads.length;start+=24) {
    final first=start;
    page('Thread key   ·   ${p.w} × ${p.h}   ·   Aida ${p.ct}',(c)=>[
      line('${f2(p.widthCm)} × ${f2(p.heightCm)} cm   /   ${p.cells.length-count[0]} stitches'),
      pw.SizedBox(height:12),
      for(int k=first;k<math.min(first+24,p.threads.length);k++)
        pw.SizedBox(height:25,child:pw.Row(children:[
          pw.CustomPaint(size:const PdfPoint(18,18),painter:(a,size){
            final ink=PdfInk(a,font.getFont(c),18), rgb=p.threads[k].rgb;
            ink.rect(0,0,18,18,rgb);
            ink.glyph(k,9,9,18,contrastOn(rgb));
          }),
          pw.SizedBox(width:12),line('${p.threads[k].id}    /    ${count[k+1]} stitches    /    ~ ${f2(sc.metres(count[k+1],p.ct))} m'),
        ])),
    ]);
  }
  for(int n=0;n<plan.pages;n++){
    final r=plan.tile(n);
    page('Sheet ${n+1} / ${plan.pages}',(c)=>[
      line('X ${r.left.toInt()+1}–${r.right.toInt()}     Y ${r.top.toInt()+1}–${r.bottom.toInt()}'),
      pw.CustomPaint(size:const PdfPoint(510,688),painter:(a,size)=>
        drawGrid(PdfInk(a,font.getFont(c),size.y),p,r,plan.cell,margin:22)),
    ]);
  }
  return doc.save();
}
