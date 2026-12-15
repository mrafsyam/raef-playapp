import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/core/content_repo.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/version.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'package:raef_playapp/games/registry.dart';
import 'package:raef_playapp/home_screen.dart';
import 'package:raef_playapp/core/splashes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every content pack is valid', () async {
    final adv = await ContentRepo.load();
    expect(adv.stops, isNotEmpty);
    final assets = <String>[];
    void visual(dynamic v, String where) {
      final x = Visual.fromJson(v);
      if (x.image != null) assets.add(x.image!);
      if (x.svg != null) assets.add(x.svg!);
      final hasSomething =
          x.text != null ||
          x.emoji != null ||
          x.image != null ||
          x.svg != null ||
          x.color != null ||
          x.shape != null ||
          x.money != null ||
          x.clock != null ||
          x.listen;
      expect(hasSomething, isTrue, reason: 'empty visual in $where');
    }

    for (final p in adv.packs.values) {
      if (p.template == 'test') {
        for (final s in p.raw['sources'] as List) {
          expect(adv.packs.containsKey((s as Map)['pack']), isTrue, reason: '${p.id} source');
        }
        continue;
      }
      expect(templates.containsKey(p.template), isTrue, reason: '${p.id}: unknown template ${p.template}');
      expect(p.items, isNotEmpty, reason: p.id);
      for (final (i, it) in p.items.indexed) {
        final where = '${p.id}#$i';
        switch (p.template) {
          case 'pick':
            final opts = it['options'] as List;
            expect(opts.length, greaterThanOrEqualTo(2), reason: where);
            final a = (it['answer'] as num).toInt();
            expect(a >= 0 && a < opts.length, isTrue, reason: where);
            visual(it['prompt'], where);
            for (final o in opts) {
              visual(o, where);
            }
            final keys = opts.map((o) => Visual.fromJson(o).key('en')).toSet();
            expect(keys.length, opts.length, reason: 'duplicate options in $where');
          case 'pick_many':
            final opts = it['options'] as List;
            final ans = (it['answers'] as List).map((e) => (e as num).toInt()).toSet();
            expect(ans, isNotEmpty, reason: where);
            expect(ans.every((a) => a >= 0 && a < opts.length), isTrue, reason: where);
            expect(ans.length, lessThan(opts.length), reason: where);
            visual(it['prompt'], where);
            for (final o in opts) {
              visual(o, where);
            }
            final keys = opts.map((o) => Visual.fromJson(o).key('en')).toSet();
            expect(keys.length, opts.length, reason: 'duplicate options in $where');
          case 'build_word':
            final parts = it['parts'] as List;
            expect(parts, isNotEmpty, reason: where);
            visual(it['visual'], where);
          case 'match':
            final pairs = it['pairs'] as List;
            expect(pairs.length, greaterThanOrEqualTo(2), reason: where);
            for (final pr in pairs) {
              visual((pr as List)[0], where);
              visual(pr[1], where);
            }
          case 'map':
            final mapJson = jsonDecode(File('assets/${p.raw['map']}').readAsStringSync()) as Map;
            final ids = (mapJson['regions'] as List).map((r) => (r as Map)['id']).toSet();
            expect(ids.contains(it['target']), isTrue, reason: '$where target ${it['target']}');
            if (it['hint'] != null) visual(it['hint'], where);
        }
      }
    }
    for (final a in assets.toSet()) {
      expect(File('assets/$a').existsSync(), isTrue, reason: 'missing asset $a');
    }
    for (final s in adv.stops) {
      for (final g in s.games) {
        expect(adv.packs.containsKey(g), isTrue, reason: '${s.id} -> $g');
      }
    }
  });

  test('resolveText picks the language', () {
    expect(resolveText({'ms': 'merah', 'en': 'red', 'zh': '红色'}, 'zh'), '红色');
    expect(resolveText('Rusa', 'en'), 'Rusa');
    expect(resolveSpeech('Rusa', 'en', 'ms')!.lang, 'ms');
    expect(resolveSpeech({'ms': 'a', 'en': 'b'}, 'en', 'ms')!.lang, 'en');
  });

  test('gifts: 3 offered, skipped ones come back, legendary later', () async {
    final adv = await ContentRepo.load();
    expect(adv.gifts.length, greaterThanOrEqualTo(19));
    final ids = adv.gifts.map((g) => g.id).toSet();
    expect(ids.length, adv.gifts.length, reason: 'gift ids are unique');
    for (final g in adv.gifts) {
      expect(g.place != null || g.wear != null, isTrue, reason: g.id);
      if (g.image != null) expect(File('assets/${g.image}').existsSync(), isTrue, reason: g.id);
      expect(resolveText(g.info, 'ms'), isNotEmpty, reason: '${g.id} info line');
      expect(resolveText(g.info, 'en'), isNotEmpty, reason: '${g.id} info line');
      for (final l in [...(g.wear?['layers'] as List? ?? const []), ...(g.wear?['altLayers'] as List? ?? const [])]) {
        expect(File('assets/${l['img']}').existsSync(), isTrue, reason: g.id);
      }
    }
    // 4 places, each with its own background and a fair share of gifts
    final places = adv.places.map((p) => p.id).toSet();
    expect(adv.places.length, 4);
    for (final p in adv.places) {
      expect(File('assets/${p.bg}').existsSync(), isTrue, reason: p.id);
      expect(ids.contains(p.icon), isTrue, reason: '${p.id} icon');
      final n = adv.gifts.where((g) => g.placeId == p.id).length;
      expect(n, inInclusiveRange(8, 18), reason: '${p.id} has $n gifts');
    }
    for (final g in adv.gifts.where((g) => g.place != null)) {
      expect(places.contains(g.placeId), isTrue, reason: '${g.id} stands in a known place');
    }
  });

  test('version shown in settings matches pubspec', () {
    final m = RegExp(r'^version: ([0-9.]+)\+', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(m?.group(1), kAppVersion);
  });

  test('celebrate poses and right-answer sounds exist', () {
    for (final (asset, _) in celebratePoses) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
    for (final s in correctSounds) {
      expect(File('assets/sounds/${s.name}.wav').existsSync(), isTrue, reason: s.name);
    }
  });

  test('background music: 6 tracks exist and rotate without repeats', () {
    expect(musicTracks.length, 6);
    for (final t in musicTracks) {
      expect(File('assets/sounds/$t').existsSync(), isTrue, reason: t);
    }
    expect(nextTrack(null), 'music.ogg');
    var last = 'music.ogg';
    for (var i = 0; i < 50; i++) {
      final n = nextTrack(last);
      expect(n, isNot(last));
      last = n;
    }
  });

  test('every Baca Buku book is valid', () async {
    final lib = await ContentRepo.loadLibrary();
    expect(lib.books, isNotEmpty);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final b in lib.books) {
      expect(b.level, inInclusiveRange(1, 3), reason: b.id);
      expect(b.pages, isNotEmpty, reason: b.id);
      final langs = (b.title as Map).keys.cast<String>().toList();
      expect(File('assets/${b.cover}').existsSync(), isTrue, reason: '${b.id} cover');
      for (final (i, p) in b.pages.indexed) {
        expect(File('assets/${p.image}').existsSync(), isTrue, reason: '${b.id} page ${i + 1}');
        final dir = p.image!.substring(0, p.image!.lastIndexOf('/') + 1);
        expect(pubspec.contains('assets/$dir'), isTrue, reason: 'pubspec lists assets/$dir');
        for (final l in langs) {
          final t = resolveText(p.text, l);
          expect((p.text as Map).containsKey(l), isTrue, reason: '${b.id} page ${i + 1} has no $l text');
          // Raf's rule: one short sentence a page, at most 5 words, so the child reads it.
          expect(t.split(RegExp(r'\s+')).length, lessThanOrEqualTo(5), reason: '${b.id} p${i + 1}: $t');
          expect(RegExp(r'[.!?]"?\s+["A-Z]').hasMatch(t), isFalse, reason: '${b.id} p${i + 1} has 2 sentences: $t');
        }
      }
      for (final q in b.questions) {
        final opts = q['options'] as List;
        final prompt = Visual.fromJson(q['prompt']);
        if (prompt.image != null) expect(File('assets/${prompt.image}').existsSync(), isTrue, reason: prompt.image);
        expect((q['answer'] as num).toInt(), inInclusiveRange(0, opts.length - 1), reason: b.id);
        for (final o in opts) {
          final v = Visual.fromJson(o);
          if (v.image != null) expect(File('assets/${v.image}').existsSync(), isTrue, reason: v.image);
        }
      }
    }
  });

  test('home tile pictures exist', () {
    for (final a in subApps) {
      expect(File(a.image).existsSync(), isTrue, reason: a.image);
    }
  });

  test('every splash is complete and every pack has one', () async {
    final adv = await ContentRepo.load();
    await Splashes.I.load();
    expect(Splashes.I.loaded, isTrue);
    for (final sp in Splashes.I.all) {
      for (final l in ['ms', 'en', 'zh']) {
        expect(sp.title[l], isNotNull, reason: '${sp.id} title $l');
      }
    }
    for (final id in [
      'start',
      'place',
      'ujian',
      'maze',
      'wordsearch',
      'jigsaw',
      'shadow',
      ...subApps.map((a) => a.splash),
    ]) {
      expect(Splashes.I.byId(id), isNotNull, reason: 'splash $id');
    }
    final j = jsonDecode(File('assets/content/splashes.json').readAsStringSync()) as Map<String, dynamic>;
    final packs = (j['packs'] as Map).cast<String, String>();
    for (final p in adv.packs.values) {
      if (p.template != 'test') expect(packs.containsKey(p.id), isTrue, reason: 'no splash for pack ${p.id}');
      expect(Splashes.I.forPack(p), isNotNull, reason: p.id);
    }
  });
}
