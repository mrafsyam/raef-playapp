import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/gifts.dart';

String _t(String lang, String ms, String en, String zh) => lang == 'ms' ? ms : (lang == 'zh' ? zh : en);

/// Dark "treasure room" background used by both gift screens.
class _TreasureBackground extends StatelessWidget {
  const _TreasureBackground({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(center: Alignment(0, -0.3), radius: 1.2, colors: [Color(0xFF4A2C8C), Color(0xFF1B1446)]),
    ),
    child: Stack(
      children: [
        const Positioned.fill(child: Sparkles()),
        Positioned.fill(child: child),
      ],
    ),
  );
}

/// A gift card: rank colours, ribbon, glowing picture.
class GiftCard extends StatelessWidget {
  const GiftCard({super.key, required this.gift, required this.width, this.owned = true, this.glow = true});
  final Gift gift;
  final double width;
  final bool owned;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final r = gift.rankIndex;
    final h = width * 1.32;
    return SizedBox(
      width: width,
      height: h,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * 0.14),
          gradient: owned
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [GiftRank.light(r), GiftRank.dark(r)],
                )
              : const LinearGradient(colors: [Color(0xFF37305E), Color(0xFF2A2350)]),
          border: Border.all(color: owned ? Colors.white : Colors.white24, width: width * 0.025),
          boxShadow: owned && glow
              ? [BoxShadow(color: GiftRank.light(r).withValues(alpha: 0.8), blurRadius: width * 0.18, spreadRadius: 1)]
              : null,
        ),
        child: Column(
          children: [
            SizedBox(height: h * 0.05),
            Container(
              padding: EdgeInsets.symmetric(horizontal: width * 0.07, vertical: width * 0.015),
              decoration: BoxDecoration(
                color: owned ? Colors.white.withValues(alpha: 0.9) : Colors.white10,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Text(
                '${'★' * (r + 1)} ${GiftRank.name(r, lang).toUpperCase()}',
                style: txt(width * 0.085, color: owned ? GiftRank.dark(r) : Colors.white38),
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (owned && r >= 2) Positioned.fill(child: GloryRays(color: Colors.white, rays: 10)),
                  GiftIcon(gift, size: width * 0.62, silhouette: !owned),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(width * 0.06, 0, width * 0.06, h * 0.06),
              child: SizedBox(
                height: h * 0.16,
                child: FittedBox(
                  child: Text(
                    owned ? resolveText(gift.name, lang) : '???',
                    textAlign: TextAlign.center,
                    style: txt(40, color: owned ? Colors.white : Colors.white38).copyWith(
                      shadows: const [Shadow(color: Color(0x88000000), blurRadius: 4, offset: Offset(0, 2))],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pick 1 of 3 gifts after winning a place.
class GiftPickScreen extends StatefulWidget {
  const GiftPickScreen({super.key});
  @override
  State<GiftPickScreen> createState() => _GiftPickScreenState();
}

class _GiftPickScreenState extends State<GiftPickScreen> with TickerProviderStateMixin {
  late List<Gift> offer;
  Gift? picked;
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final AnimationController _win = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    offer = AppScope.read(context).giftOffer();
    _in.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = AppScope.read(context).lang;
      Sound.I.play(Sfx.unlock);
      Sound.I.say([Speech(_t(lang, 'Pilih satu hadiah!', 'Pick one gift!', '选一个礼物!'), lang)]);
    });
  }

  @override
  void dispose() {
    _in.dispose();
    _win.dispose();
    super.dispose();
  }

  void _pick(Gift g) {
    if (picked != null) return;
    final st = AppScope.read(context);
    st.pickGift(g.id);
    setState(() => picked = g);
    _win.forward();
    Sound.I.play(Sfx.win);
    final lang = st.lang;
    Sound.I.say([
      Speech(
        _t(
          lang,
          'Hebat! ${resolveText(g.name, lang)}!',
          'Awesome! ${resolveText(g.name, lang)}!',
          '太棒了!${resolveText(g.name, lang)}!',
        ),
        lang,
      ),
    ]);
  }

  void _again() {
    setState(() {
      picked = null;
      offer = AppScope.read(context).giftOffer();
    });
    _win.reset();
    _in.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final sc = uiScale(context);
    return Scaffold(
      body: _TreasureBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > c.maxHeight;
              final cardW = wide
                  ? min(c.maxWidth / 4.2, c.maxHeight / 2.2)
                  : min(c.maxWidth / 2.4, (c.maxHeight - 220) / 2.8);
              return Stack(
                children: [
                  Positioned(
                    left: 12 * sc,
                    top: 10 * sc,
                    child: RoundButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                  ),
                  Column(
                    children: [
                      SizedBox(height: 74 * sc),
                      Text(
                        picked == null
                            ? _t(lang, '🎁 Pilih 1 hadiah!', '🎁 Pick 1 gift!', '🎁 选一个礼物!')
                            : _t(lang, '✨ Hadiah baru! ✨', '✨ New gift! ✨', '✨ 新礼物! ✨'),
                        style: txt(
                          38 * sc,
                          color: Colors.white,
                        ).copyWith(shadows: const [Shadow(color: Color(0xFFFFC107), blurRadius: 16)]),
                      ),
                      SizedBox(height: 4 * sc),
                      Text(
                        picked == null
                            ? _t(
                                lang,
                                'Hadiah yang tak dipilih akan muncul lagi nanti',
                                'Gifts you skip come back later',
                                '没选的礼物以后还会出现',
                              )
                            : _t(lang, 'Masuk koleksi Raef!', "Added to Raef's collection!", '已加入Raef的收藏!'),
                        style: txt(18 * sc, color: Colors.white70),
                      ),
                      Expanded(child: picked == null ? _choices(cardW) : _winner(cardW * 1.5)),
                      if (picked != null)
                        Padding(
                          padding: EdgeInsets.only(bottom: 18 * sc),
                          child: Wrap(
                            spacing: 18 * sc,
                            runSpacing: 10 * sc,
                            alignment: WrapAlignment.center,
                            children: [
                              _Pill(
                                text: _t(lang, 'Lihat koleksi', 'See collection', '看收藏'),
                                icon: '🏆',
                                color: Palette.yellow,
                                onTap: () => Navigator.of(
                                  context,
                                ).pushReplacement(MaterialPageRoute(builder: (_) => const CollectionScreen())),
                              ),
                              if (st.giftsPending > 0)
                                _Pill(
                                  text: _t(
                                    lang,
                                    'Pilih lagi (${st.giftsPending})',
                                    'Pick again (${st.giftsPending})',
                                    '再选(${st.giftsPending})',
                                  ),
                                  icon: '🎁',
                                  color: Palette.pink,
                                  onTap: _again,
                                )
                              else
                                _Pill(
                                  text: _t(lang, 'Teruskan', 'Continue', '继续'),
                                  icon: '▶️',
                                  color: Palette.green,
                                  onTap: () => Navigator.of(context).pop(),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (picked != null) const Positioned.fill(child: IgnorePointer(child: Confetti())),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _choices(double cardW) {
    return Center(
      child: Wrap(
        spacing: cardW * 0.14,
        runSpacing: cardW * 0.14,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < offer.length; i++)
            AnimatedBuilder(
              animation: _in,
              builder: (context, child) {
                final t = Curves.elasticOut.transform(((_in.value - i * 0.15) / 0.7).clamp(0.0, 1.0));
                return Transform.scale(scale: t, child: child);
              },
              child: Bouncy(
                onTap: () => _pick(offer[i]),
                child: GiftCard(gift: offer[i], width: cardW),
              ),
            ),
        ],
      ),
    );
  }

  Widget _winner(double w) {
    final g = picked!;
    return Center(
      child: AnimatedBuilder(
        animation: _win,
        builder: (context, child) {
          final t = Curves.elasticOut.transform(_win.value);
          return Transform.scale(scale: 0.4 + 0.6 * t, child: child);
        },
        child: SizedBox(
          width: w * 1.9,
          height: w * 1.9,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: GloryRays(color: GiftRank.light(g.rankIndex), rays: 16)),
              GiftCard(gift: g, width: w),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.icon, required this.color, required this.onTap});
  final String text;
  final String icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    return Bouncy(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 22 * sc, vertical: 12 * sc),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text('$icon  $text', style: txt(24 * sc, color: Palette.ink)),
      ),
    );
  }
}

/// Raef's collection: one scene with Raef wearing and using every gift, plus all 20 cards.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _show(Gift g, bool owned) {
    final lang = AppScope.read(context).lang;
    if (owned) Sound.I.say([Speech(resolveText(g.name, lang), lang)]);
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xCC120B30),
      builder: (_) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: SizedBox(
            width: 360,
            height: 360,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (owned) Positioned.fill(child: GloryRays(color: GiftRank.light(g.rankIndex))),
                GiftCard(gift: g, width: 220, owned: owned),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final sc = uiScale(context);
    final all = st.adventure.gifts;
    final owned = all.where((g) => st.gifts.contains(g.id)).toList();
    return Scaffold(
      body: _TreasureBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12 * sc, 10 * sc, 12 * sc, 6 * sc),
                child: Row(
                  children: [
                    RoundButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                    SizedBox(width: 12 * sc),
                    Expanded(
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _t(lang, '🏆 Koleksi Raef', "🏆 Raef's Collection", '🏆 Raef的收藏'),
                          style: txt(32 * sc, color: Colors.white),
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
                      decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(30)),
                      child: Text('${owned.length} / ${all.length}', style: txt(24 * sc, color: Palette.yellow)),
                    ),
                    if (st.giftsPending > 0) ...[
                      SizedBox(width: 10 * sc),
                      _Pill(
                        text: '${st.giftsPending}',
                        icon: '🎁',
                        color: Palette.pink,
                        onTap: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GiftPickScreen())),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > c.maxHeight * 1.05;
                    final scene = _Scene(owned: owned, bob: _bob);
                    final grid = _Grid(all: all, owned: st.gifts.toSet(), onTap: _show);
                    if (wide) {
                      return Row(
                        children: [
                          Expanded(flex: 5, child: scene),
                          Expanded(flex: 4, child: grid),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(flex: 6, child: scene),
                        Expanded(flex: 4, child: grid),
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

class _Scene extends StatelessWidget {
  const _Scene({required this.owned, required this.bob});
  final List<Gift> owned;
  final Animation<double> bob;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Fixed 4:5 stage, as big as fits.
        var h = c.maxHeight;
        var w = h * 0.8;
        if (w > c.maxWidth) {
          w = c.maxWidth;
          h = w / 0.8;
        }
        Widget placed(Gift g) {
          final p = g.place!;
          final s = (p['s'] as num).toDouble() * h;
          return Positioned(
            left: (p['x'] as num).toDouble() * w - s / 2,
            top: (p['y'] as num).toDouble() * h - s / 2,
            child: GiftIcon(g, size: s),
          );
        }

        final back = owned.where((g) => g.place != null && g.place!['back'] == true).toList();
        final front = owned.where((g) => g.place != null && g.place!['back'] != true).toList();
        final raefH = h * 0.72;
        return Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // stage: night sky, hills and a spotlight
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF283593), Color(0xFF5C6BC0), Color(0xFF9FA8DA)],
                        ),
                      ),
                    ),
                  ),
                  const Positioned.fill(child: Sparkles(count: 25)),
                  Positioned(
                    left: -w * 0.2,
                    right: -w * 0.2,
                    top: h * 0.66,
                    bottom: -h * 0.3,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF66BB6A),
                        borderRadius: BorderRadius.all(Radius.elliptical(400, 120)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: w * 0.22,
                    width: w * 0.56,
                    top: h * 0.83,
                    height: h * 0.1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.all(Radius.elliptical(200, 40)),
                      ),
                    ),
                  ),
                  if (owned.any((g) => g.id == 'trophy'))
                    Positioned(
                      left: w * 0.8,
                      width: w * 0.12,
                      top: h * 0.53,
                      height: h * 0.1,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFFE082), Color(0xFFFFA000)]),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  for (final g in back) placed(g),
                  AnimatedBuilder(
                    animation: bob,
                    builder: (context, child) => Positioned(
                      left: w / 2 - raefH * RaefDressed.aspect / 2,
                      top: h * 0.9 - raefH - sin(bob.value * 2 * pi).abs() * h * 0.012,
                      child: child!,
                    ),
                    child: RaefDressed(height: raefH, worn: owned),
                  ),
                  for (final g in front) placed(g),
                  if (owned.isEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: h * 0.03,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            _t(
                              AppScope.of(context).lang,
                              'Menangi tempat baru untuk dapat hadiah!',
                              'Win a new place to get a gift!',
                              '赢得新地点就能拿礼物!',
                            ),
                            style: txt(h * 0.032, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.all, required this.owned, required this.onTap});
  final List<Gift> all;
  final Set<String> owned;
  final void Function(Gift, bool) onTap;
  @override
  Widget build(BuildContext context) {
    final sorted = [...all]..sort((a, b) => b.rankIndex.compareTo(a.rankIndex));
    return LayoutBuilder(
      builder: (context, c) {
        final cols = max(4, (c.maxWidth / 110).floor());
        final cw = (c.maxWidth - 16 - (cols - 1) * 10) / cols;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final g in sorted)
                GestureDetector(
                  onTap: () => onTap(g, owned.contains(g.id)),
                  child: GiftCard(gift: g, width: cw, owned: owned.contains(g.id), glow: false),
                ),
            ],
          ),
        );
      },
    );
  }
}
