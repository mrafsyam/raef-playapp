import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/apps/brain_teaser/maze_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/maze_shelf_screen.dart';
import 'package:raef_playapp/apps/jom_tulis/trace_screen.dart';
import 'package:raef_playapp/apps/jom_tulis/trace_shelf_screen.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/content_repo.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state({bool unlockAll = false}) async {
  SharedPreferences.setMockInitialValues({
    'introSeen': true,
    'unlockAll': unlockAll,
    'voice': false,
    'sfx': false,
    'music': false,
  });
  final prefs = await SharedPreferences.getInstance();
  return AppState(prefs, await ContentRepo.load(), await ContentRepo.loadLibrary(), await ContentRepo.loadPuzzles());
}

Widget _wrap(AppState s, Widget child) => AppScope(
  state: s,
  child: MaterialApp(home: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every maze in the pack is a perfect, solvable maze in both orientations', () async {
    final p = await ContentRepo.loadPuzzles();
    expect(p.mazes.length, greaterThanOrEqualTo(18));
    expect(p.mazes.map((m) => m.id).toSet().length, p.mazes.length);
    for (final d in p.mazes) {
      for (final wide in [true, false]) {
        final m = mazeFor(d, wide: wide);
        // A perfect maze has cols*rows-1 openings and reaches every cell.
        var openings = 0;
        for (var c = 0; c < m.cols; c++) {
          for (var r = 0; r < m.rows; r++) {
            if (m.eastOpen(c, r)) openings++;
            if (m.southOpen(c, r)) openings++;
          }
        }
        expect(openings, m.cols * m.rows - 1, reason: d.id);
        expect(m.solution.first, m.start);
        expect(m.solution.last, m.goal);
      }
      // Same seed, same maze.
      expect(Maze.generate(d.cols, d.rows, d.seed).solution, Maze.generate(d.cols, d.rows, d.seed).solution);
    }
  });

  test('maze walk follows corridors, rubs out going back, counts wall bumps', () {
    final m = Maze.generate(6, 7, 42);
    final w = MazeWalk(m);
    final sol = m.solution;
    // Skipping a cell (fast finger) still works.
    w.moveTo(sol[2]);
    expect(w.path, sol.sublist(0, 3));
    // Going back rubs the line out.
    w.moveTo(sol[1]);
    expect(w.path, sol.sublist(0, 2));
    // Pushing through a wall into a next-door cell is a bump.
    final head = w.head;
    final walled = [
      Point(head.x + 1, head.y),
      Point(head.x - 1, head.y),
      Point(head.x, head.y + 1),
      Point(head.x, head.y - 1),
    ].where((p) => m.inside(p) && !m.connected(head, p) && m.route(head, p, maxSteps: 3) == null).toList();
    if (walled.isNotEmpty) {
      expect(w.moveTo(walled.first), isTrue);
      expect(w.moveTo(walled.first), isFalse, reason: 'same wall counts once');
      expect(w.bumps, 1);
    }
    for (final p in sol.skip(1)) {
      w.moveTo(p);
    }
    expect(w.done, isTrue);
    expect(w.stars, 3);
  });

  test('every traced syllable/word can be written and the tracker is forgiving', () async {
    final p = await ContentRepo.loadPuzzles();
    expect(p.tracesFor('ms'), isNotEmpty);
    expect(p.tracesFor('en'), isNotEmpty);
    expect(p.tracesFor('zh'), p.tracesFor('ms'));
    final rnd = Random(1);
    for (final item in p.traces) {
      expect(item.word.contains(item.text), isTrue, reason: item.id);
      final (strokes, width) = p.font.layout(item.text);
      expect(width, greaterThan(0));
      expect(strokes.length, greaterThanOrEqualTo(item.text.length), reason: item.id);
      final t = TraceTracker(strokes);
      var events = <TraceEvent>[];
      while (!t.done) {
        final s = t.current;
        // A wobbly finger: a few units off the line.
        events.add(t.down(s.first + const Offset(4, -3)));
        for (final q in s) {
          events.add(t.move(q + Offset(rnd.nextDouble() * 10 - 5, rnd.nextDouble() * 10 - 5)));
        }
        events.add(t.up());
      }
      expect(events, contains(TraceEvent.allDone), reason: item.id);
      expect(t.slips, 0, reason: item.id);
    }
  });

  test('going far off the line lets the stroke slip back', () async {
    final p = await ContentRepo.loadPuzzles();
    final (strokes, _) = p.font.layout('L');
    final t = TraceTracker(strokes);
    final s = t.current;
    t.down(s.first);
    for (final q in s.take(s.length ~/ 2)) {
      t.move(q);
    }
    expect(t.move(s[s.length ~/ 2] + const Offset(80, 0)), TraceEvent.slipped);
    expect(t.slips, 1);
    expect(t.stroke, 0);
    // Starting away from the start dot does nothing.
    expect(t.down(const Offset(500, 500)), TraceEvent.none);
  });

  test('mazes unlock level by level and finished puzzles earn gifts', () async {
    final s = await _state();
    final mazes = s.puzzles.mazes;
    expect(s.mazeLevelOpen(1), isTrue);
    expect(s.mazeLevelOpen(2), isFalse);
    final g0 = s.giftsEarned;
    final opened = <int>[];
    for (final m in mazes.where((m) => m.level == 1)) {
      opened.addAll(s.recordMaze(m.id, 2));
    }
    expect(opened, [2]);
    expect(s.mazesDone, 6);
    expect(s.giftsEarned, g0 + 6 ~/ AppState.puzzlesPerGift);
    final g1 = s.giftsEarned;
    for (final t in s.puzzles.tracesFor('ms').take(3)) {
      s.recordTrace(t.id, 3);
    }
    expect(s.giftsEarned, g1 + 1);
    s.resetProgress();
    expect(s.mazesDone + s.tracesDone, 0);
  });

  for (final size in [const Size(800, 360), const Size(400, 860), const Size(1280, 800), const Size(820, 1180)]) {
    testWidgets('maze and tracing screens render at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = await t.runAsync(() => _state());
      await t.pumpWidget(_wrap(s!, const HomeScreen()));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Brain Teaser'), findsOneWidget);
      expect(t.takeException(), isNull);
      for (final lang in ['ms', 'en', 'zh']) {
        s.lang = lang;
        await t.pumpWidget(_wrap(s, MazeShelfScreen(key: UniqueKey())));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: 'maze shelf $lang');
        await t.pumpWidget(_wrap(s, TraceShelfScreen(key: UniqueKey())));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: 'trace shelf $lang');
      }
      s.lang = 'ms';
      for (final m in s.puzzles.mazes.where((m) => m.id == 'm1' || m.id == 'm18')) {
        await t.pumpWidget(_wrap(s, MazeScreen(key: UniqueKey(), def: m)));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: m.id);
      }
      for (final item in s.puzzles.traces.where((x) => x.id == 'ms_ba' || x.id == 'ms_kam' || x.id == 'en_cup')) {
        await t.pumpWidget(_wrap(s, TraceScreen(key: UniqueKey(), item: item)));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: item.id);
      }
      final item = s.puzzles.traces.first;
      await t.pumpWidget(
        _wrap(
          s,
          PuzzleDoneScreen(
            title: item.text,
            stars: 3,
            giftIcon: '✏️',
            doneCount: (x) => x.tracesDone,
            record: (x) {
              x.recordTrace(item.id, 3);
              return null;
            },
            again: () => TraceScreen(item: item),
            extra: WordPicture(item: item),
          ),
        ),
      );
      await t.pump(const Duration(seconds: 3));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('drawing the maze solution with a finger finishes the maze', (t) async {
    t.view.physicalSize = const Size(800, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await t.runAsync(() => _state());
    final def = s!.puzzles.mazes.first;
    await t.pumpWidget(_wrap(s, MazeScreen(def: def)));
    await t.pump(const Duration(milliseconds: 300));
    final painter = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MazePainter);
    final box = t.getRect(painter);
    final maze = (t.widget<CustomPaint>(painter).painter as MazePainter).maze;
    final cell = min(box.width / maze.cols, box.height / maze.rows);
    Offset at(Point<int> p) => box.topLeft + Offset((p.x + 0.5) * cell, (p.y + 0.5) * cell);
    final g = await t.startGesture(at(maze.start));
    for (final p in maze.solution.skip(1)) {
      await g.moveTo(at(p));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pump(const Duration(milliseconds: 1500));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(PuzzleDoneScreen), findsOneWidget);
    expect(s.mazeStars(def.id), 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
