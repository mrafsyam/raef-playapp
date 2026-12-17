import 'dart:math';

import 'package:flutter/material.dart';

import 'apps/baca_buku/shelf_screen.dart';
import 'apps/brain_teaser/brain_teaser_screen.dart';
import 'apps/jom_tulis/trace_shelf_screen.dart';
import 'apps/quick_game/adventure_screen.dart';
import 'apps/quick_game/intro_screen.dart';
import 'core/app_state.dart';
import 'core/audio.dart';
import 'core/models.dart';
import 'core/splashes.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'screens/settings_screen.dart';
import 'widgets/common.dart';
import 'widgets/gift_button.dart';
import 'widgets/raef.dart';
import 'widgets/splash.dart';

/// One app inside Learn&Play. Add a new one here; it gets the next tile.
class SubApp {
  const SubApp({
    required this.name,
    required this.say,
    required this.image,
    required this.color,
    required this.open,
    required this.splash,
  });
  final String name; // strings.dart key
  final String splash; // id in assets/content/splashes.json
  final String say; // strings.dart key, spoken when the tile is tapped
  final String image;
  final Color color;
  final Widget Function(AppState st) open;
}

final subApps = <SubApp>[
  SubApp(
    name: 'quickGame',
    say: 'quickGameSay',
    image: 'assets/images/home/quick_game.webp',
    color: Palette.green,
    splash: 'quickgame',
    open: (st) => st.introSeen ? const AdventureScreen() : const IntroScreen(),
  ),
  SubApp(
    name: 'bacaBuku',
    say: 'bacaBukuSay',
    image: 'assets/images/home/baca_buku.webp',
    color: Palette.blue,
    splash: 'bacabuku',
    open: (_) => const ShelfScreen(),
  ),
  SubApp(
    name: 'brainTeaser',
    say: 'brainTeaserSay',
    image: 'assets/images/home/brain_teaser.webp',
    color: Palette.orange,
    splash: 'brainteaser',
    open: (_) => const BrainTeaserScreen(),
  ),
  SubApp(
    name: 'jomTulis',
    say: 'jomTulisSay',
    image: 'assets/images/home/jom_tulis.webp',
    color: Palette.purple,
    splash: 'jomtulis',
    open: (_) => const TraceShelfScreen(),
  ),
];

/// Learn&Play home: a grid of app tiles from the top left, with room for more.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _greeted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_greeted) {
      _greeted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final lang = AppScope.read(context).lang;
        Sound.I.startMusic();
        Sound.I.say([Speech(tr('homeHello', lang), lang)]);
      });
    }
  }

  void _open(SubApp a) {
    final st = AppScope.read(context);
    final splash = Splashes.I.byId(a.splash);
    // The splash says its own title; without one the tile speaks.
    if (splash == null) Sound.I.say([Speech(tr(a.say, st.lang), st.lang)]);
    openWithSplash(context, splash, (_) => a.open(st));
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final btn = 48 * sc.clamp(1.0, 1.3);
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(14 * sc, 8 * sc, 14 * sc, 8 * sc),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar: logo, Raef's question, gifts and music.
                SizedBox(
                  height: btn,
                  child: Row(
                    children: [
                      const FittedBox(fit: BoxFit.scaleDown, child: _Logo()),
                      SizedBox(width: 10 * sc),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: RaefGuide(
                            message: tr('homeHello', st.lang),
                            mood: RaefMood.happy,
                            avatarSize: btn,
                            compact: true,
                            maxLines: 1,
                            onTap: () => Sound.I.say([Speech(tr('homeHello', st.lang), st.lang)]),
                          ),
                        ),
                      ),
                      SizedBox(width: 8 * sc),
                      GiftButton(pending: st.giftsPending, size: btn, onTap: () => openGifts(context)),
                      SizedBox(width: 8 * sc),
                      RoundButton(
                        icon: st.music ? Icons.music_note_rounded : Icons.music_off_rounded,
                        onTap: () => st.setMusic(!st.music),
                        size: btn,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10 * sc),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final gap = 14 * sc;
                      final w = c.maxWidth;
                      final h = c.maxHeight;
                      // Biggest tile size that fits every app on screen.
                      final n = subApps.length;
                      var tile = 0.0;
                      var rowsUsed = 1;
                      for (var perRow = 1; perRow <= n; perRow++) {
                        final rows = (n / perRow).ceil();
                        final t = min((w - gap * (perRow - 1)) / perRow, (h - gap * (rows - 1)) / rows / 1.12);
                        if (t > tile) {
                          tile = t;
                          rowsUsed = rows;
                        }
                      }
                      tile = tile.clamp(90.0, 240.0 * sc);
                      // On a tablet the tiles grow taller to use the empty space below them.
                      final aspect = ((h - gap * (rowsUsed - 1)) / rowsUsed / tile).clamp(1.12, 1.35);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: w,
                            height: h,
                            child: SingleChildScrollView(
                              // Tablet: the tiles sit in the middle of the free space, not stuck to the top.
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: h),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Wrap(
                                    spacing: gap,
                                    runSpacing: gap,
                                    children: [
                                      for (final a in subApps)
                                        _AppTile(app: a, size: tile, aspect: aspect, onTap: () => _open(a)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                SizedBox(height: 8 * sc),
                SizedBox(
                  height: 56 * sc.clamp(1.0, 1.3),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              // Stars per home tile, then books read and gifts.
                              for (final (a, n) in [
                                (subApps[0], st.totalStars),
                                (subApps[1], st.bookStarTotal),
                                (subApps[2], st.brainTeaserStars),
                                (subApps[3], st.writeStars),
                              ]) ...[
                                _Stat(icon: '⭐', text: '$n', label: tr(a.name, st.lang), color: a.color),
                                SizedBox(width: 8 * sc),
                              ],
                              _Stat(
                                icon: '📚',
                                text: st.booksDone == 1
                                    ? tr('booksRead1', st.lang)
                                    : tr('booksRead', st.lang, args: {'n': '${st.booksDone}'}),
                              ),
                              SizedBox(width: 8 * sc),
                              _Stat(icon: '🎁', text: '${st.gifts.length}'),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 8 * sc),
                      const ParentGateButton(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Learn',
              style: txt(28 * sc, weight: 700, color: Palette.orange),
            ),
            TextSpan(
              text: '&',
              style: txt(28 * sc, weight: 700, color: Palette.ink),
            ),
            TextSpan(
              text: 'Play',
              style: txt(28 * sc, weight: 700, color: Palette.green),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({required this.app, required this.size, this.aspect = 1.12, required this.onTap});
  final SubApp app;
  final double size;
  final double aspect;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return Bouncy(
      onTap: onTap,
      child: Container(
        width: size,
        height: size * aspect,
        decoration: BoxDecoration(
          color: app.color,
          borderRadius: BorderRadius.circular(size * 0.14),
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Image.asset(app.image, fit: BoxFit.cover, width: double.infinity),
            ),
            Container(
              height: size * 0.24,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: FittedBox(
                child: Text(tr(app.name, lang), style: txt(size * 0.13, weight: 700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text, this.label, this.color});
  final String icon;
  final String text;
  final String? label; // home tile name, in the tile's colour
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
      child: Text.rich(
        TextSpan(
          children: [
            if (label != null)
              TextSpan(
                text: '$label  ',
                // Darker shade of the tile colour so the small word stays readable on white.
                style: txt(16 * sc, weight: 700, color: color == null ? Colors.black87 : _darker(color!)),
              ),
            // ⭐ as a drawn star: some fonts show the emoji as a thin outline ☆.
            if (icon == '⭐')
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.star_rounded, color: Palette.yellow, size: 22 * sc),
              ),
            TextSpan(text: icon == '⭐' ? ' $text' : '$icon $text', style: txt(18 * sc)),
          ],
        ),
      ),
    );
  }
}

Color _darker(Color c) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness * 0.72).clamp(0.0, 1.0)).toColor();
}
