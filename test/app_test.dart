import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/core/app_state.dart';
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
import 'package:raef_playapp/apps/quick_game/backpack_screen.dart';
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
  for (final size in [const Size(400, 860), const Size(1280, 800), const Size(820, 1180)]) {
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
        const BackpackScreen(),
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

  test('books unlock level by level and earn gifts', () async {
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
    for (var i = 0; i < AppState.booksPerGift; i++) {
      s.recordBook('extra$i', 1);
    }
    expect(s.giftsEarned, greaterThan(giftsBefore));
    s.resetProgress();
    expect(s.booksDone, 0);
  });
}
