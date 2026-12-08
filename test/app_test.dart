import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/content_repo.dart';
import 'package:raef_playapp/screens/gift_screens.dart';
import 'package:raef_playapp/screens/adventure_screen.dart';
import 'package:raef_playapp/screens/game_screen.dart';
import 'package:raef_playapp/screens/intro_screen.dart';
import 'package:raef_playapp/screens/result_screen.dart';
import 'package:raef_playapp/screens/backpack_screen.dart';
import 'package:raef_playapp/screens/settings_screen.dart';
import 'package:raef_playapp/screens/stop_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state({bool unlockAll = true}) async {
  SharedPreferences.setMockInitialValues({
    'introSeen': true,
    'unlockAll': unlockAll,
    'voice': false,
    'sfx': false,
    'music': false,
  });
  final prefs = await SharedPreferences.getInstance();
  final adv = await ContentRepo.load();
  return AppState(prefs, adv);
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
      await t.pumpWidget(_wrap(s!, const AdventureScreen()));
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
}
