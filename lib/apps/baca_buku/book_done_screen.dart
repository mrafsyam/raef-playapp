import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/books.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/screens/gift_screens.dart';
import 'package:raef_playapp/widgets/gift_button.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';

import 'reader_screen.dart';

/// Book finished: Raef celebrates, stars, the gift bar fills, and every 3rd
/// book a gift is waiting.
class BookDoneScreen extends StatefulWidget {
  const BookDoneScreen({super.key, required this.book, required this.stars});
  final Book book;
  final int stars;
  @override
  State<BookDoneScreen> createState() => _BookDoneScreenState();
}

class _BookDoneScreenState extends State<BookDoneScreen> {
  int shown = 0;
  List<int> opened = [];
  int gain = 0;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final st = AppScope.read(context);
      final lang = st.lang;
      opened = st.recordBook(widget.book.id, widget.stars);
      gain = st.lastGain;
      Sound.I.play(Sfx.win);
      final words = [Speech(tr('bookDone', lang), lang)];
      if (opened.isNotEmpty) words.add(Speech(tr('levelOpened', lang), lang));
      if (st.giftsPending > 0) words.add(Speech(tr('giftReady', lang), lang));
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
      if (opened.isNotEmpty) {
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
    final lang = st.lang;
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // Landscape: Raef celebrating on the left, the result on the right.
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Center(child: RaefCelebrate(height: MediaQuery.sizeOf(context).height * 0.78)),
                  ),
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(12 * sc),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 520 * sc),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: EdgeInsets.all(14 * sc),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30 * sc),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 5)),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      resolveText(widget.book.title, lang),
                                      textAlign: TextAlign.center,
                                      style: txt(20 * sc, weight: 500, color: Palette.ink.withValues(alpha: 0.7)),
                                    ),
                                    SizedBox(height: 4 * sc),
                                    Text(tr('wellDone', lang), style: txt(38 * sc)),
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
                                              size: 76 * sc,
                                              color: i <= shown ? Palette.yellow : Colors.black12,
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (gain > 0 && shown >= widget.stars) ...[
                                      SizedBox(height: 6 * sc),
                                      StarGainChip(gain: gain),
                                    ],
                                    if (opened.isNotEmpty) ...[
                                      SizedBox(height: 8 * sc),
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 8 * sc),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDFF7D8),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          '🔓  ${tr('levelOpened', lang)}\n${tr('level', lang, args: {'n': '${opened.first}'})}',
                                          textAlign: TextAlign.center,
                                          style: txt(22 * sc, color: const Color(0xFF2E7D32)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(height: 14 * sc),
                              if (st.giftsPending > 0)
                                Bouncy(
                                  onTap: () => Navigator.of(
                                    context,
                                  ).pushReplacement(MaterialPageRoute(builder: (_) => const GiftPickScreen())),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 26 * sc, vertical: 14 * sc),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFFFF80AB), Color(0xFFD81B60)]),
                                      borderRadius: BorderRadius.circular(40),
                                      border: Border.all(color: Colors.white, width: 4),
                                      boxShadow: const [BoxShadow(color: Color(0x55D81B60), blurRadius: 16)],
                                    ),
                                    child: Text(
                                      '🎁  ${tr('giftReady', lang)}',
                                      style: txt(28 * sc, color: Colors.white),
                                    ),
                                  ),
                                )
                              else
                                const GiftStarBar(),
                              SizedBox(height: 12 * sc),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  RoundButton(
                                    icon: Icons.replay_rounded,
                                    color: Palette.blue,
                                    iconColor: Colors.white,
                                    size: 64 * sc,
                                    onTap: () => Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(builder: (_) => ReaderScreen(book: widget.book)),
                                    ),
                                  ),
                                  SizedBox(width: 30 * sc),
                                  RoundButton(
                                    icon: Icons.menu_book_rounded,
                                    color: Palette.green,
                                    iconColor: Colors.white,
                                    size: 76 * sc,
                                    onTap: () => Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Positioned.fill(child: IgnorePointer(child: Confetti())),
            ],
          ),
        ),
      ),
    );
  }
}
