import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/phone_volume.dart';
import 'package:raef_playapp/core/content_repo.dart';
import 'package:raef_playapp/home_screen.dart';
import 'package:raef_playapp/apps/baca_buku/shelf_screen.dart';
import 'package:raef_playapp/apps/baca_buku/reader_screen.dart';
import 'package:raef_playapp/apps/baca_buku/book_done_screen.dart';
import 'package:raef_playapp/screens/gift_screens.dart';
import 'package:raef_playapp/apps/quick_game/adventure_screen.dart';
import 'package:raef_playapp/screens/game_screen.dart';
import 'package:raef_playapp/apps/quick_game/intro_screen.dart';
import 'package:raef_playapp/apps/quick_game/result_screen.dart';
import 'package:raef_playapp/screens/settings_screen.dart';
import 'package:raef_playapp/apps/quick_game/stop_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state({bool unlockAll = true, Map<String, Object> extra = const {}}) async {
  SharedPreferences.setMockInitialValues({
    'introSeen': true,
    'unlockAll': unlockAll,
    'voice': false,
    'sfx': false,
    'music': false,
    ...extra,
  });
  final prefs = await SharedPreferences.getInstance();
  final adv = await ContentRepo.load();
  final lib = await ContentRepo.loadLibrary();
  return AppState(prefs, adv, lib);
}

Widget _wrap(AppState s, Widget child) => AppScope(
  state: s,
  child: MaterialApp(home: child),
);

void main() {
  // Landscape only: small phone, big phone, tablet.
  for (final size in [const Size(760, 340), const Size(915, 412), const Size(1280, 800)]) {
    testWidgets('screens render at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = await t.runAsync(() => _state());
      await t.pumpWidget(_wrap(s!, const HomeScreen()));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      for (final lang in ['ms', 'en', 'zh']) {
        s.lang = lang;
        await t.pumpWidget(_wrap(s, ShelfScreen(key: UniqueKey())));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: 'shelf $lang at $size');
      }
      s.lang = 'ms';
      for (final b in s.library.books) {
        await t.pumpWidget(_wrap(s, ReaderScreen(key: UniqueKey(), book: b)));
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull, reason: '${b.id} reader at $size');
        await t.pumpWidget(_wrap(s, GameScreen(key: UniqueKey(), pack: b.questionPack('ms'))));
        await t.pump(const Duration(milliseconds: 600));
        expect(t.takeException(), isNull, reason: '${b.id} questions at $size');
        await t.pumpWidget(_wrap(s, BookDoneScreen(key: UniqueKey(), book: b, stars: 3)));
        await t.pump(const Duration(seconds: 3));
        expect(t.takeException(), isNull, reason: '${b.id} done at $size');
      }
      await t.pumpWidget(_wrap(s, const AdventureScreen()));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      await t.pumpWidget(_wrap(s, const IntroScreen()));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      s.gifts = s.adventure.gifts.take(12).map((g) => g.id).toList();
      for (final w in [
        ResultScreen(pack: s.adventure.packs['ujian_mini']!, stars: 3, score: 9, total: 10),
        ResultScreen(pack: s.adventure.packs['kira']!, stars: 2, score: 5, total: 6),
        const SettingsScreen(),
        const CollectionScreen(),
        const GiftPickScreen(),
      ]) {
        await t.pumpWidget(_wrap(s, w));
        await t.pump(const Duration(seconds: 3));
        expect(t.takeException(), isNull, reason: '$w at $size');
      }
      for (final stop in s.adventure.stops) {
        await t.pumpWidget(_wrap(s, StopScreen(key: UniqueKey(), stop: stop)));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        for (final g in stop.games) {
          await t.pumpWidget(_wrap(s, GameScreen(key: UniqueKey(), pack: s.adventure.packs[g]!)));
          await t.pump(const Duration(milliseconds: 600));
          await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await t.pump(const Duration(milliseconds: 600));
          expect(t.takeException(), isNull, reason: '$g at $size');
        }
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('home in a game asks before leaving', (t) async {
    t.view.physicalSize = const Size(800, 360);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await t.runAsync(() => _state());
    await t.pumpWidget(_wrap(s!, GameScreen(pack: s.adventure.packs['kira']!)));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.byIcon(Icons.home_rounded).first);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(QuitDialog), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  test('book reader holds the music off; volume buttons step and stop at the ends', () async {
    expect(Sound.I.musicHeld, isFalse);
    Sound.I.holdMusic();
    Sound.I.holdMusic();
    Sound.I.releaseMusic();
    expect(Sound.I.musicHeld, isTrue);
    Sound.I.releaseMusic();
    expect(Sound.I.musicHeld, isFalse);
    final v = PhoneVolume.I;
    await v.step(1);
    expect(v.level, 10);
    for (var i = 0; i < 12; i++) {
      await v.step(-1);
    }
    expect(v.level, 0);
    await v.step(1);
    expect(v.fraction, closeTo(0.1, 1e-9));
  });

  test('next game: first unplayed game in an open place', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await _state(unlockAll: false);
    final first = s.adventure.stops.first;
    expect(s.nextGame?.pack.id, first.games.first);
    s.recordStars(first.games.first, 3);
    expect(s.nextGame?.pack.id, first.games[1]);
  });

  test('voice speed slider: middle keeps recordings at 1x, ends are 0.8x and 1.2x', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await _state();
    expect(s.speechRate, AppState.defaultSpeechRate);
    expect(s.clipRate, closeTo(1.0, 1e-9));
    s.setSpeechRate(AppState.minSpeechRate);
    expect(s.clipRate, closeTo(0.8, 1e-9));
    s.setSpeechRate(AppState.maxSpeechRate);
    expect(s.clipRate, closeTo(1.2, 1e-9));
    expect((AppState.minSpeechRate + AppState.maxSpeechRate) / 2, closeTo(AppState.defaultSpeechRate, 1e-9));
  });

  test('books unlock level by level and earn 2 gift stars each', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await _state(unlockAll: false);
    s.lang = 'ms';
    final books = s.library.forLang('ms');
    final levels = {for (final b in books) b.level}.toList()..sort();
    expect(s.levelOpen(levels.first, 'ms'), isTrue);
    if (levels.length > 1) expect(s.levelOpen(levels[1], 'ms'), isFalse);
    final giftsBefore = s.giftsEarned;
    final opened = <int>[];
    for (final b in books.where((b) => b.level == levels.first)) {
      opened.addAll(s.recordBook(b.id, 2));
    }
    if (levels.length > 1) {
      expect(opened, contains(levels[1]));
      expect(s.levelOpen(levels[1], 'ms'), isTrue);
    }
    // a level a child already reads stays open when new books land in a lower level
    s.resetProgress();
    final upper = books.firstWhere((b) => b.level == levels.last);
    s.recordBook(upper.id, 1);
    expect(s.levelOpen(levels.last, 'ms'), isTrue);
    final g = s.giftsEarned;
    s.recordBook('extra', 1);
    expect(s.lastGain, AppState.bookStarValue);
    expect(s.giftsEarned, g + 1);
    // a re-read earns 2 stars again
    s.recordBook('extra', 3);
    expect(s.lastGain, AppState.bookStarValue);
    expect(s.giftsEarned, g + 2);
    expect(s.giftsEarned, greaterThan(giftsBefore));
    s.resetProgress();
    expect(s.booksDone, 0);
  });

  test('every 2 stars from any game is one gift pick', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await _state(unlockAll: false);
    expect(s.giftsPending, 0);
    final games = s.adventure.stops.first.games;
    s.recordStars(games[0], 1);
    expect(s.giftsPending, 0);
    expect(s.starsToNextGift, 1);
    s.recordStars(games[1], 3);
    expect(s.giftsPending, 2);
    s.pickGift(s.giftOffer().first.id);
    expect(s.gifts.length, 1);
    expect(s.giftsPending, 1);
    // a parent reset keeps the gifts and starts counting again from zero
    s.resetProgress();
    expect(s.gifts.length, 1);
    expect(s.giftsPending, 0);
    s.recordStars(games[0], 2);
    expect(s.giftsPending, 1);
  });

  test('old saves keep their gifts and waiting picks, but no flood of new picks', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final adv = await ContentRepo.load();
    final first = adv.stops.first;
    // a save from v1.6: 12 games at 3 stars, 3 gifts owned
    final stars = {for (final g in adv.packs.keys.take(12)) g: 3};
    final s = await _state(
      unlockAll: false,
      extra: {
        'stars': jsonEncode(stars),
        'gifts': adv.gifts.take(3).map((g) => g.id).toList(),
        'bookStars': jsonEncode({'a': 2, 'b': 2, 'c': 2}),
      },
    );
    expect(s.gifts.length, 3);
    // 36 + 6 stars would be 21 picks; the old rules gave places won + 1 for 3 books
    expect(s.giftsPending, lessThan((36 + 6) ~/ 2 - 3));
    final pending = s.giftsPending;
    s.recordStars(first.games.firstWhere((g) => !stars.containsKey(g), orElse: () => 'new_game'), 2);
    expect(s.giftsPending, pending + 1);
  });
}
