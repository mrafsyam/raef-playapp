import 'dart:convert';

import 'package:flutter/services.dart';

import 'books.dart';
import 'models.dart';
import 'puzzles.dart';

/// Loads the adventure (stops) and every content pack listed in it.
/// To add content: drop a new pack JSON into assets/content/packs/ and list
/// its id in a stop's "games" in assets/content/adventure.json.
class ContentRepo {
  static Future<Adventure> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final adv = jsonDecode(await b.loadString('assets/content/adventure.json')) as Map<String, dynamic>;
    final stops = (adv['stops'] as List).map((e) => Stop.fromJson((e as Map).cast<String, dynamic>())).toList();
    final ids = <String>{for (final s in stops) ...s.games};
    final packs = <String, Pack>{};
    for (final id in ids) {
      final j = jsonDecode(await b.loadString('assets/content/packs/$id.json')) as Map<String, dynamic>;
      packs[id] = Pack.fromJson(j);
    }
    // Packs referenced by a test pack must be loaded too.
    for (final p in packs.values.toList()) {
      for (final s in (p.raw['sources'] as List? ?? const [])) {
        final sid = (s as Map)['pack'] as String;
        if (!packs.containsKey(sid)) {
          final j = jsonDecode(await b.loadString('assets/content/packs/$sid.json')) as Map<String, dynamic>;
          packs[sid] = Pack.fromJson(j);
        }
      }
    }
    var gifts = <Gift>[];
    var places = <GiftPlace>[];
    try {
      final g = jsonDecode(await b.loadString('assets/content/gifts.json')) as Map<String, dynamic>;
      gifts = (g['gifts'] as List).map((e) => Gift.fromJson((e as Map).cast<String, dynamic>())).toList();
      places = ((g['places'] as List?) ?? const [])
          .map((e) => GiftPlace.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {}
    return Adventure(stops, packs, gifts, places);
  }

  /// Loads the Baca Buku shelf (assets/content/books/index.json and each book).
  static Future<Library> loadLibrary({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    try {
      final idx = jsonDecode(await b.loadString('assets/content/books/index.json')) as Map<String, dynamic>;
      final levels = ((idx['levels'] as List?) ?? const [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .map((m) => BookLevel((m['level'] as num).toInt(), m['name']))
          .toList();
      final books = <Book>[];
      for (final id in (idx['books'] as List? ?? const [])) {
        final j = jsonDecode(await b.loadString('assets/content/books/$id.json')) as Map<String, dynamic>;
        if (j['ready'] == false) continue; // pictures not done yet: kept off the shelf
        books.add(Book.fromJson(j));
      }
      return Library(levels, books);
    } catch (_) {
      return Library.empty;
    }
  }

  /// Loads Brain Teaser mazes and Jom Tulis tracing (assets/content/puzzles).
  static Future<Puzzles> loadPuzzles({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    Future<Map<String, dynamic>?> get(String f) async {
      try {
        return jsonDecode(await b.loadString('assets/content/puzzles/$f')) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }

    final m = await get('mazes.json');
    final l = await get('letters.json');
    final t = await get('tracing.json');
    final j = await get('jigsaw.json');
    final w = await get('wordsearch.json');
    final sh = await get('shadows.json');
    return Puzzles(
      mazeLevels: PuzzleLevel.listFrom(m?['levels']),
      mazes: [for (final e in (m?['mazes'] as List? ?? const [])) MazeDef.fromJson((e as Map).cast<String, dynamic>())],
      font: l == null ? StrokeFont.empty : StrokeFont.fromJson(l),
      traceLevels: PuzzleLevel.listFrom(t?['levels']),
      traces: [
        for (final e in (t?['items'] as List? ?? const [])) TraceItem.fromJson((e as Map).cast<String, dynamic>()),
      ],
      traceRounds: (t?['rounds'] as num?)?.toInt() ?? 3,
      jigsawLevels: [
        for (final e in (j?['levels'] as List? ?? const [])) JigsawLevel.fromJson((e as Map).cast<String, dynamic>()),
      ],
      jigsaws: [
        for (final e in (j?['puzzles'] as List? ?? const [])) JigsawDef.fromJson((e as Map).cast<String, dynamic>()),
      ],
      wordLevels: PuzzleLevel.listFrom(w?['levels']),
      wordSearches: [
        for (final e in (w?['puzzles'] as List? ?? const []))
          WordSearchDef.fromJson((e as Map).cast<String, dynamic>()),
      ],
      shadowLevels: [
        for (final e in (sh?['levels'] as List? ?? const [])) ShadowLevel.fromJson((e as Map).cast<String, dynamic>()),
      ],
      shadows: [
        for (final e in (sh?['puzzles'] as List? ?? const [])) ShadowDef.fromJson((e as Map).cast<String, dynamic>()),
      ],
    );
  }
}
