import 'package:flutter/material.dart';

import 'apps/baca_buku/shelf_screen.dart';
import 'apps/brain_teaser/brain_teaser_screen.dart';
import 'apps/jom_tulis/trace_shelf_screen.dart';
import 'apps/quick_game/adventure_screen.dart';
import 'apps/quick_game/intro_screen.dart';
import 'core/app_state.dart';
import 'core/audio.dart';
import 'core/models.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'screens/settings_screen.dart';
import 'widgets/common.dart';
import 'widgets/gift_button.dart';
import 'widgets/raef.dart';

/// One app inside Learn&Play. Add a new one here; it gets the next tile.
class SubApp {
  const SubApp({required this.name, required this.say, required this.image, required this.color, required this.open});
  final String name; // strings.dart key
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
    open: (st) => st.introSeen ? const AdventureScreen() : const IntroScreen(),
  ),
  SubApp(
    name: 'bacaBuku',
    say: 'bacaBukuSay',
    image: 'assets/images/home/baca_buku.webp',
    color: Palette.blue,
    open: (_) => const ShelfScreen(),
  ),
  SubApp(
    name: 'brainTeaser',
    say: 'brainTeaserSay',
    image: 'assets/images/home/brain_teaser.webp',
    color: Palette.orange,
    open: (_) => const BrainTeaserScreen(),
  ),
  SubApp(
    name: 'jomTulis',
    say: 'jomTulisSay',
    image: 'assets/images/home/jom_tulis.webp',
    color: Palette.purple,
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
    Sound.I.say([Speech(tr(a.say, st.lang), st.lang)]);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => a.open(st)));
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final btn = 52 * sc.clamp(1.0, 1.3);
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(14 * sc, 10 * sc, 14 * sc, 10 * sc),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(fit: BoxFit.scaleDown, child: _Logo()),
                      ),
                    ),
                    GiftButton(pending: st.giftsPending, size: btn, onTap: () => openGifts(context)),
                    SizedBox(width: 8 * sc),
                    RoundButton(
                      icon: st.music ? Icons.music_note_rounded : Icons.music_off_rounded,
                      onTap: () => st.setMusic(!st.music),
                      size: btn,
                    ),
                  ],
                ),
                SizedBox(height: 10 * sc),
                Align(
                  alignment: Alignment.centerLeft,
                  child: RaefGuide(
                    message: tr('homeHello', st.lang),
                    mood: RaefMood.happy,
                    avatarSize: 64 * sc,
                    onTap: () => Sound.I.say([Speech(tr('homeHello', st.lang), st.lang)]),
                  ),
                ),
                SizedBox(height: 14 * sc),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      // Reasonable tile size: 2 per row on a phone, more on wider screens.
                      final gap = 14 * sc;
                      final perRow = (c.maxWidth / (200 * sc.clamp(1.0, 1.25))).floor().clamp(2, 6);
                      final tile = ((c.maxWidth - gap * (perRow - 1)) / perRow).clamp(120.0, 240.0 * sc);
                      return SingleChildScrollView(
                        child: Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [for (final a in subApps) _AppTile(app: a, size: tile, onTap: () => _open(a))],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            _Stat(icon: '⭐', text: '${st.totalStars}'),
                            SizedBox(width: 8 * sc),
                            _Stat(
                              icon: '📚',
                              text: tr('booksRead', st.lang, args: {'n': '${st.booksDone}'}),
                            ),
                            SizedBox(width: 8 * sc),
                            _Stat(icon: '🎁', text: '${st.gifts.length}'),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 8 * sc),
                    const Expanded(
                      child: Align(alignment: Alignment.centerRight, child: ParentGateButton()),
                    ),
                  ],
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
  const _AppTile({required this.app, required this.size, required this.onTap});
  final SubApp app;
  final double size;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return Bouncy(
      onTap: onTap,
      child: Container(
        width: size,
        height: size * 1.12,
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
  const _Stat({required this.icon, required this.text});
  final String icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
      child: Text('$icon $text', style: txt(18 * sc)),
    );
  }
}
