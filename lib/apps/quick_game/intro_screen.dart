import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'adventure_screen.dart';

/// First-launch story: Raef introduces his magic backpack.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  int page = 0;
  static const pages = [('intro1', '🦖'), ('intro2', '🗺️'), ('intro3', '⭐')];

  void _say() {
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(tr(pages[page].$1, lang), lang)]);
  }

  void _next() {
    if (page + 1 < pages.length) {
      setState(() => page++);
      _say();
    } else {
      AppScope.read(context).setIntroSeen();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdventureScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final (key, emoji) = pages[page];
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16 * sc),
            child: Column(
              children: [
                const Align(alignment: Alignment.topRight, child: LangSwitch()),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth > c.maxHeight;
                      final avatar = RaefFigure(
                        height: wide ? c.maxHeight * 0.92 : 600,
                        mood: RaefMood.happy,
                        moodTick: page,
                      );
                      final bubble = GestureDetector(
                        onTap: _say,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: 520 * sc),
                          padding: EdgeInsets.all(20 * sc),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28 * sc),
                            boxShadow: const [
                              BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 5)),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(emoji, style: TextStyle(fontSize: 54 * sc)),
                              SizedBox(height: 8 * sc),
                              Text(tr(key, st.lang), textAlign: TextAlign.center, style: txt(24 * sc, height: 1.25)),
                            ],
                          ),
                        ),
                      );
                      return wide
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                avatar,
                                SizedBox(width: 24 * sc),
                                Flexible(child: bubble),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(child: FittedBox(child: avatar)),
                                SizedBox(height: 16 * sc),
                                bubble,
                              ],
                            );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Container(
                        margin: const EdgeInsets.all(5),
                        width: 14 * sc,
                        height: 14 * sc,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == page ? Palette.orange : Colors.white70,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 10 * sc),
                RoundButton(
                  icon: Icons.arrow_forward_rounded,
                  color: Palette.green,
                  iconColor: Colors.white,
                  size: 92 * sc,
                  onTap: _next,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }
}
