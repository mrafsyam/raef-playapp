import 'dart:math';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'round.dart';

/// Template "match": join each card on the left with its partner on the right.
/// item: {pairs: [[VisualA, VisualB], ...], say?: [textA...]}
class MatchGame extends StatefulWidget {
  const MatchGame({super.key, required this.ctx});
  final RoundCtx ctx;
  @override
  State<MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<MatchGame> {
  late final List<List<Visual>> pairs;
  late final List<int> leftOrder;
  late final List<int> rightOrder;
  final Map<int, int> matchedColor = {}; // pair index -> colour index
  int? selLeft;
  int? selRight;
  final Map<String, int> shakes = {};
  int mistakes = 0;

  static const pairColors = [Palette.green, Palette.blue, Palette.purple, Palette.orange, Palette.pink, Palette.red];

  RoundCtx get ctx => widget.ctx;

  @override
  void initState() {
    super.initState();
    pairs = (ctx.item['pairs'] as List).map((p) => (p as List).map(Visual.fromJson).toList()).toList();
    leftOrder = List.generate(pairs.length, (i) => i)..shuffle();
    rightOrder = List.generate(pairs.length, (i) => i)..shuffle();
  }

  Speech? _sayFor(int pair) {
    final says = ctx.item['say'] as List?;
    if (says != null && pair < says.length) return ctx.speech(says[pair]);
    final t = pairs[pair][0].text;
    return t == null ? null : ctx.speech(t);
  }

  void _check() {
    if (selLeft == null || selRight == null) return;
    final l = selLeft!, r = selRight!;
    if (l == r) {
      setState(() {
        matchedColor[l] = matchedColor.length % pairColors.length;
        selLeft = null;
        selRight = null;
      });
      if (matchedColor.length == pairs.length) {
        ctx.onDone(mistakes, said: _sayFor(l));
      } else {
        ctx.onGood(said: _sayFor(l));
      }
    } else {
      mistakes++;
      setState(() {
        shakes['L$l'] = (shakes['L$l'] ?? 0) + 1;
        shakes['R$r'] = (shakes['R$r'] ?? 0) + 1;
        selLeft = null;
        selRight = null;
      });
      ctx.onWrong();
    }
  }

  Widget _card(int pair, bool left, double h) {
    final sc = uiScale(context);
    final v = pairs[pair][left ? 0 : 1];
    final matched = matchedColor.containsKey(pair);
    final selected = left ? selLeft == pair : selRight == pair;
    final c = matched ? pairColors[matchedColor[pair]!] : null;
    return Shake(
      trigger: shakes['${left ? 'L' : 'R'}$pair'] ?? 0,
      child: Bouncy(
        onTap: matched
            ? null
            : () {
                setState(() {
                  if (left) {
                    selLeft = pair;
                  } else {
                    selRight = pair;
                  }
                });
                if (left) ctx.speak([_sayFor(pair)]);
                _check();
              },
        child: SizedBox(
          height: h,
          child: CardBox(
            color: matched ? c!.withValues(alpha: 0.25) : (selected ? const Color(0xFFFFF0B3) : Colors.white),
            borderColor: matched ? c : (selected ? Palette.orange : Colors.black12),
            borderWidth: (selected || matched ? 5 : 2) * sc,
            padding: EdgeInsets.all(6 * sc),
            child: Stack(
              children: [
                Positioned.fill(child: Center(child: VisualView(v))),
                if (matched)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.check_circle_rounded, color: c, size: h * 0.3),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    return LayoutBuilder(
      builder: (context, c) {
        final n = pairs.length;
        final gap = 10 * sc;
        final h = ((c.maxHeight - gap * (n - 1)) / n).clamp(40.0, 150.0 * sc);
        final mid = (c.maxWidth * 0.1).clamp(28.0, 120.0 * sc);
        final colW = ((c.maxWidth - mid) / 2).clamp(100.0, 340.0 * sc);
        Widget col(List<int> order, bool left) => SizedBox(
          width: colW,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < n; i++) ...[if (i > 0) SizedBox(height: gap), _card(order[i], left, h)],
            ],
          ),
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            col(leftOrder, true),
            SizedBox(
              width: mid,
              child: Icon(
                Icons.swap_horiz_rounded,
                color: Colors.white.withValues(alpha: 0.8),
                size: min(48 * sc, mid),
              ),
            ),
            col(rightOrder, false),
          ],
        );
      },
    );
  }
}
