import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/apps/brain_teaser/maze_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/brain_teaser_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/jigsaw_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/jigsaw_shelf_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/maze_shelf_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/shadow_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/shadow_shelf_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/word_search_screen.dart';
import 'package:raef_playapp/apps/brain_teaser/word_search_shelf_screen.dart';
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

  test('mazes unlock level by level and puzzle stars count toward gifts', () async {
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
    // 6 mazes x 2 stars = 12 stars = 6 gift picks
    expect(s.giftsEarned, g0 + 6);
    final g1 = s.giftsEarned;
    s.recordTrace(s.puzzles.tracesFor('ms').first.id, 3);
    expect(s.lastGain, 3);
    expect(s.giftsEarned, g1 + 1);
    expect(s.starsToNextGift, 1);
    // replaying earns stars again
    s.recordTrace(s.puzzles.tracesFor('ms').first.id, 3);
    expect(s.lastGain, 3);
    expect(s.giftsEarned, g1 + 3);
    s.resetProgress();
    expect(s.mazesDone + s.tracesDone, 0);
  });

  test('word searches follow the rules: size, 3-4 letter words, only right or down, each once', () async {
    final p = await ContentRepo.loadPuzzles();
    expect(p.wordSearchesFor('ms').length, 18);
    expect(p.wordSearchesFor('en').length, 18);
    for (final w in p.wordSearches) {
      final n = w.size;
      expect(n, inInclusiveRange(4, 6), reason: w.id);
      expect(w.grid.every((r) => r.length == n), isTrue, reason: w.id);
      expect(w.words.length, inInclusiveRange(3, 4), reason: w.id);
      final lines = [
        ...w.grid,
        for (var c = 0; c < n; c++) [for (final r in w.grid) r[c]].join(),
      ];
      for (final s in w.words) {
        expect(s.word.length, inInclusiveRange(3, 4), reason: '${w.id} ${s.word}');
        expect(s.pic, isNotEmpty);
        expect(s.cells.map((rc) => w.at(rc.$1, rc.$2)).join(), s.word, reason: '${w.id} ${s.word}');
        final hits = lines.fold<int>(0, (a, l) => a + RegExp(s.word).allMatches(l).length);
        expect(hits, 1, reason: '${w.id} ${s.word} must appear exactly once');
        expect(w.match(s.cells.last, s.cells.first), s, reason: 'backwards drag also counts');
      }
    }
    expect(snapLine((0, 0), (1, 3)), [(0, 0), (0, 1), (0, 2), (0, 3)]);
    expect(snapLine((0, 1), (3, 0)), [(0, 1), (1, 1), (2, 1), (3, 1)]);
  });

  test('jigsaw pieces fit: every inside edge is a tab on one side and a hole on the other', () async {
    final p = await ContentRepo.loadPuzzles();
    expect(p.jigsaws.length, 15);
    for (final j in p.jigsaws) {
      final l = p.jigsawLevel(j.level)!;
      final cut = JigsawCut(l.cols, l.rows, j.seed);
      for (var r = 0; r < l.rows; r++) {
        for (var c = 0; c < l.cols; c++) {
          final (t, rt, b, lf) = cut.sides(c, r);
          if (c + 1 < l.cols) expect(rt, -cut.sides(c + 1, r).$4);
          if (r + 1 < l.rows) expect(b, -cut.sides(c, r + 1).$1);
          if (r == 0) expect(t, 0);
          if (c == 0) expect(lf, 0);
        }
      }
    }
    expect([for (final l in p.jigsawLevels) l.cols * l.rows], [6, 12, 16]);
  });

  // The app is landscape-only: phone (small, common, wide) and tablet.
  for (final size in [const Size(760, 340), const Size(800, 360), const Size(915, 412), const Size(1280, 800)]) {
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
      for (final w in [
        const BrainTeaserScreen(),
        const JigsawShelfScreen(),
        const WordSearchShelfScreen(),
        const ShadowShelfScreen(),
        ShadowScreen(def: s.puzzles.shadows.first),
        ShadowScreen(def: s.puzzles.shadows.last),
        JigsawScreen(def: s.puzzles.jigsaws.last),
        JigsawScreen(def: s.puzzles.jigsaws.first),
        WordSearchScreen(def: s.puzzles.wordSearches.last),
        WordSearchScreen(def: s.puzzles.wordSearches.first),
      ]) {
        await t.pumpWidget(_wrap(s, KeyedSubtree(key: UniqueKey(), child: w)));
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: '$w at $size');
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

  testWidgets('tap-tap and drag finish a jigsaw', (t) async {
    t.view.physicalSize = const Size(800, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await t.runAsync(() => _state());
    final def = s!.puzzles.jigsaws.first;
    await t.runAsync(() => PictureLoader.load('assets/${def.image}'));
    await t.pumpWidget(_wrap(s, JigsawScreen(def: def)));
    await t.pump(const Duration(milliseconds: 300));
    final board = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter);
    final painter = t.widget<CustomPaint>(board).painter as BoardPainter;
    final rect = t.getRect(board);
    final cell = painter.cell, tab = painter.tab;
    Offset slot(int id) =>
        rect.topLeft + Offset(tab + (id % 3 + 0.5) * cell.width, tab + (id ~/ 3 + 0.5) * cell.height);
    Finder dockPiece(int id) => find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter is PiecePainter &&
          (w.painter as PiecePainter).c == id % 3 &&
          (w.painter as PiecePainter).r == id ~/ 3 &&
          (w.painter as PiecePainter).scale < 1,
    );
    // Piece 0 by drag (finger aims 26 px below the slot so the lifted piece lands on it).
    final g = await t.startGesture(t.getCenter(dockPiece(0)));
    await g.moveBy(const Offset(-20, 0));
    await t.pump();
    await g.moveTo(slot(0) + const Offset(0, 26));
    await t.pump();
    await g.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    // The rest by tap-tap; a wrong slot first does nothing.
    await t.tap(dockPiece(1));
    await t.pump();
    await t.tapAt(slot(5));
    await t.pump(const Duration(milliseconds: 500));
    for (final id in [1, 2, 3, 4, 5]) {
      final f = dockPiece(id);
      await t.ensureVisible(f);
      await t.pump();
      // Piece 1 is still selected after the wrong slot, so it only needs its slot.
      if (id != 1) await t.tap(f);
      await t.pump();
      await t.tapAt(slot(id));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(PuzzleDoneScreen), findsOneWidget);
    expect(s.jigsawStars(def.id), 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  test('shadow match puzzles follow the 2 levels and spots do not overlap', () async {
    final s = await _state();
    final all = s.puzzles.shadows;
    expect(all.where((p) => p.level == 1).length, 6);
    expect(all.where((p) => p.level == 2).length, greaterThanOrEqualTo(6));
    for (final p in all) {
      final lv = s.puzzles.shadowLevel(p.level)!;
      expect(File(p.image).existsSync(), isTrue, reason: p.image);
      if (p.level == 1) {
        expect(p.items.length, inInclusiveRange(3, 4));
        expect(p.items.every((i) => i.tilt == 0), isTrue);
        expect(lv.glow, isTrue);
      } else {
        expect(p.items.length, inInclusiveRange(5, 6));
        expect(p.items.every((i) => i.tilt != 0 && i.tilt % 45 == 0), isTrue, reason: p.id);
      }
      expect({for (final i in p.items) i.emoji}.length, p.items.length, reason: '${p.id} has a repeat');
      final size = lv.size * 900;
      for (var a = 0; a < p.items.length; a++) {
        final ia = p.items[a];
        expect(ia.x, inInclusiveRange(0.05, 0.95));
        expect(ia.y, inInclusiveRange(0.1, 0.95));
        for (var b = a + 1; b < p.items.length; b++) {
          final ib = p.items[b];
          final d = sqrt(pow((ia.x - ib.x) * 1600, 2) + pow((ia.y - ib.y) * 900, 2));
          expect(d, greaterThan(size * 0.95), reason: '${p.id}: ${ia.en} and ${ib.en} overlap');
        }
      }
    }
    expect(angleDiff(360 + 45, 0), 45);
    expect(angleDiff(-90, 0), -90);
    expect(angleDiff(180, 0), 180);
  });

  testWidgets('matching every picture (turning the tilted ones) finishes a shadow match', (t) async {
    t.view.physicalSize = const Size(800, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await t.runAsync(() => _state());
    final def = s!.puzzles.shadows.firstWhere((p) => p.level == 2);
    await t.pumpWidget(_wrap(s, ShadowScreen(def: def)));
    await t.pump(const Duration(milliseconds: 300));
    Finder card(String e) =>
        find.descendant(of: find.byType(Wrap), matching: find.byWidgetPredicate((w) => w is EmojiPic && w.emoji == e));
    Finder shadow(String e) => find.byWidgetPredicate((w) => w is Silhouette && w.emoji == e);
    // One wrong try: the shadow shakes, the picture goes home.
    await t.tap(card(def.items[0].emoji), warnIfMissed: false);
    await t.pump();
    await t.tap(shadow(def.items[1].emoji));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    for (final it in def.items) {
      await t.tap(card(it.emoji), warnIfMissed: false);
      await t.pump();
      await t.tap(shadow(it.emoji));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      // Parked on its shadow the wrong way round: tap it to turn until it fits.
      var turns = 0;
      while (shadow(it.emoji).evaluate().isNotEmpty && turns < 8) {
        await t.tapAt(t.getCenter(shadow(it.emoji)));
        await t.pump(const Duration(milliseconds: 400));
        turns++;
      }
      expect(shadow(it.emoji), findsNothing, reason: it.en);
      expect(turns, lessThan(8));
    }
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(PuzzleDoneScreen), findsOneWidget);
    expect(s.shadowStars(def.id), 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('dragging across every word finishes a word search', (t) async {
    t.view.physicalSize = const Size(800, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await t.runAsync(() => _state());
    final def = s!.puzzles.wordSearches.first;
    await t.pumpWidget(_wrap(s, WordSearchScreen(def: def)));
    await t.pump(const Duration(milliseconds: 300));
    final grid = find.byWidgetPredicate((w) => w is CustomPaint && w.painter.runtimeType.toString() == '_GridPainter');
    final rect = t.getRect(grid);
    final cell = rect.width / def.size;
    Offset at((int, int) rc) => rect.topLeft + Offset((rc.$2 + 0.5) * cell, (rc.$1 + 0.5) * cell);
    for (final w in def.words) {
      final g = await t.startGesture(at(w.cells.first));
      for (final c in w.cells.skip(1)) {
        await g.moveTo(at(c) + const Offset(3, 4));
        await t.pump();
      }
      await g.up();
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(PuzzleDoneScreen), findsOneWidget);
    expect(s.wordStars(def.id), 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
