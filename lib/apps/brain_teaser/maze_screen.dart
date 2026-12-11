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

/// The maze turns to fit the screen: its long side follows the screen's long side.
Maze mazeFor(MazeDef d, {required bool wide}) {
  final long = max(d.cols, d.rows), short = min(d.cols, d.rows);
  return wide ? Maze.generate(long, short, d.seed) : Maze.generate(short, long, d.seed);
}

/// Draw a line with a finger from Raef to the goal.
class MazeScreen extends StatefulWidget {
  const MazeScreen({super.key, required this.def});
  final MazeDef def;
  @override
  State<MazeScreen> createState() => _MazeScreenState();
}

class _MazeScreenState extends State<MazeScreen> with TickerProviderStateMixin {
  Maze? _maze;
  bool? _wide;
  MazeWalk? _walk;
  bool _finished = false;
  int _shake = 0;
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayGoal());
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _sayGoal() {
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(resolveText(widget.def.say, lang), lang)]);
  }

  MazeWalk _walkFor(bool wide) {
    if (_wide != wide || _walk == null) {
      _wide = wide;
      _maze = mazeFor(widget.def, wide: wide);
      _walk = MazeWalk(_maze!);
    }
    return _walk!;
  }

  Point<int> _cellAt(Offset p, double cell) => Point((p.dx / cell).floor(), (p.dy / cell).floor());

  void _drag(Offset p, double cell, {bool start = false}) {
    final w = _walk!;
    if (_finished) return;
    final c = _cellAt(p, cell);
    // A drag has to start on the line (usually on Raef at its end).
    if (start && !w.path.contains(c)) {
      final h = w.head;
      final centre = Offset((h.x + 0.5) * cell, (h.y + 0.5) * cell);
      if ((centre - p).distance > cell * 1.1) return;
    }
    final before = w.path.length;
    final bump = w.moveTo(c);
    if (bump) {
      Sound.I.play(Sfx.tap);
      setState(() => _shake++);
    } else if (w.path.length > before) {
      Sound.I.play(Sfx.pop);
    }
    if (w.path.length != before) setState(() {});
    if (w.done) _win();
  }

  Future<void> _win() async {
    _finished = true;
    final stars = _walk!.stars;
    final lang = AppScope.read(context).lang;
    Sound.I.play(correctSounds[Random().nextInt(correctSounds.length)]);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    final st = AppScope.read(context);
    final all = st.puzzles.mazes;
    final i = all.indexWhere((m) => m.id == widget.def.id);
    final next = i >= 0 && i + 1 < all.length ? all[i + 1] : null;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PuzzleDoneScreen(
          title: resolveText(widget.def.name, lang),
          stars: stars,
          giftIcon: '🧩',
          doneCount: (s) => s.mazesDone,
          record: (s) => s.recordMaze(widget.def.id, stars).isNotEmpty ? tr('levelOpened', s.lang) : null,
          again: () => MazeScreen(def: widget.def),
          next: next == null ? null : () => MazeScreen(def: next),
          extra: Text(widget.def.goal, style: const TextStyle(fontSize: 56)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final size = MediaQuery.sizeOf(context);
    final wideScreen = size.width > size.height;
    final btn = 52 * sc.clamp(1.0, 1.3);
    final lang = st.lang;
    final close = RoundButton(icon: Icons.close_rounded, size: btn, onTap: () => Navigator.of(context).pop());
    final speak = RoundButton(icon: Icons.volume_up_rounded, color: Palette.yellow, size: btn, onTap: _sayGoal);
    final undo = RoundButton(
      icon: Icons.undo_rounded,
      size: btn,
      onTap: () {
        if (_finished) return;
        setState(() => _walk?.reset());
      },
    );
    final prompt = Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(24)),
      child: Text(
        '${resolveText(widget.def.say, lang)} ${widget.def.goal}',
        style: txt(19 * sc.clamp(1.0, 1.3)),
        textAlign: TextAlign.center,
      ),
    );
    final board = LayoutBuilder(
      builder: (context, c) {
        final walk = _walkFor(c.maxWidth > c.maxHeight);
        final m = walk.maze;
        // Leave room for the outer wall's thickness.
        final cell = min((c.maxWidth - 12) / m.cols, (c.maxHeight - 12) / m.rows);
        final bw = cell * m.cols, bh = cell * m.rows;
        final head = walk.head;
        return Center(
          child: Shake(
            trigger: _shake,
            child: SizedBox(
              width: bw,
              height: bh,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) => _drag(d.localPosition, cell, start: true),
                onPanUpdate: (d) => _drag(d.localPosition, cell),
                onTapDown: (d) => _drag(d.localPosition, cell, start: true),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: MazePainter(m, walk.path))),
                    // Goal, bobbing.
                    AnimatedBuilder(
                      animation: _bob,
                      builder: (_, child) => Positioned(
                        left: m.goal.x * cell,
                        top: m.goal.y * cell - 4 * _bob.value,
                        width: cell,
                        height: cell,
                        child: child!,
                      ),
                      child: IgnorePointer(
                        child: FittedBox(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Text(widget.def.goal, style: const TextStyle(fontSize: 60)),
                          ),
                        ),
                      ),
                    ),
                    // Raef at the end of the line.
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 120),
                      left: head.x * cell + cell * 0.06,
                      top: head.y * cell + cell * 0.06,
                      width: cell * 0.88,
                      height: cell * 0.88,
                      child: IgnorePointer(
                        child: _RaefBadge(glow: !_finished && walk.path.length == 1, pulse: _bob),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFF9ED9A0),
        bottom: const Color(0xFFD9F2C8),
        child: SafeArea(
          child: wideScreen
              ? Row(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 8 * sc),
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
                            padding: EdgeInsets.only(top: 6 * sc),
                            child: FittedBox(child: prompt),
                          ),
                          Expanded(
                            child: Padding(padding: EdgeInsets.fromLTRB(4 * sc, 6 * sc, 14 * sc, 8 * sc), child: board),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 6 * sc),
                      child: Row(
                        children: [
                          close,
                          SizedBox(width: 8 * sc),
                          Expanded(
                            child: FittedBox(fit: BoxFit.scaleDown, child: prompt),
                          ),
                          SizedBox(width: 8 * sc),
                          speak,
                          SizedBox(width: 8 * sc),
                          undo,
                        ],
                      ),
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

class _RaefBadge extends StatelessWidget {
  const _RaefBadge({required this.glow, required this.pulse});
  final bool glow;
  final Animation<double> pulse;
  @override
  Widget build(BuildContext context) {
    final badge = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFF3C4),
        border: Border.all(color: Palette.orange, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/images/raef.png', fit: BoxFit.cover, alignment: Alignment.topCenter),
    );
    if (!glow) return badge;
    return AnimatedBuilder(
      animation: pulse,
      builder: (_, child) => Transform.scale(scale: 1 + 0.08 * pulse.value, child: child),
      child: badge,
    );
  }
}

/// Paths, walls and the drawn line of a maze.
class MazePainter extends CustomPainter {
  MazePainter(this.maze, this.path, {this.thin = false});
  final Maze maze;
  final List<Point<int>> path;
  final bool thin;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = min(size.width / maze.cols, size.height / maze.rows);
    final rect = Rect.fromLTWH(0, 0, cell * maze.cols, cell * maze.rows);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(cell * 0.08), Radius.circular(cell * 0.2)),
      Paint()..color = const Color(0xFFFFFBEF),
    );
    // Soft start and goal squares.
    canvas.drawRect(Rect.fromLTWH(0, 0, cell, cell).deflate(cell * 0.05), Paint()..color = const Color(0x553D8BFD));
    canvas.drawRect(
      Rect.fromLTWH(maze.goal.x * cell, maze.goal.y * cell, cell, cell).deflate(cell * 0.05),
      Paint()..color = const Color(0x5543B649),
    );
    if (path.length > 1) {
      final line = Path()..moveTo((path.first.x + 0.5) * cell, (path.first.y + 0.5) * cell);
      for (final p in path.skip(1)) {
        line.lineTo((p.x + 0.5) * cell, (p.y + 0.5) * cell);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = Palette.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.36
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final wall = Paint()
      ..color = const Color(0xFF5A3E2B)
      ..strokeWidth = max(3.0, cell * (thin ? 0.08 : 0.12))
      ..strokeCap = StrokeCap.round;
    final w = maze.cols * cell, h = maze.rows * cell;
    // Outer walls, with a gap at the start (top left) and goal (bottom right).
    canvas.drawLine(Offset(0, 0), Offset(w, 0), wall);
    canvas.drawLine(Offset(0, cell), Offset(0, h), wall);
    canvas.drawLine(Offset(0, h), Offset(w, h), wall);
    canvas.drawLine(Offset(w, 0), Offset(w, h - cell), wall);
    for (var c = 0; c < maze.cols; c++) {
      for (var r = 0; r < maze.rows; r++) {
        if (c < maze.cols - 1 && !maze.eastOpen(c, r)) {
          canvas.drawLine(Offset((c + 1) * cell, r * cell), Offset((c + 1) * cell, (r + 1) * cell), wall);
        }
        if (r < maze.rows - 1 && !maze.southOpen(c, r)) {
          canvas.drawLine(Offset(c * cell, (r + 1) * cell), Offset((c + 1) * cell, (r + 1) * cell), wall);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant MazePainter old) => true;
}
