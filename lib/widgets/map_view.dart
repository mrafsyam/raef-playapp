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

  String? hitTest(Offset p, double markerR) {
    // Markers first: they are small and easy to miss.
    for (final id in markers) {
      final b = data.bounds[id];
      if (b != null && (b.center - p).distance <= markerR * 1.3) return id;
    }
    final ids = data.regions.keys.toList().reversed;
    for (final id in ids) {
      if (data.bounds[id]!.inflate(2).contains(p) && data.regions[id]!.contains(p)) return id;
    }
    // Forgiving: nearest region within a small distance.
    String? best;
    var bestD = 18.0;
    for (final id in ids) {
      final b = data.bounds[id]!;
      final dx = (p.dx < b.left) ? b.left - p.dx : (p.dx > b.right ? p.dx - b.right : 0.0);
      final dy = (p.dy < b.top) ? b.top - p.dy : (p.dy > b.bottom ? p.dy - b.bottom : 0.0);
      final d = dx + dy;
      if (d < bestD) {
        bestD = d;
        best = id;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: data.width / data.height,
      child: LayoutBuilder(
        builder: (context, c) {
          final scale = c.maxWidth / data.width;
          final markerR = max(markerRadius, 13 / scale);
          return GestureDetector(
            onTapUp: onTapRegion == null
                ? null
                : (d) {
                    final id = hitTest(d.localPosition / scale, markerR);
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
