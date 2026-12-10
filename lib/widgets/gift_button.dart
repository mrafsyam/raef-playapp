import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../screens/gift_screens.dart';
import 'common.dart';

/// Opens the gift pick when a gift is waiting, otherwise Raef's Collection.
void openGifts(BuildContext context) {
  final st = AppScope.read(context);
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => st.giftsPending > 0 ? const GiftPickScreen() : const CollectionScreen()));
}

/// Home button to Raef's collection. Wiggles with a badge when a gift is waiting.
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
    final s = widget.size;
    final has = widget.pending > 0;
    return Bouncy(
      onTap: widget.onTap,
      child: AnimatedBuilder(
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
                child: Text(has ? '🎁' : '🏆', style: TextStyle(fontSize: s * 0.5)),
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
      ),
    );
  }
}
