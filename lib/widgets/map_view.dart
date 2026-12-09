import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A tappable map made of named regions (states, continents...).
/// Map files are produced by tools/maps.py from GeoJSON.
class MapData {
  MapData(this.width, this.height, this.regions);
  final double width;
  final double height;
  final Map<String, Path> regions;
  final Map<String, Rect> bounds = {};

  static final Map<String, MapData> _cache = {};

  static Future<MapData> load(String asset) async {
    if (_cache.containsKey(asset)) return _cache[asset]!;
    final j = jsonDecode(await rootBundle.loadString('assets/$asset')) as Map<String, dynamic>;
    final regions = <String, Path>{};
    for (final r in (j['regions'] as List)) {
      final m = r as Map;
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final poly in (m['polys'] as List)) {
        final pts = (poly as List).cast<num>();
        if (pts.length < 6) continue;
        path.moveTo(pts[0].toDouble(), pts[1].toDouble());
        for (var i = 2; i + 1 < pts.length; i += 2) {
          path.lineTo(pts[i].toDouble(), pts[i + 1].toDouble());
        }
        path.close();
      }
      regions[m['id'] as String] = path;
    }
    final d = MapData((j['w'] as num).toDouble(), (j['h'] as num).toDouble(), regions);
    for (final e in regions.entries) {
      d.bounds[e.key] = e.value.getBounds();
    }
    _cache[asset] = d;
    return d;
  }
}

class RegionMap extends StatelessWidget {
  const RegionMap({
    super.key,
    required this.data,
    required this.fills,
    this.onTapRegion,
    this.markers = const [],
    this.markerRadius = 16,
  });
  final MapData data;
  final Map<String, Color> fills;
  final void Function(String id)? onTapRegion;
  final List<String> markers; // small regions get a round tap target
  final double markerRadius; // in map units

  /// [p] is in map units, [px] is one screen pixel in map units.
  String? hitTest(Offset p, double markerR, double px) {
    // Markers first: they are small and easy to miss.
    for (final id in markers) {
      final b = data.bounds[id];
      if (b != null && (b.center - p).distance <= markerR * 1.6) return id;
    }
    final ids = data.regions.keys.toList().reversed.toList();
    String? at(Offset q) {
      for (final id in ids) {
        if (data.bounds[id]!.inflate(1).contains(q) && data.regions[id]!.contains(q)) return id;
      }
      return null;
    }

    final direct = at(p);
    if (direct != null) return direct;
    // Forgiving for small fingers: look in growing rings around the tap
    // (up to ~30 screen pixels) and take the closest land.
    for (var r = 4.0; r <= 30; r += 4) {
      for (var k = 0; k < 16; k++) {
        final a = k * pi / 8;
        final id = at(p + Offset(cos(a), sin(a)) * r * px);
        if (id != null) return id;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: data.width / data.height,
      child: LayoutBuilder(
        builder: (context, c) {
          final scale = c.maxWidth / data.width;
          final markerR = max(markerRadius, 16 / scale);
          return GestureDetector(
            onTapUp: onTapRegion == null
                ? null
                : (d) {
                    final id = hitTest(d.localPosition / scale, markerR, 1 / scale);
                    if (id != null) onTapRegion!(id);
                  },
            child: CustomPaint(
              size: Size(c.maxWidth, c.maxHeight),
              painter: _MapPainter(data, fills, scale, markers, markerR),
            ),
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.d, this.fills, this.scale, this.markers, this.markerRadius);
  final MapData d;
  final Map<String, Color> fills;
  final double scale;
  final List<String> markers;
  final double markerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    final shadow = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final p in d.regions.values) {
      canvas.drawPath(p.shift(const Offset(2, 3)), shadow);
    }
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 / scale.clamp(0.3, 3) + 0.6
      ..strokeJoin = StrokeJoin.round;
    final edge = Paint()
      ..color = const Color(0x40000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke.strokeWidth + 1.4 / scale.clamp(0.3, 3)
      ..strokeJoin = StrokeJoin.round;
    for (final p in d.regions.values) {
      canvas.drawPath(p, edge);
    }
    for (final e in d.regions.entries) {
      canvas.drawPath(e.value, Paint()..color = fills[e.key] ?? const Color(0xFFDDDDDD));
      canvas.drawPath(e.value, stroke);
    }
    for (final id in markers) {
      final b = d.bounds[id];
      if (b == null) continue;
      final c = b.center;
      canvas.drawCircle(c, markerRadius, Paint()..color = Colors.white);
      canvas.drawCircle(c, markerRadius * 0.78, Paint()..color = fills[id] ?? const Color(0xFFDDDDDD));
      canvas.drawCircle(
        c,
        markerRadius * 0.78,
        Paint()
          ..color = const Color(0x55000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}
