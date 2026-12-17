import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/theme.dart';

/// Shrinks a little when pressed, plays a tap sound.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, this.onTap, this.onLongPress, this.sound = true});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool sound;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onLongPress: widget.onLongPress,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.sound) Sound.I.play(Sfx.tap);
              widget.onTap!();
            },
      child: AnimatedScale(scale: _down ? 0.92 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
    );
  }
}

/// A big round icon button used in top bars. Always the same look and place.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    this.onTap,
    this.color = Colors.white,
    this.iconColor = Palette.ink,
    this.size,
    this.onLongPress,
    this.child,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color color;
  final Color iconColor;
  final double? size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final s = size ?? 60 * uiScale(context).clamp(1.0, 1.4);
    return Bouncy(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: child ?? Icon(icon, color: iconColor, size: s * 0.55),
      ),
    );
  }
}

/// Shakes its child when [trigger] changes.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});
  final int trigger;
  final Widget child;
  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void didUpdateWidget(covariant Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) =>
          Transform.translate(offset: Offset(sin(_c.value * pi * 6) * 12 * (1 - _c.value), 0), child: child),
      child: widget.child,
    );
  }
}

/// Draws simple shapes for the colours & shapes games.
class ShapePainter extends CustomPainter {
  ShapePainter(this.shape, this.color);
  final String shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final border = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.04;
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h / 2);
    final r = size.shortestSide * 0.45;
    Path path;
    switch (shape) {
      case 'square':
        path = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.7),
              Radius.circular(r * 0.08),
            ),
          );
      case 'rectangle':
        path = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: c, width: r * 2, height: r * 1.2),
              Radius.circular(r * 0.08),
            ),
          );
      case 'triangle':
        path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.95, c.dy + r * 0.75)
          ..lineTo(c.dx - r * 0.95, c.dy + r * 0.75)
          ..close();
      case 'oval':
        path = Path()..addOval(Rect.fromCenter(center: c, width: r * 2, height: r * 1.3));
      case 'diamond':
        path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.75, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 0.75, c.dy)
          ..close();
      case 'star':
        path = Path();
        for (var i = 0; i < 10; i++) {
          final rr = i.isEven ? r : r * 0.45;
          final a = -pi / 2 + i * pi / 5;
          final o = Offset(c.dx + rr * cos(a), c.dy + rr * sin(a) + r * 0.08);
          i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        }
        path.close();
      case 'heart':
        path = Path()
          ..moveTo(c.dx, c.dy + r * 0.85)
          ..cubicTo(c.dx - r * 1.4, c.dy - r * 0.1, c.dx - r * 0.6, c.dy - r * 1.1, c.dx, c.dy - r * 0.45)
          ..cubicTo(c.dx + r * 0.6, c.dy - r * 1.1, c.dx + r * 1.4, c.dy - r * 0.1, c.dx, c.dy + r * 0.85)
          ..close();
      default:
        path = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    }
    canvas.drawPath(path, p);
    canvas.drawPath(path, border);
  }

  @override
  bool shouldRepaint(covariant ShapePainter old) => old.shape != shape || old.color != color;
}

/// Renders a [Visual] (emoji, text, picture, flag, colour, shape, counted items).
class VisualView extends StatelessWidget {
  const VisualView(this.v, {super.key, this.textColor = Palette.ink, this.onListen});
  final Visual v;
  final Color textColor;
  final VoidCallback? onListen;

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final sub = resolveText(v.sub, lang);
    Widget main = _main(context, lang);
    if (sub.isNotEmpty) {
      main = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(flex: 5, child: main),
          Flexible(
            flex: 2,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(sub, style: txt(40, color: textColor)),
              ),
            ),
          ),
        ],
      );
    }
    return main;
  }

  Widget _main(BuildContext context, String lang) {
    if (v.listen) {
      return FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(color: Palette.orange, shape: BoxShape.circle),
            child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 80),
          ),
        ),
      );
    }
    if (v.image != null) {
      final flag = v.image!.startsWith('flags/');
      final img = Image.asset('assets/${v.image}', fit: BoxFit.contain);
      // Flags get a thin frame and a shadow so white or pale flags never melt
      // into a light card.
      return _Fill(
        pad: flag ? 0.08 : 0.04,
        child: flag
            ? FittedBox(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0x55000000), width: 1.5),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
                  ),
                  child: ClipRRect(borderRadius: BorderRadius.circular(5), child: img),
                ),
              )
            : ClipRRect(borderRadius: BorderRadius.circular(10), child: img),
      );
    }
    if (v.svg != null) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black12, width: 1),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 4, offset: Offset(0, 2))],
          ),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: SvgPicture.asset('assets/${v.svg}', fit: BoxFit.cover),
          ),
        ),
      );
    }
    if (v.shape != null) {
      return AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: ShapePainter(v.shape!, hex(v.color, Palette.blue))),
      );
    }
    if (v.color != null) {
      return AspectRatio(
        aspectRatio: 1,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Container(
            decoration: BoxDecoration(
              color: hex(v.color),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26, width: 3),
            ),
          ),
        ),
      );
    }
    if (v.money != null) return MoneyView(v.money!, crossed: v.crossed);
    if (v.clock != null) {
      return AspectRatio(
        aspectRatio: 1,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: CustomPaint(painter: ClockPainter(v.clock!)),
        ),
      );
    }
    if (v.emoji != null && v.count != null) {
      final n = v.count!;
      final perRow = n <= 3 ? n : (n <= 4 ? 2 : (n <= 6 ? 3 : (n <= 8 ? 4 : 5)));
      final rows = (n / perRow).ceil();
      return _Fill(
        pad: 0.05,
        child: FittedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < rows; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = r * perRow; i < min(n, (r + 1) * perRow); i++)
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(v.emoji!, style: _emojiStyle(60)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      );
    }
    final text = resolveText(v.text, lang);
    if (v.emoji != null && text.isNotEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            flex: 3,
            child: _Fill(
              pad: 0.04,
              child: FittedBox(child: Text(v.emoji!, style: _emojiStyle(90))),
            ),
          ),
          Flexible(
            flex: 2,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(text, style: txt(60, color: textColor)),
              ),
            ),
          ),
        ],
      );
    }
    if (v.emoji != null) {
      return _Fill(
        pad: 0.1,
        child: FittedBox(child: Text(v.emoji!, style: _emojiStyle(100))),
      );
    }
    Widget fitted(String t) => FittedBox(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          t,
          textAlign: TextAlign.center,
          style: txt(80, color: textColor, height: 1.1),
        ),
      ),
    );
    // Long phrases on narrow cards go on two lines so the letters stay big.
    if (text.length >= 12 && text.contains(' ') && !text.contains('\n')) {
      return LayoutBuilder(
        builder: (context, c) {
          if (!c.hasBoundedWidth || !c.hasBoundedHeight || c.maxWidth / c.maxHeight > 3.2) return fitted(text);
          return fitted(_twoLines(text));
        },
      );
    }
    return fitted(text);
  }
}

/// Splits [t] at the space closest to its middle.
String _twoLines(String t) {
  var best = -1;
  for (var i = 0; i < t.length; i++) {
    if (t[i] == ' ' && (best < 0 || (i - t.length / 2).abs() < (best - t.length / 2).abs())) best = i;
  }
  return best < 0 ? t : '${t.substring(0, best)}\n${t.substring(best + 1)}';
}

/// Emoji with a soft shadow, so pale pictures (plate, milk, web) still stand
/// out on cream and pastel cards.
TextStyle _emojiStyle(double size) => TextStyle(
  fontSize: size,
  height: 1.15,
  shadows: [
    Shadow(color: const Color(0x40000000), blurRadius: size * 0.02, offset: Offset(0, size * 0.01)),
    Shadow(color: const Color(0x26000000), blurRadius: size * 0.08, offset: Offset(0, size * 0.04)),
  ],
);

/// Makes a picture fill the space it is given (minus [pad] of the shortest
/// side). Without it a FittedBox inside a Center stays at its natural size,
/// which made pictures small on big cards and tablets.
class _Fill extends StatelessWidget {
  const _Fill({required this.child, this.pad = 0.06});
  final Widget child;
  final double pad;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedWidth || !c.hasBoundedHeight) return child;
        final p = min(c.maxWidth, c.maxHeight) * pad;
        return SizedBox(
          width: c.maxWidth,
          height: c.maxHeight,
          child: Padding(padding: EdgeInsets.all(p), child: child),
        );
      },
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 22, this.max = 3});
  final int stars;
  final double size;
  final int max;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Icon(
            Icons.star_rounded,
            size: size,
            color: i < stars ? Palette.yellow : Colors.black.withValues(alpha: 0.15),
          ),
      ],
    );
  }
}

/// Soft sky with clouds and hills, used behind every screen.
class SkyBackground extends StatelessWidget {
  const SkyBackground({super.key, required this.child, this.top = Palette.skyTop, this.bottom = Palette.sky});
  final Widget child;
  final Color top;
  final Color bottom;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _CloudsPainter())),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _CloudsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.55);
    void cloud(double x, double y, double s) {
      canvas.drawCircle(Offset(x, y), 22 * s, p);
      canvas.drawCircle(Offset(x + 24 * s, y - 10 * s), 28 * s, p);
      canvas.drawCircle(Offset(x + 52 * s, y), 22 * s, p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 10 * s, y, 74 * s, 20 * s), Radius.circular(10 * s)),
        p,
      );
    }

    // Clouds stay below the top bar (about the first 80 points) so they never
    // sit behind a title, a progress bar or a button.
    final top = max(96.0, size.height * 0.3);
    cloud(size.width * 0.3, top, 0.9);
    cloud(size.width * 0.66, top - 14, 0.75);
    cloud(size.width * 0.88, top + size.height * 0.22, 0.6);
    final hill = Paint()..color = Palette.grass.withValues(alpha: 0.75);
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.84, size.width * 0.5, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.96, size.width, size.height * 0.88)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, hill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Falling confetti, played once.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..forward();
  final _rnd = Random();
  late final List<List<double>> _bits = List.generate(
    90,
    (_) => [
      _rnd.nextDouble(),
      _rnd.nextDouble() * 0.6,
      0.5 + _rnd.nextDouble(),
      _rnd.nextDouble() * 6,
      _rnd.nextInt(6).toDouble(),
    ],
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Phone set to "remove animations": no falling confetti.
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_bits, _c.value), size: Size.infinite),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<List<double>> bits;
  final double t;
  static const colors = [Palette.red, Palette.yellow, Palette.blue, Palette.green, Palette.pink, Palette.purple];
  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bits) {
      final tt = (t - b[1] * 0.5).clamp(0.0, 1.0);
      if (tt <= 0) continue;
      final y = -20 + tt * b[2] * (size.height + 40) * 1.3;
      final x = b[0] * size.width + sin(tt * 10 + b[3]) * 20;
      final p = Paint()..color = colors[b[4].toInt()].withValues(alpha: (1 - tt).clamp(0.0, 1.0) * 0.95 + 0.05);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tt * 12 + b[3]);
      canvas.drawRect(const Rect.fromLTWH(-5, -3, 10, 6), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

/// Language switch: three big chips.
class LangSwitch extends StatelessWidget {
  const LangSwitch({super.key});
  static const langs = [('ms', 'BM'), ('en', 'EN'), ('zh', '中文')];
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final s = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(40)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (code, label) in langs)
            Bouncy(
              onTap: () => st.setLang(code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 8 * s),
                decoration: BoxDecoration(
                  color: st.lang == code ? Palette.orange : Colors.transparent,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(label, style: txt(18 * s, color: st.lang == code ? Colors.white : Palette.ink)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Coins and notes drawn as simple pictures (no real banknote artwork).
/// Pieces: s10, s20, s50 (sen coins), RM1, RM5, RM10 (notes).
class MoneyView extends StatelessWidget {
  const MoneyView(this.pieces, {super.key, this.crossed = 0});
  final List<String> pieces;
  final int crossed;

  @override
  Widget build(BuildContext context) {
    final n = pieces.length;
    final notes = pieces.any((p) => p.startsWith('RM'));
    final perRow = notes ? (n <= 3 ? n : (n <= 6 ? 3 : (n <= 8 ? 4 : 5))) : (n <= 4 ? n : 3);
    final rows = (n / perRow).ceil();
    return FittedBox(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < rows; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = r * perRow; i < min(n, (r + 1) * perRow); i++)
                    Padding(
                      padding: const EdgeInsets.all(5),
                      child: SizedBox(
                        width: pieces[i].startsWith('RM') ? 150 : 96,
                        height: pieces[i].startsWith('RM') ? 76 : 96,
                        child: CustomPaint(painter: _MoneyPainter(pieces[i], i >= n - crossed)),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MoneyPainter extends CustomPainter {
  _MoneyPainter(this.kind, this.cross);
  final String kind;
  final bool cross;

  static const _noteColors = {'RM1': Color(0xFF5C8FD6), 'RM5': Color(0xFF59B36B), 'RM10': Color(0xFFE0605A)};

  void _label(Canvas c, Offset center, String text, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: txt(size, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    if (kind.startsWith('RM')) {
      final col = _noteColors[kind] ?? const Color(0xFF8D6E63);
      final rr = RRect.fromRectAndRadius(r.deflate(2), const Radius.circular(10));
      c.drawRRect(rr, Paint()..color = col);
      c.drawRRect(
        RRect.fromRectAndRadius(r.deflate(9), const Radius.circular(6)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      // Hibiscus-style dot pattern on the left, value on the right.
      final fc = Offset(s.width * 0.25, s.height / 2);
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5;
        c.drawCircle(fc + Offset(cos(a), sin(a)) * 9, 7, Paint()..color = Colors.white.withValues(alpha: 0.75));
      }
      c.drawCircle(fc, 5, Paint()..color = const Color(0xFFFFD54F));
      _label(c, Offset(s.width * 0.64, s.height / 2), kind, s.height * 0.36, Colors.white);
    } else {
      final v = kind.substring(1);
      final gold = v == '50';
      final center = r.center;
      final rad = s.shortestSide / 2 - 2;
      c.drawCircle(center, rad, Paint()..color = gold ? const Color(0xFFE6B94C) : const Color(0xFFC9CED6));
      c.drawCircle(
        center,
        rad * 0.84,
        Paint()
          ..color = gold ? const Color(0xFFB8892A) : const Color(0xFF8D96A3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      _label(c, center - Offset(0, rad * 0.16), v, rad * 0.78, const Color(0xFF3B3B3B));
      _label(c, center + Offset(0, rad * 0.45), 'sen', rad * 0.34, const Color(0xFF3B3B3B));
    }
    if (cross) {
      final p = Paint()
        ..color = const Color(0xFFD32F2F)
        ..strokeWidth = s.shortestSide * 0.1
        ..strokeCap = StrokeCap.round;
      c.drawLine(r.topLeft + const Offset(6, 6), r.bottomRight - const Offset(6, 6), p);
      c.drawLine(r.topRight + const Offset(-6, 6), r.bottomLeft + const Offset(6, -6), p);
    }
  }

  @override
  bool shouldRepaint(_MoneyPainter o) => o.kind != kind || o.cross != cross;
}

/// Analogue clock face showing [hour] o'clock.
class ClockPainter extends CustomPainter {
  ClockPainter(this.hour);
  final int hour;

  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 3;
    c.drawCircle(ctr, r, Paint()..color = Colors.white);
    c.drawCircle(
      ctr,
      r,
      Paint()
        ..color = const Color(0xFF3B2A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06,
    );
    for (var h = 1; h <= 12; h++) {
      final a = h * pi / 6 - pi / 2;
      final tp = TextPainter(
        text: TextSpan(text: '$h', style: txt(r * 0.2)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, ctr + Offset(cos(a), sin(a)) * r * 0.78 - Offset(tp.width / 2, tp.height / 2));
    }
    final hand = Paint()
      ..color = const Color(0xFF3B2A1A)
      ..strokeCap = StrokeCap.round;
    // minute hand at 12
    c.drawLine(ctr, ctr + Offset(0, -r * 0.62), hand..strokeWidth = r * 0.05);
    // hour hand
    final a = (hour % 12) * pi / 6 - pi / 2;
    c.drawLine(
      ctr,
      ctr + Offset(cos(a), sin(a)) * r * 0.42,
      hand
        ..color = Palette.red
        ..strokeWidth = r * 0.08,
    );
    c.drawCircle(ctr, r * 0.06, Paint()..color = const Color(0xFF3B2A1A));
  }

  @override
  bool shouldRepaint(ClockPainter o) => o.hour != hour;
}

/// Shrinks its child to fit the space instead of scrolling, so a win screen's
/// buttons never end up below the bottom edge on a phone on its side.
class FitBox extends StatelessWidget {
  const FitBox({super.key, this.padding = EdgeInsets.zero, required this.child});
  final EdgeInsetsGeometry padding;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

/// How many are done, as pictures a pre-reader can count: a filled dot for each
/// one done, an empty dot for each one left. More than 12 becomes a short bar.
class DoneDots extends StatelessWidget {
  const DoneDots({super.key, required this.done, required this.total, this.size = 14, this.onDark = false});
  final int done;
  final int total;
  final double size;
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final fill = onDark ? Colors.white : Palette.green;
    final empty = onDark ? Colors.white.withValues(alpha: 0.35) : Colors.white;
    final edge = onDark ? Colors.white : Palette.green.withValues(alpha: 0.6);
    if (total <= 0) return const SizedBox.shrink();
    if (total > 12) {
      return Container(
        width: size * 9,
        height: size,
        decoration: BoxDecoration(
          color: empty,
          borderRadius: BorderRadius.circular(size),
          border: Border.all(color: edge, width: 1.5),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: (done / total).clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(size)),
          ),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Container(
            width: size,
            height: size,
            margin: EdgeInsets.symmetric(horizontal: size * 0.14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < done ? fill : empty,
              border: Border.all(color: edge, width: 1.5),
            ),
          ),
      ],
    );
  }
}
