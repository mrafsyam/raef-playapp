import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';

enum RaefMood { idle, happy, oops }

/// Raef's head in a hero badge (his own yellow "R" emblem).
/// Bobs gently, jumps when happy, wobbles when the answer is wrong.
class RaefAvatar extends StatefulWidget {
  const RaefAvatar({super.key, required this.size, this.mood = RaefMood.idle, this.moodTick = 0, this.badge = true});
  final double size;
  final RaefMood mood;
  final int moodTick; // change to replay the mood animation
  final bool badge;

  @override
  State<RaefAvatar> createState() => _RaefAvatarState();
}

class _RaefAvatarState extends State<RaefAvatar> with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();
  late final AnimationController _mood = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didUpdateWidget(covariant RaefAvatar old) {
    super.didUpdateWidget(old);
    if (old.moodTick != widget.moodTick || old.mood != widget.mood) {
      _mood.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: Listenable.merge([_idle, _mood]),
      builder: (context, child) {
        var dy = sin(_idle.value * 2 * pi) * s * 0.02;
        var angle = 0.0;
        var scale = 1.0;
        final m = _mood.value;
        if (_mood.isAnimating || m < 1) {
          if (widget.mood == RaefMood.happy) {
            dy -= sin(m * pi) * s * 0.18;
            scale = 1 + sin(m * pi) * 0.08;
          } else if (widget.mood == RaefMood.oops) {
            angle = sin(m * pi * 4) * 0.12 * (1 - m);
          }
        }
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFFFFF3C4), Color(0xFFFFD45C)]),
                  border: Border.all(color: Colors.white, width: s * 0.045),
                  boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 4))],
                ),
              ),
            ),
            Positioned.fill(
              child: ClipOval(
                child: Padding(
                  padding: EdgeInsets.only(top: s * 0.1),
                  child: Image.asset('assets/images/raef.png', fit: BoxFit.contain, alignment: Alignment.bottomCenter),
                ),
              ),
            ),
            if (widget.badge)
              Positioned(
                right: -s * 0.02,
                bottom: -s * 0.02,
                child: Container(
                  width: s * 0.32,
                  height: s * 0.32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B2B3A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Palette.yellow, width: s * 0.025),
                  ),
                  alignment: Alignment.center,
                  child: Text('R', style: txt(s * 0.19, weight: 700, color: Palette.yellow, height: 1)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Raef with a speech bubble. Tap to hear the message again.
class RaefGuide extends StatelessWidget {
  const RaefGuide({
    super.key,
    required this.message,
    this.mood = RaefMood.idle,
    this.moodTick = 0,
    this.onTap,
    this.avatarSize,
    this.maxLines = 3,
    this.compact = false,
  });

  /// Smaller text for slim top bars (landscape phones).
  final bool compact;
  final String message;
  final RaefMood mood;
  final int moodTick;
  final VoidCallback? onTap;
  final double? avatarSize;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final a = avatarSize ?? 74 * sc;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          RaefAvatar(size: a, mood: mood, moodTick: moodTick),
          SizedBox(width: 6 * sc),
          CustomPaint(painter: _TailPainter(), size: Size(14 * sc, 20 * sc)),
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: (compact ? 12 : 16) * sc, vertical: (compact ? 6 : 10) * sc),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22 * sc),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        message,
                        key: ValueKey(message),
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: txt((compact ? 18 : 22) * sc, height: 1.15),
                      ),
                    ),
                  ),
                  if (onTap != null) ...[
                    SizedBox(width: 6 * sc),
                    Icon(Icons.volume_up_rounded, color: Palette.orange, size: (compact ? 22 : 26) * sc),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full-body Raef (dino backpack, crocs and his own star "R" shirt).
class RaefFigure extends StatefulWidget {
  const RaefFigure({super.key, required this.height, this.mood = RaefMood.idle, this.moodTick = 0});
  final double height;
  final RaefMood mood;
  final int moodTick;

  @override
  State<RaefFigure> createState() => _RaefFigureState();
}

class _RaefFigureState extends State<RaefFigure> with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat();
  late final AnimationController _mood = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));

  @override
  void didUpdateWidget(covariant RaefFigure old) {
    super.didUpdateWidget(old);
    if (old.moodTick != widget.moodTick || old.mood != widget.mood) _mood.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    if (widget.mood != RaefMood.idle) _mood.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final w = h * 424 / 1100;
    return SizedBox(
      width: w * 1.1,
      height: h * 1.05,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _mood]),
        builder: (context, child) {
          final t = _idle.value * 2 * pi;
          var lift = 0.0;
          var angle = sin(t) * 0.02;
          final m = _mood.value;
          if (m > 0 && m < 1) {
            if (widget.mood == RaefMood.happy) {
              lift = sin(m * pi) * h * 0.12;
            } else if (widget.mood == RaefMood.oops) {
              angle += sin(m * pi * 4) * 0.08 * (1 - m);
            }
          }
          final squash = 1 - (lift / h) * 0.6;
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 0,
                child: Container(
                  width: w * 0.8 * squash,
                  height: h * 0.05,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18 * squash),
                    borderRadius: BorderRadius.all(Radius.elliptical(w, h * 0.05)),
                  ),
                ),
              ),
              Positioned(
                bottom: h * 0.02 + lift,
                child: Transform.rotate(angle: angle, alignment: Alignment.bottomCenter, child: child),
              ),
            ],
          );
        },
        child: Image.asset('assets/images/raef_full.png', height: h, width: w, fit: BoxFit.contain),
      ),
    );
  }
}

const _celebrateAsset = 'assets/images/raef_celebrate.png';
const _celebrateAspect = 639 / 1000;

/// Raef jumping for joy (celebrate pose), bouncing on a loop.
class RaefCelebrate extends StatefulWidget {
  final double height;
  const RaefCelebrate({super.key, required this.height});

  @override
  State<RaefCelebrate> createState() => _RaefCelebrateState();
}

class _RaefCelebrateState extends State<RaefCelebrate> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final w = h * _celebrateAspect;
    return SizedBox(
      height: h * 1.08,
      width: w,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = Curves.easeOut.transform(sin(_c.value * pi).abs());
          final squash = _c.value < 0.08 || _c.value > 0.92 ? 0.96 : 1.0;
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 0,
                child: Container(
                  width: w * (0.55 - 0.2 * t),
                  height: h * 0.035,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18 - 0.08 * t),
                    borderRadius: BorderRadius.circular(h),
                  ),
                ),
              ),
              Positioned(
                bottom: h * 0.01 + h * 0.07 * t,
                child: Transform.scale(scaleY: squash, alignment: Alignment.bottomCenter, child: child),
              ),
            ],
          );
        },
        child: Image.asset(_celebrateAsset, height: h, width: w, fit: BoxFit.contain),
      ),
    );
  }
}

/// Raef's celebrate poses (Raf's pictures). The first is also the win-screen pose.
const celebratePoses = [
  ('assets/images/raef_celebrate.png', 639 / 1000),
  ('assets/images/raef_celebrate_2.png', 675 / 1000),
  ('assets/images/raef_celebrate_3.png', 522 / 1000),
  ('assets/images/raef_celebrate_4.png', 614 / 1000),
  ('assets/images/raef_celebrate_5.png', 574 / 1000),
  ('assets/images/raef_celebrate_6.png', 631 / 1000),
];

/// Where the pop-up comes from: bottom right, bottom left, side right,
/// side left, or a bounce up in the bottom middle.
enum _Entry { bottomRight, bottomLeft, sideRight, sideLeft, middle }

/// Fills the screen (ignores taps). Each time [tick] changes, a random pose of
/// Raef pops in from a random spot, so a right answer never looks the same
/// twice in a row.
class RaefCelebratePop extends StatefulWidget {
  final int tick;
  final double height;
  const RaefCelebratePop({super.key, required this.tick, required this.height});

  @override
  State<RaefCelebratePop> createState() => _RaefCelebratePopState();
}

class _RaefCelebratePopState extends State<RaefCelebratePop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  final _rnd = Random();
  int _pose = 0;
  _Entry _entry = _Entry.bottomRight;

  @override
  void didUpdateWidget(RaefCelebratePop old) {
    super.didUpdateWidget(old);
    if (widget.tick != old.tick && widget.tick > 0) {
      int pick(int n, int last) {
        final v = _rnd.nextInt(n - 1);
        return v >= last ? v + 1 : v;
      }

      _pose = pick(celebratePoses.length, _pose);
      _entry = _Entry.values[pick(_Entry.values.length, _entry.index)];
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (asset, aspect) = celebratePoses[_pose];
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final h = min(widget.height, box.maxHeight * 0.45);
          final w = h * aspect;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final v = _c.value;
              if (v == 0 || v == 1) return const SizedBox.shrink();
              // in 0..0.22, hold with a little hop, out 0.8..1
              double show;
              if (v < 0.22) {
                show = Curves.easeOutBack.transform(v / 0.22);
              } else if (v > 0.8) {
                show = 1 - Curves.easeIn.transform((v - 0.8) / 0.2);
              } else {
                show = 1;
              }
              final hop = v >= 0.22 && v <= 0.8 ? sin((v - 0.22) / 0.58 * 2 * pi).abs() * 0.06 : 0.0;
              final hidden = 1 - show;
              double left, top, angle = 0, scale = 1;
              final bottomY = box.maxHeight - h;
              switch (_entry) {
                case _Entry.bottomRight:
                  left = box.maxWidth - w - 8;
                  top = bottomY + h * hidden * 1.1 - h * hop;
                  angle = -0.08 * show;
                case _Entry.bottomLeft:
                  left = 8;
                  top = bottomY + h * hidden * 1.1 - h * hop;
                  angle = 0.08 * show;
                case _Entry.sideRight:
                  left = box.maxWidth - w * 0.85 + w * hidden * 1.1;
                  top = box.maxHeight * 0.42 - h / 2 - h * hop;
                  angle = -0.22 * show;
                case _Entry.sideLeft:
                  left = -w * 0.15 - w * hidden * 1.1;
                  top = box.maxHeight * 0.42 - h / 2 - h * hop;
                  angle = 0.22 * show;
                case _Entry.middle:
                  left = (box.maxWidth - w) / 2;
                  top = bottomY - h * hop;
                  scale = show.clamp(0.0, 1.2);
              }
              return Stack(
                children: [
                  Positioned(
                    left: left,
                    top: top,
                    width: w,
                    height: h,
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(scale: scale, alignment: Alignment.bottomCenter, child: child),
                    ),
                  ),
                ],
              );
            },
            child: Image.asset(asset, height: h, width: w, fit: BoxFit.contain),
          );
        },
      ),
    );
  }
}
