import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';

/// Trace a syllable or short word with a finger, following the numbered
/// arrows. 3 rounds: full guide, faint guide, then on his own.
class TraceScreen extends StatefulWidget {
  const TraceScreen({super.key, required this.item});
  final TraceItem item;
  @override
  State<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends State<TraceScreen> with TickerProviderStateMixin {
  late TraceTracker _t;
  late double _width;
  int _round = 0;
  int _slips = 0;
  bool _busy = false;
  int _shake = 0;
  late final AnimationController _hint;

  @override
  void initState() {
    super.initState();
    _hint = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    final st = AppScope.read(context);
    final (strokes, w) = st.puzzles.font.layout(widget.item.text);
    _t = TraceTracker(strokes);
    _width = w;
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayIt(withHelp: true));
  }

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  int get _rounds => AppScope.read(context).puzzles.traceRounds.clamp(1, 3);

  void _sayIt({bool withHelp = false}) {
    final lang = AppScope.read(context).lang;
    final i = widget.item;
    Sound.I.say([
      Speech(i.say, i.lang),
      if (i.word != i.text) Speech(i.sayWord, i.lang),
      if (withHelp) Speech(tr(_round == _rounds - 1 && _rounds > 1 ? 'traceSelf' : 'traceHello', lang), lang),
    ]);
  }

  void _handle(TraceEvent e) {
    switch (e) {
      case TraceEvent.strokeDone:
        Sound.I.play(Sfx.pop);
      case TraceEvent.slipped:
        Sound.I.play(Sfx.tap);
        _shake++;
      case TraceEvent.allDone:
        _roundDone();
      default:
        break;
    }
    setState(() {});
  }

  Future<void> _roundDone() async {
    _busy = true;
    _slips += _t.slips;
    Sound.I.play(correctSounds[Random().nextInt(correctSounds.length)]);
    final i = widget.item;
    Sound.I.say([Speech(i.say, i.lang)]);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    if (_round + 1 < _rounds) {
      setState(() {
        _round++;
        _t = TraceTracker(_t.strokes);
        _busy = false;
      });
      if (_round == _rounds - 1) {
        final lang = AppScope.read(context).lang;
        Sound.I.say([Speech(tr('traceSelf', lang), lang)]);
      }
      return;
    }
    _finish();
  }

  void _finish() {
    final st = AppScope.read(context);
    final stars = _slips <= 2 ? 3 : (_slips <= 5 ? 2 : 1);
    final list = st.puzzles.tracesFor(st.lang);
    final idx = list.indexWhere((x) => x.id == widget.item.id);
    final next = idx >= 0 && idx + 1 < list.length ? list[idx + 1] : null;
    final i = widget.item;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PuzzleDoneScreen(
          title: i.text,
          stars: stars,
          giftIcon: '✏️',
          doneCount: (s) => s.tracesDone,
          record: (s) {
            s.recordTrace(i.id, stars);
            return null;
          },
          again: () => TraceScreen(item: i),
          next: next == null ? null : () => TraceScreen(item: next),
          extra: WordPicture(item: i, size: 1.0),
          speech: [Speech(i.say, i.lang), if (i.word != i.text) Speech(i.sayWord, i.lang)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height;
    final btn = 52 * sc.clamp(1.0, 1.3);
    final close = RoundButton(icon: Icons.close_rounded, size: btn, onTap: () => Navigator.of(context).pop());
    final speak = RoundButton(icon: Icons.volume_up_rounded, color: Palette.yellow, size: btn, onTap: _sayIt);
    final undo = RoundButton(
      icon: Icons.undo_rounded,
      size: btn,
      onTap: () {
        if (_busy) return;
        setState(() => _t.restart());
      },
    );
    final dots = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _rounds; r++)
          Container(
            margin: EdgeInsets.symmetric(horizontal: 4 * sc),
            width: 18 * sc,
            height: 18 * sc,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: r < _round ? Palette.green : (r == _round ? Palette.yellow : Colors.white),
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
      ],
    );
    final board = LayoutBuilder(
      builder: (context, c) {
        const pad = 24.0; // font units around the word
        final h = AppScope.read(context).puzzles.font.height;
        final scale = min(c.maxWidth / (_width + pad * 2), c.maxHeight / (h + pad * 2));
        final origin = Offset((c.maxWidth - _width * scale) / 2, (c.maxHeight - h * scale) / 2);
        _t.tolerance = max(17.0, 30 / scale) * (_round == _rounds - 1 ? 1.25 : 1.0);
        Offset toFont(Offset p) => (p - origin) / scale;
        return Shake(
          trigger: _shake,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) {
              if (_busy) return;
              _handle(_t.down(toFont(d.localPosition)));
            },
            onPanUpdate: (d) {
              if (_busy) return;
              _handle(_t.move(toFont(d.localPosition)));
            },
            onPanEnd: (_) {
              if (_busy) return;
              _handle(_t.up());
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28 * sc),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 4))],
              ),
              child: AnimatedBuilder(
                animation: _hint,
                builder: (_, _) => CustomPaint(
                  size: Size(c.maxWidth, c.maxHeight),
                  painter: TracePainter(
                    tracker: _t,
                    origin: origin,
                    scale: scale,
                    round: _round,
                    rounds: _rounds,
                    hint: _round == 0 && !_t.active && !_busy ? _hint.value : null,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFFB79CF0),
        bottom: const Color(0xFFE9DEFF),
        child: SafeArea(
          child: wide
              ? Row(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8 * sc),
                      child: Column(
                        children: [
                          close,
                          const Spacer(),
                          speak,
                          SizedBox(height: 12 * sc),
                          undo,
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 8 * sc),
                            child: dots,
                          ),
                          Expanded(
                            child: Padding(padding: EdgeInsets.fromLTRB(4 * sc, 8 * sc, 8 * sc, 12 * sc), child: board),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(4 * sc, 12 * sc, 14 * sc, 12 * sc),
                      child: Center(child: WordPicture(item: widget.item, size: 0.9, vertical: true)),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 4 * sc),
                      child: Row(
                        children: [
                          close,
                          const Spacer(),
                          dots,
                          const Spacer(),
                          speak,
                          SizedBox(width: 8 * sc),
                          undo,
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 6 * sc),
                      child: WordPicture(item: widget.item, size: 0.9),
                    ),
                    Expanded(
                      child: Padding(padding: EdgeInsets.fromLTRB(12 * sc, 4 * sc, 12 * sc, 16 * sc), child: board),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The picture word that uses the syllable, with the syllable coloured in:
/// 👕 BAJU (BA in orange). Helps reading while writing.
class WordPicture extends StatelessWidget {
  const WordPicture({super.key, required this.item, this.size = 1, this.vertical = false});
  final TraceItem item;
  final double size;
  final bool vertical;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3) * size;
    final w = item.word;
    final at = w.indexOf(item.text);
    final base = txt(34 * sc, weight: 700, color: Palette.ink);
    final hi = txt(34 * sc, weight: 700, color: Palette.orange);
    final word = Text.rich(
      TextSpan(
        children: at < 0
            ? [TextSpan(text: w, style: base)]
            : [
                TextSpan(text: w.substring(0, at), style: base),
                TextSpan(text: item.text, style: hi),
                TextSpan(text: w.substring(at + item.text.length), style: base),
              ],
      ),
    );
    final pic = Text(item.pic, style: TextStyle(fontSize: 44 * sc));
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(22)),
      child: vertical
          ? Column(mainAxisSize: MainAxisSize.min, children: [pic, word])
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                pic,
                SizedBox(width: 10 * sc),
                word,
              ],
            ),
    );
  }
}

class TracePainter extends CustomPainter {
  TracePainter({
    required this.tracker,
    required this.origin,
    required this.scale,
    required this.round,
    required this.rounds,
    this.hint,
  });
  final TraceTracker tracker;
  final Offset origin;
  final double scale;
  final int round;
  final int rounds;
  final double? hint;

  Offset _p(Offset f) => origin + f * scale;

  Path _path(List<Offset> pts, [int? upTo]) {
    final n = upTo == null ? pts.length : min(pts.length, upTo + 1);
    final path = Path();
    if (n == 0) return path;
    path.moveTo(_p(pts[0]).dx, _p(pts[0]).dy);
    for (var i = 1; i < n; i++) {
      path.lineTo(_p(pts[i]).dx, _p(pts[i]).dy);
    }
    if (n == 1) path.lineTo(_p(pts[0]).dx + 0.1, _p(pts[0]).dy);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final last = round == rounds - 1 && rounds > 1;
    final trackAlpha = round == 0 ? 0.32 : (last ? 0.06 : 0.16);
    final track = Paint()
      ..color = const Color(0xFF9E9E9E).withValues(alpha: trackAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Ruled lines like a handwriting book.
    final rule = Paint()
      ..color = const Color(0x332196F3)
      ..strokeWidth = 2;
    for (final y in [0.0, 100.0]) {
      canvas.drawLine(Offset(0, _p(Offset(0, y)).dy), Offset(size.width, _p(Offset(0, y)).dy), rule);
    }
    _dashed(canvas, size, _p(const Offset(0, 50)).dy);

    for (final s in tracker.strokes) {
      canvas.drawPath(_path(s), track);
    }
    if (!last) {
      final dot = Paint()..color = const Color(0xFF616161).withValues(alpha: round == 0 ? 0.7 : 0.3);
      for (final s in tracker.strokes) {
        for (var i = 0; i < s.length; i += 3) {
          canvas.drawCircle(_p(s[i]), max(2.0, 2.6 * scale), dot);
        }
      }
    }
    final ink = Paint()
      ..color = Palette.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < min(tracker.stroke, tracker.strokes.length); i++) {
      canvas.drawPath(_path(tracker.strokes[i]), ink);
    }
    if (tracker.done) return;
    final cur = tracker.current;
    if (tracker.active || tracker.progress > 0) {
      canvas.drawPath(_path(cur, tracker.progress), ink..color = const Color(0xFF66BB6A));
    }
    // Numbers at the start of each stroke (round 1), or just the next one.
    // The next stroke's number is drawn last (on top); a later stroke that
    // starts at the same spot gets its number moved a little along its line.
    final r = max(11.0, 11 * scale);
    final placed = <Offset>[_p(cur.first)];
    final labels = <(Offset, int)>[];
    if (round == 0) {
      for (var i = tracker.stroke + 1; i < tracker.strokes.length; i++) {
        final s = tracker.strokes[i];
        var k = 0;
        var c = _p(s.first);
        while (placed.any((q) => (q - c).distance < r * 2.3) && k < s.length - 1) {
          k = min(s.length - 1, k + 2);
          c = _p(s[k]);
        }
        placed.add(c);
        labels.add((c, i));
      }
    }
    void label(Offset c, int i, bool isNext) {
      canvas.drawCircle(
        c,
        isNext ? r * 1.3 : r,
        Paint()..color = isNext ? Palette.green : Palette.red.withValues(alpha: 0.85),
      );
      if (round == 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: txt((isNext ? 1.4 : 1.1) * r, weight: 700, color: Colors.white),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      }
    }

    for (final (c, i) in labels) {
      label(c, i, false);
    }
    label(_p(cur.first), tracker.stroke, true);
    // Arrow showing which way the next stroke goes.
    if (round == 0 && cur.length > 6) {
      final a = cur[min(cur.length - 1, 3)];
      final b = cur[min(cur.length - 1, 10)];
      final dir = (b - a);
      if (dir.distance > 0) {
        final u = dir / dir.distance;
        final n = Offset(-u.dy, u.dx);
        final tip = _p(b + n * 22);
        final tail = _p(a + n * 22);
        final paint = Paint()
          ..color = Palette.red
          ..strokeWidth = max(3.0, 3 * scale)
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(tail, tip, paint);
        final head = Path()
          ..moveTo(tip.dx + u.dx * 8 * scale, tip.dy + u.dy * 8 * scale)
          ..lineTo(tip.dx + n.dx * 6 * scale - u.dx * 4 * scale, tip.dy + n.dy * 6 * scale - u.dy * 4 * scale)
          ..lineTo(tip.dx - n.dx * 6 * scale - u.dx * 4 * scale, tip.dy - n.dy * 6 * scale - u.dy * 4 * scale)
          ..close();
        canvas.drawPath(head, Paint()..color = Palette.red);
      }
    }
    // A ghost finger showing the move.
    if (hint != null && cur.length > 1) {
      final k = (hint! * 1.25).clamp(0.0, 1.0);
      final p = _p(cur[((cur.length - 1) * k).round()]);
      canvas.drawCircle(p, 16 * scale.clamp(1.0, 2.0), Paint()..color = const Color(0x55FF9A3C));
      canvas.drawCircle(p, 9 * scale.clamp(1.0, 2.0), Paint()..color = const Color(0xAAFF9A3C));
    }
  }

  void _dashed(Canvas canvas, Size size, double y) {
    final p = Paint()
      ..color = const Color(0x332196F3)
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 16) {
      canvas.drawLine(Offset(x, y), Offset(x + 8, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant TracePainter old) => true;
}
