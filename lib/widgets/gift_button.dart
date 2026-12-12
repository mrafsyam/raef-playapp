import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../screens/gift_screens.dart';
import 'common.dart';

/// Opens the gift box pick when a gift is waiting, otherwise Raef's Collection.
void openGifts(BuildContext context) {
  final st = AppScope.read(context);
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => st.giftsPending > 0 ? const GiftPickScreen() : const CollectionScreen()));
}

/// What to say about the next gift: "One more star for a gift!".
String giftHint(AppState st) {
  if (st.allGiftsOwned) return tr('giftAll', st.lang);
  if (st.giftsPending > 0) return tr('giftReady', st.lang);
  final left = AppState.starsPerGift - st.starsToNextGift;
  return tr(left == 1 ? 'gift1' : 'gift2', st.lang);
}

/// Two star slots that fill up; [size] is the slot height.
class GiftStarSlots extends StatelessWidget {
  const GiftStarSlots({super.key, required this.filled, required this.size});
  final int filled;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < AppState.starsPerGift; i++)
        AnimatedScale(
          scale: i < filled ? 1 : 0.82,
          duration: const Duration(milliseconds: 400),
          curve: Curves.elasticOut,
          child: Icon(
            Icons.star_rounded,
            size: size,
            color: i < filled ? Palette.yellow : Colors.black.withValues(alpha: 0.18),
            shadows: i < filled ? const [Shadow(color: Color(0x66FF8F00), blurRadius: 6)] : null,
          ),
        ),
    ],
  );
}

/// Top-bar gift button: two star slots that fill, then the gift.
/// Wiggles pink with a badge when a gift box is waiting; a trophy once every gift is owned.
class GiftButton extends StatefulWidget {
  const GiftButton({super.key, required this.pending, required this.size, required this.onTap});
  final int pending;
  final double size;
  final VoidCallback onTap;
  @override
  State<GiftButton> createState() => GiftButtonState();
}

class GiftButtonState extends State<GiftButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final s = widget.size;
    final has = widget.pending > 0;
    final showSlots = !has && !st.allGiftsOwned;
    final circle = AnimatedBuilder(
      animation: _c,
      builder: (context, child) =>
          Transform.rotate(angle: has ? sin(_c.value * 2 * pi * 2) * 0.12 * (1 - _c.value) : 0, child: child),
      child: SizedBox(
        width: s * 1.1,
        height: s * 1.1,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: has
                      ? const [Color(0xFFFF80AB), Color(0xFFD81B60)]
                      : const [Color(0xFFFFE082), Color(0xFFFFA000)],
                ),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              alignment: Alignment.center,
              child: Text(has || !st.allGiftsOwned ? '🎁' : '🏆', style: TextStyle(fontSize: s * 0.5)),
            ),
            if (has)
              Positioned(
                right: 0,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  child: Text('${widget.pending}', style: txt(s * 0.28, color: Colors.white)),
                ),
              ),
          ],
        ),
      ),
    );
    return Bouncy(
      onTap: widget.onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSlots)
            Transform.translate(
              offset: Offset(s * 0.18, 0),
              child: Container(
                height: s * 0.72,
                padding: EdgeInsets.only(left: s * 0.12, right: s * 0.26),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(s),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: GiftStarSlots(filled: st.starsToNextGift, size: s * 0.5),
              ),
            ),
          circle,
        ],
      ),
    );
  }
}

/// Wide bar for shelves and "done" screens: ★☆ → 🎁. Tapping it says how many stars are left.
class GiftStarBar extends StatelessWidget {
  const GiftStarBar({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    final say = giftHint(st);
    return Bouncy(
      onTap: () => Sound.I.say([Speech(say, st.lang)]),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 5 * sc),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!st.allGiftsOwned) ...[
                GiftStarSlots(filled: st.giftsPending > 0 ? 2 : st.starsToNextGift, size: 28 * sc),
                Icon(Icons.arrow_forward_rounded, size: 20 * sc, color: Palette.ink.withValues(alpha: 0.5)),
                SizedBox(width: 2 * sc),
              ],
              Text(st.allGiftsOwned ? '🏆' : '🎁', style: TextStyle(fontSize: 24 * sc)),
              SizedBox(width: 8 * sc),
              Text(say, style: txt(16 * sc, weight: 500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+3 ⭐" chip for the stars a finished game added to the gift counter.
class StarGainChip extends StatelessWidget {
  const StarGainChip({super.key, required this.gain});
  final int gain;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12 * sc, vertical: 3 * sc),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3C4),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Palette.yellow, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('+$gain', style: txt(22 * sc, color: const Color(0xFFB26A00))),
            Icon(Icons.star_rounded, size: 26 * sc, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}
