import 'dart:math';

import 'package:flutter/material.dart';

import '../core/models.dart';

/// Colours and names for the 4 gift ranks.
class GiftRank {
  static const colors = [
    [Color(0xFF78909C), Color(0xFFCFD8DC)], // common
    [Color(0xFF1E88E5), Color(0xFF90CAF9)], // rare
    [Color(0xFF8E24AA), Color(0xFFE1BEE7)], // epic
    [Color(0xFFFF8F00), Color(0xFFFFE082)], // legendary
  ];
  static const names = {
    'ms': ['Biasa', 'Jarang', 'Epik', 'Lagenda'],
    'en': ['Common', 'Rare', 'Epic', 'Legendary'],
    'zh': ['普通', '稀有', '史诗', '传说'],
  };
  static String name(int i, String lang) => (names[lang] ?? names['en']!)[i];
  static Color dark(int i) => colors[i][0];
  static Color light(int i) => colors[i][1];
}

/// The gift's picture (emoji or drawing), sized to [size].
class GiftIcon extends StatelessWidget {
  const GiftIcon(this.gift, {super.key, required this.size, this.silhouette = false});
  final Gift gift;
  final double size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    Widget w = gift.image != null
        ? Image.asset('assets/${gift.image}', width: size, height: size, fit: BoxFit.contain)
        : SizedBox(
            width: size,
            height: size,
            child: FittedBox(child: Text(gift.emoji ?? '🎁', style: const TextStyle(fontSize: 100, height: 1.15))),
          );
    if (silhouette) {
      w = ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF263238), BlendMode.srcIn), child: w);
      w = Opacity(opacity: 0.35, child: w);
    }
    return w;
  }
}

/// Rotating light rays behind a reward.
class GloryRays extends StatefulWidget {
  const GloryRays({super.key, required this.color, this.rays = 14});
  final Color color;
  final int rays;
  @override
  State<GloryRays> createState() => _GloryRaysState();
}

class _GloryRaysState extends State<GloryRays> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => CustomPaint(painter: _RaysPainter(_c.value * 2 * pi, widget.color, widget.rays)),
  );
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.angle, this.color, this.rays);
  final double angle;
  final Color color;
  final int rays;
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.longestSide;
    final p = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: ctr, radius: s.shortestSide * 0.7));
    for (var i = 0; i < rays; i++) {
      final a = angle + i * 2 * pi / rays;
      final path = Path()
        ..moveTo(ctr.dx, ctr.dy)
        ..lineTo(ctr.dx + cos(a - 0.09) * r, ctr.dy + sin(a - 0.09) * r)
        ..lineTo(ctr.dx + cos(a + 0.09) * r, ctr.dy + sin(a + 0.09) * r)
        ..close();
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter o) => o.angle != angle;
}

/// Twinkling stars for the dark "treasure" backgrounds.
class Sparkles extends StatefulWidget {
  const Sparkles({super.key, this.count = 40});
  final int count;
  @override
  State<Sparkles> createState() => _SparklesState();
}

class _SparklesState extends State<Sparkles> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  late final List<List<double>> pts = () {
    final r = Random(7);
    return [
      for (var i = 0; i < widget.count; i++) [r.nextDouble(), r.nextDouble(), r.nextDouble(), 1 + r.nextDouble() * 2.5],
    ];
  }();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(painter: _SparklePainter(pts, _c.value)),
    ),
  );
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.pts, this.t);
  final List<List<double>> pts;
  final double t;
  @override
  void paint(Canvas c, Size s) {
    for (final p in pts) {
      final a = (sin((t + p[2]) * 2 * pi) + 1) / 2;
      final o = Offset(p[0] * s.width, p[1] * s.height);
      final r = p[3] * (0.6 + a);
      final paint = Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.6 * a);
      c.drawCircle(o, r * 0.5, paint);
      c.drawLine(o - Offset(r * 2, 0), o + Offset(r * 2, 0), paint..strokeWidth = 1.2);
      c.drawLine(o - Offset(0, r * 2), o + Offset(0, r * 2), paint);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter o) => o.t != t;
}

/// Raef wearing and holding his collected gifts. Sized by [height].
/// A gift's `wear` gives its centre (x, y as fractions of Raef's picture),
/// box size `w` (fraction of his width) and turn `r`. `back` draws it behind
/// him, `flip` mirrors it, `strap` adds a neck strap, and `busy`/`alt` move it
/// somewhere else when the named gift is also worn (one hand, two things).
/// `layers` are pictures drawn to fit Raef's body exactly (the cap shaped to
/// his head, the cape behind him): each has `img`, `fit` [left, top, width,
/// height] as fractions of his picture, and `back` to draw it behind him.
/// `hides` lists worn gifts this one replaces (the crown hides the cap).
class RaefDressed extends StatelessWidget {
  const RaefDressed({super.key, required this.height, required this.worn});
  final double height;
  final List<Gift> worn;

  static const aspect = 433 / 1100;

  /// The worn gift under [p] (in Raef's own box, sized by [height]); the
  /// smallest one wins, so the sunglasses beat the cape behind them.
  static Gift? wornAt(Offset p, double height, List<Gift> allWorn) {
    final worn = shown(allWorn);
    final h = height;
    final w = h * aspect;
    final ids = worn.map((g) => g.id).toSet();
    Gift? best;
    var bestArea = double.infinity;
    for (final g in worn) {
      final m = g.wear;
      if (m == null) continue;
      Rect? r;
      final layers = _layersOf(g, ids);
      if (layers != null) {
        for (final l in layers) {
          final f = ((l as Map)['fit'] as List).map((e) => (e as num).toDouble()).toList();
          final lr = Rect.fromLTWH(f[0] * w, f[1] * h, f[2] * w, f[3] * h);
          r = r == null ? lr : r.expandToInclude(lr);
        }
      } else if (m['x'] != null) {
        final sp = (m['busy'] != null && ids.contains(m['busy']) && m['alt'] is Map)
            ? (m['alt'] as Map).cast<String, dynamic>()
            : m;
        final size = w * (sp['w'] as num).toDouble();
        r = Rect.fromCenter(
          center: Offset((sp['x'] as num).toDouble() * w, (sp['y'] as num).toDouble() * h),
          width: size,
          height: size,
        );
      }
      if (r == null) continue;
      // small things get a little extra room for small fingers
      final hit = r.inflate(min(r.shortestSide * 0.25, w * 0.06));
      final area = r.width * r.height;
      if (hit.contains(p) && area < bestArea) {
        best = g;
        bestArea = area;
      }
    }
    return best;
  }

  /// Worn gifts minus the ones another worn gift `hides` (the crown takes the cap's place).
  static List<Gift> shown(List<Gift> worn) {
    final hidden = {for (final g in worn) ...((g.wear?['hides'] as List?) ?? const []).cast<String>()};
    return hidden.isEmpty ? worn : worn.where((g) => !hidden.contains(g.id)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final worn = shown(this.worn);
    final h = height;
    final w = h * aspect;
    final ids = worn.map((g) => g.id).toSet();
    Map<String, dynamic> spot(Gift g) {
      final m = g.wear!;
      if (m['busy'] != null && ids.contains(m['busy']) && m['alt'] is Map) {
        return (m['alt'] as Map).cast<String, dynamic>();
      }
      return m;
    }

    final items = worn.where((g) => g.wear != null && g.wear!['x'] != null).toList();
    Widget at(double x, double y, double size, double rot, bool flip, Widget child) => Positioned(
      left: x * w - size / 2,
      top: y * h - size / 2,
      width: size,
      height: size,
      child: Transform.rotate(
        angle: rot,
        child: flip ? Transform.flip(flipX: true, child: child) : child,
      ),
    );
    Widget item(Gift g) {
      final m = spot(g);
      final size = w * (m['w'] as num).toDouble();
      return at(
        (m['x'] as num).toDouble(),
        (m['y'] as num).toDouble(),
        size,
        (m['r'] as num? ?? 0).toDouble(),
        g.wear!['flip'] == true,
        GiftIcon(g, size: size),
      );
    }

    final layers = <(Map<String, dynamic>, bool)>[
      for (final g in worn)
        for (final l in (_layersOf(g, ids) ?? const [])) ((l as Map).cast<String, dynamic>(), l['back'] == true),
    ];
    Widget layer(Map<String, dynamic> l) {
      final f = (l['fit'] as List).map((e) => (e as num).toDouble()).toList();
      return Positioned(
        left: f[0] * w,
        top: f[1] * h,
        width: f[2] * w,
        height: f[3] * h,
        child: Image.asset('assets/${l['img']}', fit: BoxFit.fill),
      );
    }

    final strap = items.where((g) => g.wear!['strap'] == true).firstOrNull;
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final l in layers.where((l) => l.$2)) layer(l.$1),
          for (final g in items.where((g) => g.wear!['back'] == true)) item(g),
          Positioned.fill(child: Image.asset('assets/images/raef_full.png', fit: BoxFit.contain)),
          if (strap != null)
            Positioned.fill(
              child: CustomPaint(
                painter: _StrapPainter(
                  Offset((strap.wear!['x'] as num).toDouble(), (strap.wear!['y'] as num).toDouble()),
                ),
              ),
            ),
          // small worn items first, so hand-held pictures (trophy, flashlight) cover the wrist
          for (final g in items.where((g) => g.wear!['back'] != true)) item(g),
          for (final l in layers.where((l) => !l.$2)) layer(l.$1),
        ],
      ),
    );
  }
}

/// The gift's fitted pictures; `altLayers` when the gift named in `busy` is
/// also worn (e.g. the flashlight moves to his bag strap when he holds the trophy).
List? _layersOf(Gift g, Set<String> ids) {
  final w = g.wear;
  if (w == null) return null;
  if (w['busy'] != null && ids.contains(w['busy']) && w['altLayers'] is List) return w['altLayers'] as List;
  return w['layers'] as List?;
}

/// A dark strap from Raef's neck down to the binoculars.
class _StrapPainter extends CustomPainter {
  _StrapPainter(this.to);
  final Offset to;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = const Color(0xFF263238)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.02
      ..strokeCap = StrokeCap.round;
    final end = Offset(to.dx * s.width, (to.dy - 0.03) * s.height);
    c.drawPath(
      Path()
        ..moveTo(s.width * 0.45, s.height * 0.325)
        ..quadraticBezierTo(s.width * 0.45, s.height * 0.44, end.dx - s.width * 0.1, end.dy),
      p,
    );
    c.drawPath(
      Path()
        ..moveTo(s.width * 0.61, s.height * 0.325)
        ..quadraticBezierTo(s.width * 0.62, s.height * 0.44, end.dx + s.width * 0.1, end.dy),
      p,
    );
  }

  @override
  bool shouldRepaint(_StrapPainter o) => o.to != to;
}
