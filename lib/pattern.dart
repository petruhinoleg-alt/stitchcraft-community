import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as im;

typedef Data = Map<String, dynamic>;

class Floss {
  final String maker, code, name;
  final int rgb;
  const Floss(this.maker, this.code, this.name, this.rgb);
  factory Floss.read(List a) {
    if (a.length != 4 ||
        !['DMC', 'Anchor'].contains(a[0]) ||
        a[1] is! String ||
        a[2] is! String ||
        !RegExp(r'^#[a-fA-F0-9]{6}$').hasMatch(a[3])) {
      throw const FormatException();
    }
    return Floss(a[0], a[1], a[2], int.parse(a[3].substring(1), radix: 16));
  }
  String get id => '$maker $code';
  List<String> get data => [
    maker,
    code,
    name,
    '#${rgb.toRadixString(16).padLeft(6, '0')}',
  ];
}

List<Floss> readThreads(String text) => [
  for (final row in jsonDecode(text)) Floss.read(row),
];
const counts = [11, 14, 16, 18, 20, 22];
double metres(int n, int ct) => n * 2.54 / ct * 4.83 * 2 / 6 * 1.15 / 100;

class Pattern {
  final int w, h, ct;
  final Uint8List cells, done;
  final List<Floss> threads;
  Pattern(
    this.w,
    this.h,
    this.ct,
    this.threads, [
    Uint8List? colors,
    Uint8List? marked,
  ]) : cells = colors ?? Uint8List(w * h),
       done = marked ?? Uint8List(w * h);
  factory Pattern.read(Data data) {
    final p = Pattern(
      data['w'],
      data['h'],
      data['ct'],
      [for (final a in data['threads']) Floss.read(a)],
      base64Decode(data['cells']),
      base64Decode(data['done']),
    );
    if (p.w < 1 ||
        p.h < 1 ||
        p.w > 500 ||
        p.h > 500 ||
        !counts.contains(p.ct) ||
        p.cells.length != p.w * p.h ||
        p.done.length != p.cells.length ||
        p.threads.isEmpty ||
        p.threads.length > 200 ||
        p.threads.map((t) => t.id).toSet().length != p.threads.length) {
      throw const FormatException();
    }
    for (int i = 0; i < p.cells.length; i++) {
      if (p.cells[i] > p.threads.length ||
          p.done[i] > 1 ||
          p.cells[i] == 0 && p.done[i] == 1) {
        throw const FormatException();
      }
    }
    return p;
  }
  Pattern copy() => Pattern(
    w,
    h,
    ct,
    [...threads],
    Uint8List.fromList(cells),
    Uint8List.fromList(done),
  );
  double get widthCm => w * 2.54 / ct;
  double get heightCm => h * 2.54 / ct;
  List<int> distribution([bool remaining = false]) {
    final a = List.filled(threads.length + 1, 0);
    for (int i = 0; i < cells.length; i++) {
      if (!remaining || done[i] == 0) a[cells[i]]++;
    }
    return a;
  }

  Data pack({bool thumbnail = true}) {
    final numbers = distribution();
    final total = cells.length - numbers[0];
    final completed = done.fold<int>(0, (s, v) => s + v);
    return {
      'kind': 'pattern',
      'w': w,
      'h': h,
      'ct': ct,
      'threads': [for (final t in threads) t.data],
      'cells': base64Encode(cells),
      'done': base64Encode(done),
      'catalog': 1,
      'total': total,
      'completed': completed,
      'colors': numbers.skip(1).where((n) => n > 0).length,
      if (thumbnail) 'thumb': base64Encode(preview(180)),
    };
  }

  Uint8List rgba({int highlight = 0, bool hide = false, bool marks = false}) {
    final a = Uint8List(cells.length * 4);
    for (int i = 0; i < cells.length; i++) {
      final k = cells[i];
      if (k == 0 || hide && done[i] == 1) continue;
      final rgb = threads[k - 1].rgb;
      a[i * 4] = rgb >> 16;
      a[i * 4 + 1] = rgb >> 8;
      a[i * 4 + 2] = rgb;
      a[i * 4 + 3] = highlight > 0 && k != highlight
          ? 50
          : marks && done[i] == 1
          ? 95
          : 255;
    }
    return a;
  }

  Uint8List preview([int edge = 500]) {
    final raw = im.Image.fromBytes(
      width: w,
      height: h,
      bytes: rgba().buffer,
      numChannels: 4,
    );
    final image = math.max(w, h) <= edge
        ? raw
        : im.copyResize(
            raw,
            width: math.max(1, (w * edge / math.max(w, h)).round()),
            height: math.max(1, (h * edge / math.max(w, h)).round()),
            interpolation: im.Interpolation.average,
          );
    return im.encodePng(image, level: 2);
  }

  void change(int i, int to) {
    if (cells[i] != to) {
      cells[i] = to;
      done[i] = 0;
    }
  }

  void flood(int start, int to) {
    final old = cells[start];
    if (old == to) return;
    final queue = <int>[start];
    change(start, to);
    void add(int v) {
      if (cells[v] == old) {
        change(v, to);
        queue.add(v);
      }
    }

    for (int i = 0; i < queue.length; i++) {
      final v = queue[i];
      if (v % w != 0) add(v - 1);
      if (v % w < w - 1) add(v + 1);
      if (v >= w) add(v - w);
      if (v + w < cells.length) add(v + w);
    }
  }
}

typedef Lab = (double, double, double);
double linear(int x) {
  final v = x / 255;
  return v <= .04045 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
}

Lab perceptual(int col) {
  final r = linear(col >> 16),
      g = linear((col >> 8) & 255),
      b = linear(col & 255);
  double root(double x) => math.pow(x, 1 / 3).toDouble();
  final l = root(.41222147 * r + .53633254 * g + .05144599 * b),
      m = root(.2119035 * r + .68069955 * g + .10739696 * b),
      s = root(.08830246 * r + .28171884 * g + .6299787 * b);
  return (
    .21045426 * l + .79361779 * m - .00407205 * s,
    1.9779985 * l - 2.4285922 * m + .4505937 * s,
    .025904 * l + .78277177 * m - .80867577 * s,
  );
}

double delta(Lab a, Lab b) {
  final l = a.$1 - b.$1, x = a.$2 - b.$2, y = a.$3 - b.$3;
  return l * l + x * x + y * y;
}

class Frame {
  final int turns;
  final bool mirror;
  final double aspect, crop, dx, dy, light, contrast;
  const Frame({
    this.turns = 0,
    this.mirror = false,
    this.aspect = 0,
    this.crop = 1,
    this.dx = .5,
    this.dy = .5,
    this.light = 1,
    this.contrast = 1,
  });
  im.Image apply(im.Image src) {
    var a = turns % 4 == 0 ? src : im.copyRotate(src, angle: (turns % 4) * 90);
    if (mirror) a = im.flipHorizontal(a.clone());
    final ratio = aspect == 0 ? a.width / a.height : aspect;
    final w = math.max(1, (math.min(a.width, a.height * ratio) * crop).round()),
        h = math.max(1, (math.min(a.height, a.width / ratio) * crop).round());
    a = im.copyCrop(
      a,
      x: ((a.width - w) * dx).round(),
      y: ((a.height - h) * dy).round(),
      width: w,
      height: h,
    );
    if (light != 1 || contrast != 1) {
      im.adjustColor(a, brightness: light, contrast: contrast);
    }
    return a;
  }
}

// Pixel channels with transparency are premultiplied before downsampling.
Pattern generate(
  im.Image frame,
  int w,
  int h,
  int ct,
  List<Floss> catalog,
  int maxColors, {
  bool smooth = true,
  bool detail = false,
}) {
  if (w < 1 ||
      w > 500 ||
      h < 1 ||
      h > 500 ||
      maxColors < 1 ||
      maxColors > 200 ||
      catalog.isEmpty) {
    throw const FormatException();
  }
  var source = frame;
  if (frame.hasAlpha) {
    source = frame.clone();
    for (final p in source) {
      p
        ..r = p.r * p.a / 255
        ..g = p.g * p.a / 255
        ..b = p.b * p.a / 255;
    }
  }
  final small = im.copyResize(
    source,
    width: w,
    height: h,
    interpolation: detail ? im.Interpolation.linear : im.Interpolation.average,
  );
  final keys = Int32List(w * h)..fillRange(0, w * h, -1);
  final hist = <int, int>{}, reps = <int, int>{};
  for (final p in small) {
    if (p.a < 128) continue;
    int channel(num x) => (x * 255 / p.a).round().clamp(0, 255);
    final rgb = (channel(p.r) << 16) | (channel(p.g) << 8) | channel(p.b),
        key = rgb & 0xf8f8f8;
    keys[p.y * w + p.x] = key;
    hist[key] = (hist[key] ?? 0) + 1;
    reps.putIfAbsent(key, () => rgb);
  }
  final p = Pattern(w, h, ct, []);
  if (hist.isEmpty) {
    p.threads.add(catalog.first);
    return p;
  }
  // Weighted farthest point sampling, snapped to actual floss at each step.
  final labs = catalog.map((t) => perceptual(t.rgb)).toList();
  final bins = hist.keys.toList(),
      tones = [for (final k in bins) perceptual(reps[k]!)],
      weights = [for (final k in bins) math.sqrt(hist[k]!)];
  final distances = List.filled(bins.length, double.infinity),
      chosen = List.filled(bins.length, 0);
  int focus = 0;
  for (int i = 1; i < bins.length; i++) {
    if (weights[i] > weights[focus]) focus = i;
  }
  final nearest = List.filled(bins.length, -1);
  int match(int i) {
    if (nearest[i] >= 0) return nearest[i];
    double best = double.infinity;
    for (int j = 0; j < labs.length; j++) {
      final d = delta(tones[i], labs[j]);
      if (d < best) {
        nearest[i] = j;
        best = d;
      }
    }
    return nearest[i];
  }

  final used = <int>{};
  for (int step = 0; step < maxColors && used.length < catalog.length; step++) {
    final index = match(focus);
    used.add(index);
    p.threads.add(catalog[index]);
    double score = 0;
    for (int j = 0; j < bins.length; j++) {
      final d = delta(tones[j], labs[index]);
      if (d < distances[j]) {
        distances[j] = d;
        chosen[j] = step + 1;
      }
      final v = distances[j] * weights[j];
      if (v > score) {
        if (used.contains(match(j))) {
          weights[j] = 0;
          continue;
        }
        score = v;
        focus = j;
      }
    }
    if (score == 0) break;
  }
  final table = {for (int i = 0; i < bins.length; i++) bins[i]: chosen[i]};
  for (int i = 0; i < keys.length; i++) {
    p.cells[i] = table[keys[i]] ?? 0;
  }
  if (smooth) {
    final input = Uint8List.fromList(p.cells);
    for (int i = w + 1; i < input.length - w - 1; i++) {
      if (i % w == 0 || i % w == w - 1 || input[i] == 0) continue;
      final a = input[i - 1],
          b = input[i + 1],
          c = input[i - w],
          d = input[i + w];
      if (a == input[i] || b == input[i] || c == input[i] || d == input[i]) {
        continue;
      }
      if (a != 0 && ((a == b && (a == c || a == d)) || (a == c && a == d))) {
        p.cells[i] = a;
      } else if (b != 0 && b == c && b == d) {
        p.cells[i] = b;
      }
    }
  }
  return p;
}
