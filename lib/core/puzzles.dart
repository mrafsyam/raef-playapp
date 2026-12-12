// Brain Teaser (mazes) and Jom Tulis (tracing) data, from assets/content/puzzles.
// New mazes, letters or words are data only: run tools/gen_puzzles.py or edit the JSON.

import 'dart:math';
import 'dart:ui' show Offset, Path, Size;

// ------------------------------------------------------------------ mazes

class MazeDef {
  final String id;
  final int level;
  final int cols;
  final int rows;
  final int seed;
  final String goal; // emoji
  final dynamic name; // {"ms":..,"en":..}
  final dynamic say; // {"ms":..,"en":..}

  MazeDef.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      level = (j['level'] as num?)?.toInt() ?? 1,
      cols = (j['cols'] as num).toInt(),
      rows = (j['rows'] as num).toInt(),
      seed = (j['seed'] as num).toInt(),
      goal = j['goal'] as String? ?? '⭐',
      name = j['name'],
      say = j['say'];

  /// Same seed = same maze on every device.
  late final Maze maze = Maze.generate(cols, rows, seed);
}

/// A perfect maze (exactly one way between any two cells). Start is the top
/// left cell, the goal is the bottom right cell.
class Maze {
  final int cols;
  final int rows;

  /// open[c][r] bits: 1 = east is open, 2 = south is open.
  final List<List<int>> _open;

  Maze._(this.cols, this.rows, this._open);

  static Maze generate(int cols, int rows, int seed) {
    final open = List.generate(cols, (_) => List.filled(rows, 0));
    final seen = List.generate(cols, (_) => List.filled(rows, false));
    // Own tiny generator so the maze is identical on Android, iOS and web.
    // Park-Miller: products stay under 2^53, so web (JS numbers) matches Android.
    var s = seed % 2147483647;
    if (s <= 0) s += 2147483646;
    int next(int n) {
      s = (s * 48271) % 2147483647;
      return (s >> 4) % n;
    }

    final stack = <Point<int>>[const Point(0, 0)];
    seen[0][0] = true;
    while (stack.isNotEmpty) {
      final p = stack.last;
      final nb = <Point<int>>[
        for (final d in const [Point(1, 0), Point(-1, 0), Point(0, 1), Point(0, -1)])
          if (p.x + d.x >= 0 && p.x + d.x < cols && p.y + d.y >= 0 && p.y + d.y < rows && !seen[p.x + d.x][p.y + d.y])
            Point(p.x + d.x, p.y + d.y),
      ];
      if (nb.isEmpty) {
        stack.removeLast();
        continue;
      }
      final q = nb[next(nb.length)];
      if (q.x > p.x) open[p.x][p.y] |= 1;
      if (q.x < p.x) open[q.x][q.y] |= 1;
      if (q.y > p.y) open[p.x][p.y] |= 2;
      if (q.y < p.y) open[q.x][q.y] |= 2;
      seen[q.x][q.y] = true;
      stack.add(q);
    }
    return Maze._(cols, rows, open);
  }

  Point<int> get start => const Point(0, 0);
  Point<int> get goal => Point(cols - 1, rows - 1);

  bool inside(Point<int> p) => p.x >= 0 && p.y >= 0 && p.x < cols && p.y < rows;

  bool eastOpen(int c, int r) => (_open[c][r] & 1) != 0;
  bool southOpen(int c, int r) => (_open[c][r] & 2) != 0;

  /// True when a and b are next to each other with no wall between them.
  bool connected(Point<int> a, Point<int> b) {
    if (!inside(a) || !inside(b)) return false;
    if (a.y == b.y && (a.x - b.x).abs() == 1) return eastOpen(min(a.x, b.x), a.y);
    if (a.x == b.x && (a.y - b.y).abs() == 1) return southOpen(a.x, min(a.y, b.y));
    return false;
  }

  List<Point<int>> neighbours(Point<int> p) => [
    for (final d in const [Point(1, 0), Point(-1, 0), Point(0, 1), Point(0, -1)])
      if (connected(p, Point(p.x + d.x, p.y + d.y))) Point(p.x + d.x, p.y + d.y),
  ];

  /// Shortest open route from a to b (both ends included), or null when it is
  /// longer than [maxSteps] or would pass through [avoid].
  List<Point<int>>? route(Point<int> a, Point<int> b, {int maxSteps = 1 << 20, Set<Point<int>> avoid = const {}}) {
    final prev = <Point<int>, Point<int>?>{a: null};
    var frontier = [a];
    for (var step = 0; step < maxSteps && frontier.isNotEmpty; step++) {
      final next = <Point<int>>[];
      for (final p in frontier) {
        for (final q in neighbours(p)) {
          if (prev.containsKey(q) || (avoid.contains(q) && q != b)) continue;
          prev[q] = p;
          if (q == b) {
            final out = <Point<int>>[q];
            Point<int>? c = p;
            while (c != null) {
              out.add(c);
              c = prev[c];
            }
            return out.reversed.toList();
          }
          next.add(q);
        }
      }
      frontier = next;
    }
    return a == b ? [a] : null;
  }

  List<Point<int>> get solution => route(start, goal)!;
}

/// The line Raef's finger draws through a maze. Forgiving: a fast finger that
/// skips a few cells still follows the corridor, going back rubs the line out,
/// and only a real push through a wall counts as a bump.
class MazeWalk {
  MazeWalk(this.maze) : path = [maze.start];
  final Maze maze;
  final List<Point<int>> path;
  int bumps = 0;
  Point<int>? _lastBump;

  Point<int> get head => path.last;
  bool get done => head == maze.goal;

  /// The finger is over [cell]. Returns true when it pushed into a wall
  /// (a new bump).
  bool moveTo(Point<int> cell) {
    if (done || !maze.inside(cell) || cell == head) return false;
    final back = path.indexOf(cell);
    if (back >= 0) {
      path.removeRange(back + 1, path.length);
      _lastBump = null;
      return false;
    }
    final r = maze.route(head, cell, maxSteps: 3, avoid: path.toSet());
    if (r != null) {
      path.addAll(r.skip(1));
      _lastBump = null;
      return false;
    }
    // Only next-door cells behind a wall count as a bump, once per cell.
    final nextDoor = (cell.x - head.x).abs() + (cell.y - head.y).abs() == 1;
    if (nextDoor && cell != _lastBump) {
      _lastBump = cell;
      bumps++;
      return true;
    }
    return false;
  }

  void reset() {
    path
      ..clear()
      ..add(maze.start);
    _lastBump = null;
  }

  /// 3 stars for 0-2 bumps, 2 for 3-6, otherwise 1 (never fails).
  int get stars => bumps <= 2 ? 3 : (bumps <= 6 ? 2 : 1);
}

// ------------------------------------------------------------------ tracing

class Glyph {
  final double w;
  final List<List<Offset>> strokes;
  Glyph(this.w, this.strokes);
}

class StrokeFont {
  final double height;
  final double gap;
  final Map<String, Glyph> letters;
  const StrokeFont(this.height, this.gap, this.letters);
  static const empty = StrokeFont(100, 16, {});

  factory StrokeFont.fromJson(Map<String, dynamic> j) {
    final out = <String, Glyph>{};
    (j['letters'] as Map).forEach((k, v) {
      final m = (v as Map).cast<String, dynamic>();
      out[k as String] = Glyph((m['w'] as num).toDouble(), [
        for (final s in m['strokes'] as List)
          [for (final p in s as List) Offset(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble())],
      ]);
    });
    return StrokeFont((j['height'] as num?)?.toDouble() ?? 100, (j['gap'] as num?)?.toDouble() ?? 16, out);
  }

  /// Lays [text] out left to right. Returns the strokes in writing order (in
  /// font units) and the total width.
  (List<List<Offset>>, double) layout(String text) {
    final strokes = <List<Offset>>[];
    var x = 0.0;
    for (final ch in text.toUpperCase().split('')) {
      final g = letters[ch];
      if (g == null) {
        x += height * 0.4 + gap;
        continue;
      }
      for (final s in g.strokes) {
        strokes.add([for (final p in s) p + Offset(x, 0)]);
      }
      x += g.w + gap;
    }
    return (strokes, max(0, x - gap));
  }
}

/// Points along [pts] spaced about [step] apart.
List<Offset> resample(List<Offset> pts, double step) {
  if (pts.length < 2) return List.of(pts);
  final out = <Offset>[pts.first];
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final n = max(1, ((b - a).distance / step).ceil());
    for (var k = 1; k <= n; k++) {
      out.add(Offset.lerp(a, b, k / n)!);
    }
  }
  return out;
}

class TraceItem {
  final String id;
  final String lang;
  final int level;
  final String text;
  final String word;
  final String pic;
  final String say;
  final String sayWord;

  TraceItem.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      lang = j['lang'] as String? ?? 'ms',
      level = (j['level'] as num?)?.toInt() ?? 1,
      text = j['text'] as String,
      word = j['word'] as String? ?? j['text'] as String,
      pic = j['pic'] as String? ?? '',
      say = j['say'] as String? ?? (j['text'] as String).toLowerCase(),
      sayWord = j['sayWord'] as String? ?? (j['word'] as String? ?? '').toLowerCase();
}

enum TraceEvent { none, started, strokeDone, slipped, allDone }

/// Follows the finger along the strokes of a word, one stroke at a time, in
/// order. Points are in font units. Going a bit off the line is fine; going
/// far off lets that stroke fade back so it can be tried again.
class TraceTracker {
  TraceTracker(List<List<Offset>> strokes, {this.tolerance = 17}) : strokes = [for (final s in strokes) resample(s, 3)];

  final List<List<Offset>> strokes;
  double tolerance;
  int stroke = 0;
  int progress = 0; // index reached on the current stroke
  bool active = false;
  int slips = 0;

  bool get done => stroke >= strokes.length;
  List<Offset> get current => strokes[stroke];

  TraceEvent down(Offset p) {
    if (done) return TraceEvent.none;
    active = false;
    // Start anywhere in the first few points of the stroke.
    for (var i = 0; i < min(5, current.length); i++) {
      if ((current[i] - p).distance <= tolerance * 1.6) {
        active = true;
        progress = i;
        return TraceEvent.started;
      }
    }
    return TraceEvent.none;
  }

  TraceEvent move(Offset p) {
    if (done) return TraceEvent.none;
    if (!active) {
      // Carrying straight on from the last stroke into this one is fine.
      return (current.first - p).distance <= tolerance * 1.2 ? down(p) : TraceEvent.none;
    }
    final pts = current;
    var best = -1;
    var bestD = double.infinity;
    final end = min(pts.length - 1, progress + 14);
    for (var i = progress; i <= end; i++) {
      final d = (pts[i] - p).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (bestD <= tolerance) {
      if (best > progress) progress = best;
      if (progress >= pts.length - 2) return _finishStroke();
      return TraceEvent.none;
    }
    if (bestD > tolerance * 2.4) {
      active = false;
      final wasGoing = progress > pts.length * 0.15;
      progress = 0;
      if (wasGoing) {
        slips++;
        return TraceEvent.slipped;
      }
    }
    return TraceEvent.none;
  }

  TraceEvent up() {
    if (done || !active) return TraceEvent.none;
    active = false;
    final pts = current;
    if (progress >= pts.length * 0.85) return _finishStroke();
    final wasGoing = progress > pts.length * 0.2;
    progress = 0;
    if (wasGoing) {
      slips++;
      return TraceEvent.slipped;
    }
    return TraceEvent.none;
  }

  TraceEvent _finishStroke() {
    active = false;
    progress = 0;
    stroke++;
    return done ? TraceEvent.allDone : TraceEvent.strokeDone;
  }

  void restart() {
    stroke = 0;
    progress = 0;
    active = false;
  }
}

// ------------------------------------------------------------------ jigsaw

class JigsawLevel {
  final int level;
  final dynamic name;
  final int cols;
  final int rows;
  final double ghost; // opacity of the picture under the tray
  JigsawLevel.fromJson(Map<String, dynamic> j)
    : level = (j['level'] as num).toInt(),
      name = j['name'],
      cols = (j['cols'] as num).toInt(),
      rows = (j['rows'] as num).toInt(),
      ghost = (j['ghost'] as num?)?.toDouble() ?? 0.2;
}

class JigsawDef {
  final String id;
  final int level;
  final String image; // asset path under assets/
  final dynamic title;
  final int seed;
  JigsawDef.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      level = (j['level'] as num?)?.toInt() ?? 1,
      image = j['image'] as String,
      title = j['title'],
      seed = (j['seed'] as num?)?.toInt() ?? 1;
}

/// How a picture is cut: which way every inside edge's tab points. The same
/// seed always gives the same cut. Pieces never rotate.
class JigsawCut {
  final int cols;
  final int rows;

  /// vEdge[c][r]: edge right of piece (c, r). +1 = tab sticks out to the right.
  final List<List<int>> vEdge;

  /// hEdge[c][r]: edge below piece (c, r). +1 = tab sticks out downwards.
  final List<List<int>> hEdge;

  JigsawCut._(this.cols, this.rows, this.vEdge, this.hEdge);

  factory JigsawCut(int cols, int rows, int seed) {
    var s = seed % 2147483647;
    if (s <= 0) s += 2147483646;
    int flip() {
      s = (s * 48271) % 2147483647;
      return ((s >> 4) & 1) == 0 ? 1 : -1;
    }

    final v = List.generate(cols, (_) => List.generate(rows, (_) => flip()));
    final h = List.generate(cols, (_) => List.generate(rows, (_) => flip()));
    return JigsawCut._(cols, rows, v, h);
  }

  int count() => cols * rows;

  /// Edge signs of piece (c, r): top, right, bottom, left. +1 = tab out, -1 = hole, 0 = flat border.
  (int, int, int, int) sides(int c, int r) => (
    r == 0 ? 0 : -hEdge[c][r - 1],
    c == cols - 1 ? 0 : vEdge[c][r],
    r == rows - 1 ? 0 : hEdge[c][r],
    c == 0 ? 0 : -vEdge[c - 1][r],
  );

  /// Tab size for a cell.
  static double tabFor(Size cell) => min(cell.width, cell.height) * 0.24;

  /// Outline of piece (c, r) for cells of [cell] size, with the cell's top
  /// left corner at [origin] (leave room for tabs around it).
  Path piecePath(int c, int r, Size cell, Offset origin) {
    final (t, rt, b, l) = sides(c, r);
    final k = tabFor(cell);
    final w = cell.width, h = cell.height;
    final p = Path()..moveTo(origin.dx, origin.dy);
    void edge(Offset a, Offset dir, double len, Offset out, int sign) {
      Offset pt(double tt, double hh) => a + dir * (tt * len) + out * (hh * k * sign);
      if (sign == 0) {
        final e = pt(1, 0);
        p.lineTo(e.dx, e.dy);
        return;
      }
      void cub(List<double> v) {
        final p1 = pt(v[0], v[1]), p2 = pt(v[2], v[3]), p3 = pt(v[4], v[5]);
        p.cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);
      }

      final s0 = pt(0.36, 0);
      p.lineTo(s0.dx, s0.dy);
      cub([0.42, 0.0, 0.44, 0.30, 0.38, 0.55]);
      cub([0.30, 1.0, 0.70, 1.0, 0.62, 0.55]);
      cub([0.56, 0.30, 0.58, 0.0, 0.64, 0.0]);
      final e = pt(1, 0);
      p.lineTo(e.dx, e.dy);
    }

    edge(origin, const Offset(1, 0), w, const Offset(0, -1), t);
    edge(origin + Offset(w, 0), const Offset(0, 1), h, const Offset(1, 0), rt);
    edge(origin + Offset(w, h), const Offset(-1, 0), w, const Offset(0, 1), b);
    edge(origin + Offset(0, h), const Offset(0, -1), h, const Offset(-1, 0), l);
    return p..close();
  }
}

// ------------------------------------------------------------------ word search

class WordSpot {
  final String word;
  final String pic;
  final String say;
  final int row;
  final int col;
  final bool down; // false = left to right
  WordSpot.fromJson(Map<String, dynamic> j)
    : word = j['w'] as String,
      pic = j['pic'] as String? ?? '',
      say = j['say'] as String? ?? (j['w'] as String).toLowerCase(),
      row = (j['r'] as num).toInt(),
      col = (j['c'] as num).toInt(),
      down = j['dir'] == 'v';

  List<(int, int)> get cells => [for (var i = 0; i < word.length; i++) down ? (row + i, col) : (row, col + i)];
}

class WordSearchDef {
  final String id;
  final String lang;
  final int level;
  final List<String> grid; // rows of letters
  final List<WordSpot> words;
  WordSearchDef.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      lang = j['lang'] as String? ?? 'ms',
      level = (j['level'] as num?)?.toInt() ?? 1,
      grid = [for (final r in j['grid'] as List) r as String],
      words = [for (final w in j['words'] as List) WordSpot.fromJson((w as Map).cast<String, dynamic>())];

  int get size => grid.length;
  String at(int r, int c) => grid[r][c];

  /// The word whose cells are exactly the straight line from a to b (either
  /// end first), or null.
  WordSpot? match((int, int) a, (int, int) b) {
    for (final w in words) {
      final cs = w.cells;
      if ((cs.first == a && cs.last == b) || (cs.first == b && cs.last == a)) return w;
    }
    return null;
  }
}

/// Straight line of cells from [a] towards [b], snapped to → or ↓ (or ← / ↑
/// while the finger is still moving), whichever axis the finger moved more.
List<(int, int)> snapLine((int, int) a, (int, int) b) {
  final dr = b.$1 - a.$1, dc = b.$2 - a.$2;
  if (dr.abs() >= dc.abs()) {
    final s = dr >= 0 ? 1 : -1;
    return [for (var i = 0; i <= dr.abs(); i++) (a.$1 + i * s, a.$2)];
  }
  final s = dc >= 0 ? 1 : -1;
  return [for (var i = 0; i <= dc.abs(); i++) (a.$1, a.$2 + i * s)];
}

// ------------------------------------------------------------------ the packs

// ---------------------------------------------------------------- shadow match

class ShadowLevel {
  final int level;
  final dynamic name;
  final double size; // item size as a fraction of the picture height
  final bool glow; // soft coloured outline around the shadows (Tahap 1)
  ShadowLevel.fromJson(Map<String, dynamic> j)
    : level = (j['level'] as num).toInt(),
      name = j['name'],
      size = (j['size'] as num?)?.toDouble() ?? 0.25,
      glow = j['glow'] as bool? ?? false;
}

class ShadowItem {
  final String emoji;
  final String ms;
  final String en;
  final double x; // centre, fraction of the picture width
  final double y; // centre, fraction of the picture height
  final int tilt; // starting turn of the piece in degrees (multiple of 45); 0 = upright
  ShadowItem.fromJson(Map<String, dynamic> j)
    : emoji = j['e'] as String,
      ms = j['ms'] as String,
      en = j['en'] as String,
      x = (j['x'] as num).toDouble(),
      y = (j['y'] as num).toDouble(),
      tilt = (j['tilt'] as num?)?.toInt() ?? 0;

  String word(String lang) => lang == 'en' ? en : ms;
}

class ShadowDef {
  final String id;
  final int level;
  final String scene; // assets/images/shadow/<scene>.webp
  final dynamic title;
  final List<ShadowItem> items;
  final bool dark; // night picture: shadows sit on a bright patch
  ShadowDef.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      dark = j['dark'] == true,
      level = (j['level'] as num?)?.toInt() ?? 1,
      scene = j['scene'] as String,
      title = j['title'],
      items = [for (final e in j['items'] as List) ShadowItem.fromJson((e as Map).cast<String, dynamic>())];

  String get image => 'assets/images/shadow/$scene.webp';
}

/// Turns needed: pieces turn clockwise 45° per tap. Returns the angle difference in (-180, 180].
int angleDiff(int a, int b) {
  var d = (a - b) % 360;
  if (d > 180) d -= 360;
  return d;
}

class PuzzleLevel {
  final int level;
  final dynamic name;
  PuzzleLevel(this.level, this.name);
  static List<PuzzleLevel> listFrom(dynamic l) => [
    for (final m in (l as List? ?? const [])) PuzzleLevel(((m as Map)['level'] as num).toInt(), m['name']),
  ];
}

class Puzzles {
  final List<PuzzleLevel> mazeLevels;
  final List<MazeDef> mazes;
  final StrokeFont font;
  final List<PuzzleLevel> traceLevels;
  final List<TraceItem> traces;
  final int traceRounds;
  final List<JigsawLevel> jigsawLevels;
  final List<JigsawDef> jigsaws;
  final List<PuzzleLevel> wordLevels;
  final List<WordSearchDef> wordSearches;
  final List<ShadowLevel> shadowLevels;
  final List<ShadowDef> shadows;

  const Puzzles({
    this.mazeLevels = const [],
    this.mazes = const [],
    this.font = StrokeFont.empty,
    this.traceLevels = const [],
    this.traces = const [],
    this.traceRounds = 3,
    this.jigsawLevels = const [],
    this.jigsaws = const [],
    this.wordLevels = const [],
    this.wordSearches = const [],
    this.shadowLevels = const [],
    this.shadows = const [],
  });

  ShadowLevel? shadowLevel(int level) {
    for (final l in shadowLevels) {
      if (l.level == level) return l;
    }
    return null;
  }

  JigsawLevel? jigsawLevel(int level) {
    for (final l in jigsawLevels) {
      if (l.level == level) return l;
    }
    return null;
  }

  /// Word searches for a language (Chinese gets the Malay ones for now).
  List<WordSearchDef> wordSearchesFor(String lang) {
    final l = wordSearches.where((w) => w.lang == lang).toList();
    return l.isNotEmpty ? l : wordSearches.where((w) => w.lang == 'ms').toList();
  }

  static const empty = Puzzles();

  /// Tracing items for a language. Languages with none (Chinese for now) get the Malay ones.
  List<TraceItem> tracesFor(String lang) {
    final l = traces.where((t) => t.lang == lang).toList();
    return l.isNotEmpty ? l : traces.where((t) => t.lang == 'ms').toList();
  }

  static dynamic levelNameOf(List<PuzzleLevel> levels, int level) {
    for (final l in levels) {
      if (l.level == level) return l.name;
    }
    return '$level';
  }
}
