import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/screens/gift_screens.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/gift_button.dart';
import 'package:raef_playapp/widgets/raef.dart';

/// Shared bits for Brain Teaser and Jom Tulis: shelf top bar, level header,
/// gift bar and the "done" screen.

/// Top bar for a shelf: home on the left, gift on the right.
class ShelfTopBar extends StatelessWidget {
  const ShelfTopBar({super.key, required this.title, this.showLang = false, this.middle});
  final String title;
  final bool showLang;

  /// Shown between the title and the buttons (the gift bar on wide screens).
  final Widget? middle;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final btn = 52 * sc.clamp(1.0, 1.3);
    return Padding(
      padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 6 * sc),
      child: Row(
        children: [
          RoundButton(
            icon: Icons.home_rounded,
            color: Palette.yellow,
            size: btn,
            onTap: () => Navigator.of(context).pop(),
          ),
          SizedBox(width: 10 * sc),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16 * sc, vertical: 4 * sc),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                child: Text(title, style: txt(26 * sc.clamp(1.0, 1.3), weight: 700, color: Palette.ink)),
              ),
            ),
          ),
          if (middle != null) ...[Flexible(flex: 2, child: middle!), SizedBox(width: 8 * sc)],
          if (showLang) ...[const FittedBox(child: LangSwitch()), SizedBox(width: 8 * sc)],
          GiftButton(pending: st.giftsPending, size: btn, onTap: () => openGifts(context)),
        ],
      ),
    );
  }
}

class PuzzleLevelHeader extends StatelessWidget {
  const PuzzleLevelHeader({
    super.key,
    required this.level,
    required this.name,
    required this.open,
    required this.done,
    required this.total,
    this.lockedText,
  });
  final int level;
  final String name;
  final bool open;
  final int done;
  final int total;
  final String? lockedText;
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 8 * sc),
          decoration: BoxDecoration(
            color: open ? const Color(0xFFD7F5D0) : const Color(0xFFE6E6E6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: open ? Palette.green : Colors.black26, width: 2),
          ),
          child: Row(
            children: [
              if (!open) ...[Icon(Icons.lock_rounded, size: 24 * sc, color: Colors.black54), SizedBox(width: 6 * sc)],
              Text(tr('level', lang, args: {'n': '$level'}), style: txt(22 * sc, weight: 700)),
              SizedBox(width: 8 * sc),
              Text('⭐' * level.clamp(1, 3), style: TextStyle(fontSize: 18 * sc)),
              SizedBox(width: 6 * sc),
              Expanded(
                child: Text(name, style: txt(20 * sc, weight: 500), overflow: TextOverflow.ellipsis),
              ),
              if (open) Text('$done/$total ✔', style: txt(18 * sc, color: Palette.green)),
            ],
          ),
        ),
        if (!open && lockedText != null)
          Padding(
            padding: EdgeInsets.only(top: 6 * sc),
            child: Text(lockedText!, style: txt(16 * sc, weight: 500, color: Palette.ink.withValues(alpha: 0.8))),
          ),
      ],
    );
  }
}

/// A card on a puzzle shelf: picture area, title, stars when done, glows when
/// it is the next one to play.
class PuzzleCard extends StatefulWidget {
  const PuzzleCard({
    super.key,
    required this.width,
    required this.picture,
    required this.title,
    required this.open,
    required this.stars,
    required this.glow,
    required this.onTap,
    this.aspect = 0.75,
  });
  final double width;
  final Widget picture;
  final String title;
  final bool open;
  final int stars;
  final bool glow;
  final VoidCallback onTap;
  final double aspect;
  @override
  State<PuzzleCard> createState() => _PuzzleCardState();
}

class _PuzzleCardState extends State<PuzzleCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    Widget pic = SizedBox(width: w, height: w * widget.aspect, child: widget.picture);
    if (!widget.open) {
      pic = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.33, 0.33, 0.33, 0, 20, //
          0.33, 0.33, 0.33, 0, 20,
          0.33, 0.33, 0.33, 0, 20,
          0, 0, 0, 1, 0,
        ]),
        child: pic,
      );
    }
    final done = widget.stars > 0;
    final card = Container(
      width: w,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: widget.glow ? Palette.green : Colors.white, width: widget.glow ? 5 : 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              pic,
              if (!widget.open)
                Positioned.fill(
                  child: Center(
                    child: Icon(Icons.lock_rounded, size: w * 0.3, color: Colors.white),
                  ),
                ),
              if (done)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Palette.green, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded, color: Colors.white, size: w * 0.12),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
            child: Text(
              widget.title,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: txt((w * 0.11).clamp(13.0, 22.0), height: 1.15),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: done
                ? StarRow(stars: widget.stars, size: (w * 0.1).clamp(14.0, 24.0))
                : SizedBox(height: (w * 0.1).clamp(14.0, 24.0)),
          ),
        ],
      ),
    );
    return Bouncy(
      onTap: widget.onTap,
      child: widget.glow
          ? AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Transform.scale(scale: 1 + 0.04 * _c.value, child: child),
              child: RepaintBoundary(child: card),
            )
          : card,
    );
  }
}

/// Cards per row and card width for a shelf.
(int, double) shelfGrid(BuildContext context, double maxWidth, {double target = 170}) {
  final sc = uiScale(context);
  final pad = 14 * sc;
  final gap = 12 * sc;
  final perRow = max(3, ((maxWidth - pad * 2) / (target * sc.clamp(1.0, 1.2))).floor());
  final w = ((maxWidth - pad * 2 - gap * (perRow - 1)) / perRow).clamp(90.0, 260.0);
  return (perRow, w);
}

/// "3 more to get a gift!" bar that fills with [icon]s.
class PuzzleGiftBar extends StatelessWidget {
  const PuzzleGiftBar({super.key, required this.done, required this.icon});
  final int done;
  final String icon;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    const per = AppState.puzzlesPerGift;
    final have = done % per;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🎁', style: TextStyle(fontSize: 22 * sc)),
            SizedBox(width: 4 * sc),
            for (var i = 0; i < per; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 2 * sc),
                child: Opacity(
                  opacity: i < have ? 1 : 0.25,
                  child: Text(icon, style: TextStyle(fontSize: 22 * sc)),
                ),
              ),
            SizedBox(width: 8 * sc),
            Text(tr('giftMore', st.lang, args: {'n': '${per - have}'}), style: txt(17 * sc, weight: 500)),
          ],
        ),
      ),
    );
  }
}

/// Finished a maze or a traced word: Raef celebrates, stars pop in, the gift
/// bar fills, and a gift can be picked when one is waiting.
class PuzzleDoneScreen extends StatefulWidget {
  const PuzzleDoneScreen({
    super.key,
    required this.title,
    required this.stars,
    required this.giftIcon,
    required this.doneCount,
    required this.record,
    required this.again,
    this.next,
    this.extra,
    this.speech = const [],
  });
  final String title;
  final int stars;
  final String giftIcon;

  /// How many of this kind are finished (read after [record]).
  final int Function(AppState) doneCount;

  /// Saves the result; returns a line to show and say (e.g. "New level!"), or null.
  final String? Function(AppState) record;
  final Widget Function() again;
  final Widget Function()? next;
  final Widget? extra;
  final List<Speech> speech;
  @override
  State<PuzzleDoneScreen> createState() => _PuzzleDoneScreenState();
}

class _PuzzleDoneScreenState extends State<PuzzleDoneScreen> {
  int shown = 0;
  String? news;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final st = AppScope.read(context);
      final lang = st.lang;
      news = widget.record(st);
      Sound.I.play(Sfx.win);
      final words = [
        Speech(tr(widget.stars == 1 ? 'goodTry' : 'wellDone', lang), lang),
        ...widget.speech,
        if (news != null) Speech(news!, lang),
        if (st.giftsPending > 0) Speech(tr('giftReady', lang), lang),
      ];
      Sound.I.say(words);
      for (var i = 1; i <= widget.stars; i++) {
        _timers.add(
          Timer(Duration(milliseconds: 500 + i * 450), () {
            if (!mounted) return;
            setState(() => shown = i);
            Sound.I.play(Sfx.star);
          }),
        );
      }
      if (news != null) {
        _timers.add(Timer(Duration(milliseconds: 900 + widget.stars * 450), () => Sound.I.play(Sfx.unlock)));
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.2;
    // Phone on its side: everything a bit smaller so it fits without scrolling.
    final k = wide && size.height < 500 ? 0.72 : 1.0;
    final lang = st.lang;
    final raef = RaefCelebrate(height: min(240 * sc, size.height * (wide ? 0.7 : 0.26)));
    final card = Container(
      padding: EdgeInsets.all(14 * sc * k),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30 * sc),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: txt(20 * sc * k, weight: 500, color: Palette.ink.withValues(alpha: 0.7)),
          ),
          if (widget.extra != null) ...[
            SizedBox(height: 4 * sc),
            SizedBox(
              height: 64 * sc * k,
              child: FittedBox(child: widget.extra!),
            ),
          ],
          Text(tr(widget.stars == 1 ? 'goodTry' : 'wellDone', lang), style: txt(34 * sc * k)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= 3; i++)
                AnimatedScale(
                  scale: i <= shown ? 1 : 0.6,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  child: Icon(
                    Icons.star_rounded,
                    size: 60 * sc * k,
                    color: i <= shown ? Palette.yellow : Colors.black12,
                  ),
                ),
            ],
          ),
          if (news != null) ...[
            SizedBox(height: 6 * sc),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 8 * sc),
              decoration: BoxDecoration(color: const Color(0xFFDFF7D8), borderRadius: BorderRadius.circular(16)),
              child: Text(
                '🔓  $news',
                textAlign: TextAlign.center,
                style: txt(20 * sc, color: const Color(0xFF2E7D32)),
              ),
            ),
          ],
        ],
      ),
    );
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (st.giftsPending > 0)
          Bouncy(
            onTap: () =>
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const GiftPickScreen())),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 26 * sc * k, vertical: 12 * sc * k),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF80AB), Color(0xFFD81B60)]),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [BoxShadow(color: Color(0x55D81B60), blurRadius: 16)],
              ),
              child: Text('🎁  ${tr('giftReady', lang)}', style: txt(26 * sc * k, color: Colors.white)),
            ),
          )
        else
          PuzzleGiftBar(done: widget.doneCount(st), icon: widget.giftIcon),
        SizedBox(height: 14 * sc * k),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoundButton(
              icon: Icons.replay_rounded,
              color: Palette.blue,
              iconColor: Colors.white,
              size: 76 * sc * k,
              onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.again())),
            ),
            SizedBox(width: 24 * sc),
            RoundButton(
              icon: widget.next != null ? Icons.play_arrow_rounded : Icons.grid_view_rounded,
              color: Palette.green,
              iconColor: Colors.white,
              size: 92 * sc * k,
              onTap: () => widget.next != null
                  ? Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => widget.next!()))
                  : Navigator.of(context).pop(),
            ),
          ],
        ),
      ],
    );
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(10 * sc),
                  child: wide
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            raef,
                            SizedBox(width: 16 * sc),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 420 * sc),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  card,
                                  SizedBox(height: 10 * sc * k),
                                  actions,
                                ],
                              ),
                            ),
                          ],
                        )
                      : ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 560 * sc),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              raef,
                              SizedBox(height: 10 * sc),
                              card,
                              SizedBox(height: 14 * sc),
                              actions,
                            ],
                          ),
                        ),
                ),
              ),
              const Positioned.fill(child: IgnorePointer(child: Confetti())),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Keluar?" pop-up so a stray tap on ✖ never throws away a half-done puzzle.
Future<void> confirmQuit(BuildContext context) async {
  final lang = AppScope.read(context).lang;
  final sc = uiScale(context).clamp(1.0, 1.3);
  final quit = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: EdgeInsets.all(18 * sc),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('puzzleQuitAsk', lang), style: txt(26 * sc, weight: 700)),
            SizedBox(height: 14 * sc),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RoundButton(
                  icon: Icons.play_arrow_rounded,
                  color: Palette.green,
                  iconColor: Colors.white,
                  size: 70 * sc,
                  onTap: () => Navigator.of(ctx).pop(false),
                ),
                SizedBox(width: 26 * sc),
                RoundButton(
                  icon: Icons.home_rounded,
                  color: Palette.yellow,
                  size: 60 * sc,
                  onTap: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (quit == true && context.mounted) Navigator.of(context).pop();
}

/// A pill button with an icon and a word, for the slim game top bars (💡 Petunjuk, 🖼 Intai).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.compact = false,
  });
  final bool compact;
  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Bouncy(
      onTap: onTap,
      child: Container(
        height: 42 * sc,
        padding: EdgeInsets.symmetric(horizontal: 12 * sc),
        decoration: BoxDecoration(
          color: active ? Palette.yellow : const Color(0xFFFFF6E3),
          borderRadius: BorderRadius.circular(22 * sc),
          border: Border.all(color: const Color(0xFFC9974F), width: 2),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: TextStyle(fontSize: 20 * sc)),
            if (!compact) ...[SizedBox(width: 6 * sc), Text(label, style: txt(17 * sc, weight: 600))],
          ],
        ),
      ),
    );
  }
}

/// A shelf of puzzles grouped by level: header per level, cards, the next one
/// glows, locked levels shake and say what's left.
class PuzzleShelf<T> extends StatefulWidget {
  const PuzzleShelf({
    super.key,
    required this.title,
    required this.hello,
    required this.giftIcon,
    required this.giftDone,
    required this.items,
    required this.levelOf,
    required this.idOf,
    required this.starsOf,
    required this.levelName,
    required this.levelOpen,
    required this.lockedText,
    required this.titleOf,
    required this.picture,
    required this.open,
    this.top = const Color(0xFF7CCB86),
    this.bottom = const Color(0xFFD9F2C8),
    this.aspect = 0.75,
    this.showLang = false,
  });
  final String title;
  final String hello;
  final String giftIcon;
  final int giftDone;
  final List<T> items;
  final int Function(T) levelOf;
  final String Function(T) idOf;
  final int Function(T) starsOf;
  final String Function(int) levelName;
  final bool Function(int) levelOpen;
  final String Function(int) lockedText;
  final String Function(T) titleOf;
  final Widget Function(T) picture;
  final Widget Function(T) open;
  final Color top, bottom;
  final double aspect;
  final bool showLang;
  @override
  State<PuzzleShelf<T>> createState() => _PuzzleShelfState<T>();
}

class _PuzzleShelfState<T> extends State<PuzzleShelf<T>> {
  final Map<String, int> shakes = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lang = AppScope.read(context).lang;
      Sound.I.say([Speech(widget.hello, lang)]);
    });
  }

  void _tap(T item) {
    final l = widget.levelOf(item);
    if (!widget.levelOpen(l)) {
      final lang = AppScope.read(context).lang;
      setState(() => shakes[widget.idOf(item)] = (shakes[widget.idOf(item)] ?? 0) + 1);
      Sound.I.play(Sfx.wrong);
      Sound.I.say([Speech(widget.lockedText(l), lang)]);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => widget.open(item)));
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context); // rebuild when progress changes
    final sc = uiScale(context);
    final wide = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    final items = widget.items;
    final levels = {for (final t in items) widget.levelOf(t)}.toList()..sort();
    T? next;
    for (final t in items) {
      if (widget.levelOpen(widget.levelOf(t)) && widget.starsOf(t) == 0) {
        next = t;
        break;
      }
    }
    final gift = PuzzleGiftBar(done: widget.giftDone, icon: widget.giftIcon);
    return Scaffold(
      body: SkyBackground(
        top: widget.top,
        bottom: widget.bottom,
        child: SafeArea(
          child: Column(
            children: [
              ShelfTopBar(title: widget.title, showLang: widget.showLang, middle: wide ? gift : null),
              if (!wide) ...[gift, SizedBox(height: 6 * sc)],
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final (_, w) = shelfGrid(context, c.maxWidth, target: wide ? 140 : 170);
                    return ListView(
                      padding: EdgeInsets.fromLTRB(14 * sc, 4 * sc, 14 * sc, 20 * sc),
                      children: [
                        for (final l in levels) ...[
                          PuzzleLevelHeader(
                            level: l,
                            name: widget.levelName(l),
                            open: widget.levelOpen(l),
                            done: items.where((t) => widget.levelOf(t) == l && widget.starsOf(t) > 0).length,
                            total: items.where((t) => widget.levelOf(t) == l).length,
                            lockedText: widget.lockedText(l),
                          ),
                          SizedBox(height: 8 * sc),
                          Wrap(
                            spacing: 12 * sc,
                            runSpacing: 12 * sc,
                            children: [
                              for (final t in items.where((t) => widget.levelOf(t) == l))
                                Shake(
                                  trigger: shakes[widget.idOf(t)] ?? 0,
                                  child: PuzzleCard(
                                    width: w,
                                    aspect: widget.aspect,
                                    open: widget.levelOpen(l),
                                    stars: widget.starsOf(t),
                                    glow: identical(t, next),
                                    title: widget.titleOf(t),
                                    picture: widget.picture(t),
                                    onTap: () => _tap(t),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: 18 * sc),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
