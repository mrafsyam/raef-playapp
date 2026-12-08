import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'gift_screens.dart';
import '../widgets/raef.dart';
import 'backpack_screen.dart';
import 'settings_screen.dart';
import 'stop_screen.dart';

/// Home: Raef's adventure map. Each stop is a place; stars unlock the next one.
class AdventureScreen extends StatefulWidget {
  const AdventureScreen({super.key});
  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen> {
  final Map<String, int> shakes = {};
  bool _greeted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_greeted) {
      _greeted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final lang = AppScope.read(context).lang;
        Sound.I.startMusic();
        Sound.I.say([Speech(tr('mapHello', lang), lang)]);
      });
    }
  }

  void _open(Stop s) {
    final st = AppScope.read(context);
    if (!st.isUnlocked(s)) {
      setState(() => shakes[s.id] = (shakes[s.id] ?? 0) + 1);
      Sound.I.play(Sfx.wrong);
      final need = s.unlockStars - st.totalStars;
      Sound.I.say([
        Speech(tr('locked', st.lang, args: {'n': '$need'}), st.lang),
      ]);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StopScreen(stop: s)));
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final stops = st.adventure.stops;
    // Raef stands at the furthest unlocked place.
    var current = 0;
    for (var i = 0; i < stops.length; i++) {
      if (st.isUnlocked(stops[i])) current = i;
    }
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12 * sc, 10 * sc, 12 * sc, 4 * sc),
                child: Row(
                  children: [
                    _StarCounter(stars: st.totalStars),
                    SizedBox(width: 8 * sc),
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(child: LangSwitch()),
                      ),
                    ),
                    SizedBox(width: 8 * sc),
                    _GiftButton(
                      pending: st.giftsPending,
                      size: 52 * sc.clamp(1.0, 1.3),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => st.giftsPending > 0 ? const GiftPickScreen() : const CollectionScreen(),
                        ),
                      ),
                    ),
                    SizedBox(width: 8 * sc),
                    RoundButton(
                      icon: st.music ? Icons.music_note_rounded : Icons.music_off_rounded,
                      onTap: () => st.setMusic(!st.music),
                      size: 52 * sc.clamp(1.0, 1.3),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final horizontal = c.maxWidth > c.maxHeight * 1.1;
                    final ns = horizontal ? (c.maxHeight / 430).clamp(0.8, 1.5) : sc;
                    final n = stops.length;
                    late final double w, h;
                    late final List<Offset> positions;
                    if (horizontal) {
                      final stepW = 210.0 * ns;
                      w = max(c.maxWidth, stepW * n + 40 * ns);
                      h = c.maxHeight;
                      final x0 = (w - stepW * n) / 2;
                      positions = [
                        for (var i = 0; i < n; i++) Offset(x0 + stepW * i + stepW / 2, h * (i.isEven ? 0.62 : 0.34)),
                      ];
                    } else {
                      w = min(c.maxWidth, 720.0 * sc);
                      final stepH = 150.0 * sc;
                      h = stepH * n + 60 * sc;
                      positions = [
                        for (var i = 0; i < n; i++)
                          Offset(w * (i.isEven ? 0.3 : 0.7), 40 * sc + stepH * (n - 1 - i) + stepH / 2),
                      ];
                    }
                    final raefOffset = horizontal
                        ? Offset(-28 * ns, -205 * ns)
                        : Offset((current.isEven ? 62 : -118) * sc, -105 * sc);
                    final map = SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(child: CustomPaint(painter: _PathPainter(positions))),
                          for (var i = 0; i < n; i++)
                            Positioned(
                              left: positions[i].dx - 70 * ns,
                              top: positions[i].dy - 62 * ns,
                              width: 140 * ns,
                              child: Shake(
                                trigger: shakes[stops[i].id] ?? 0,
                                child: _StopNode(
                                  stop: stops[i],
                                  unlocked: st.isUnlocked(stops[i]),
                                  scale: ns,
                                  onTap: () => _open(stops[i]),
                                ),
                              ),
                            ),
                          Positioned(
                            left: positions[current].dx + raefOffset.dx,
                            top: positions[current].dy + raefOffset.dy,
                            child: IgnorePointer(child: RaefFigure(height: 130 * ns)),
                          ),
                        ],
                      ),
                    );
                    return horizontal
                        ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: map)
                        : SingleChildScrollView(reverse: true, child: Center(child: map));
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(12 * sc, 0, 12 * sc, 10 * sc),
                child: Row(
                  children: [
                    RoundButton(
                      icon: Icons.backpack_rounded,
                      color: Palette.green,
                      iconColor: Colors.white,
                      size: 72 * sc.clamp(1.0, 1.3),
                      child: Center(
                        child: Text('🎒', style: TextStyle(fontSize: 38 * sc.clamp(1.0, 1.3))),
                      ),
                      onTap: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackpackScreen())),
                    ),
                    SizedBox(width: 12 * sc),
                    const Expanded(
                      child: Align(alignment: Alignment.centerRight, child: ParentGateButton()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarCounter extends StatelessWidget {
  const _StarCounter({required this.stars});
  final int stars;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: Palette.yellow, size: 34 * sc),
          SizedBox(width: 4 * sc),
          Text('$stars', style: txt(26 * sc)),
        ],
      ),
    );
  }
}

class _StopNode extends StatelessWidget {
  const _StopNode({required this.stop, required this.unlocked, required this.onTap, required this.scale});
  final double scale;
  final Stop stop;
  final bool unlocked;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = scale;
    final color = hex(stop.color);
    final earned = stop.games.fold<int>(0, (a, g) => a + st.starsFor(g));
    final size = 96 * sc;
    return Bouncy(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked ? color : Colors.grey.shade400,
                  border: Border.all(color: Colors.white, width: 5 * sc),
                  boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 5))],
                ),
                alignment: Alignment.center,
                child: Opacity(
                  opacity: unlocked ? 1 : 0.45,
                  child: Text(stop.icon, style: TextStyle(fontSize: 50 * sc)),
                ),
              ),
              if (!unlocked)
                Positioned(
                  right: -4 * sc,
                  bottom: -4 * sc,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 3 * sc),
                    decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, color: Colors.white, size: 16 * sc),
                        Icon(Icons.star_rounded, color: Palette.yellow, size: 16 * sc),
                        Text('${stop.unlockStars}', style: txt(15 * sc, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4 * sc),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10 * sc, vertical: 3 * sc),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              resolveText(stop.title, st.lang),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: txt(15 * sc, height: 1.1),
            ),
          ),
          if (unlocked && earned > 0)
            Padding(
              padding: EdgeInsets.only(top: 2 * sc),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: Palette.yellow, size: 20 * sc),
                  Text('$earned/${stop.games.length * 3}', style: txt(14 * sc, color: Colors.white)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.points);
  final List<Offset> points;
  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final mid = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFF3D9A4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeCap = StrokeCap.round,
    );
    final dash = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 28) {
        canvas.drawPath(m.extractPath(d, d + 12), dash);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.points != points;
}

/// Home button to Raef's collection. Wiggles with a badge when a gift is waiting.
class _GiftButton extends StatefulWidget {
  const _GiftButton({required this.pending, required this.size, required this.onTap});
  final int pending;
  final double size;
  final VoidCallback onTap;
  @override
  State<_GiftButton> createState() => _GiftButtonState();
}

class _GiftButtonState extends State<_GiftButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final has = widget.pending > 0;
    return Bouncy(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) =>
            Transform.rotate(angle: has ? sin(_c.value * 2 * pi * 2) * 0.12 * (1 - _c.value) : 0, child: child),
        child: SizedBox(
          width: s * 1.1,
          height: s * 1.1,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: has
                        ? const [Color(0xFFFF80AB), Color(0xFFD81B60)]
                        : const [Color(0xFFFFE082), Color(0xFFFFA000)],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                alignment: Alignment.center,
                child: Text(has ? '🎁' : '🏆', style: TextStyle(fontSize: s * 0.5)),
              ),
              if (has)
                Positioned(
                  right: 0,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    child: Text('${widget.pending}', style: txt(s * 0.28, color: Colors.white)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
