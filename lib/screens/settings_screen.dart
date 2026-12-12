import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../core/version.dart';
import '../widgets/common.dart';

/// Gear button that opens parent settings only after a long press,
/// so little fingers don't wander in.
class ParentGateButton extends StatefulWidget {
  const ParentGateButton({super.key});
  @override
  State<ParentGateButton> createState() => _ParentGateButtonState();
}

class _ParentGateButtonState extends State<ParentGateButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _c.reset();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
      }
    });
  Timer? _hint;
  bool _showHint = false;

  @override
  void dispose() {
    _c.dispose();
    _hint?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    final lang = AppScope.of(context).lang;
    // The hint floats above the gear (it never takes room from the row it
    // sits in, so it can't be squeezed into a sliver on small phones).
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomRight,
      children: [
        Positioned(
          right: 0,
          bottom: 62 * sc,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _showHint ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: 190 * sc,
                padding: EdgeInsets.symmetric(horizontal: 12 * sc, vertical: 8 * sc),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: Row(
                  children: [
                    Text('👆', style: TextStyle(fontSize: 22 * sc)),
                    SizedBox(width: 6 * sc),
                    Expanded(child: Text(tr('holdToOpen', lang), style: txt(14 * sc, height: 1.15))),
                  ],
                ),
              ),
            ),
          ),
        ),
        GestureDetector(
          onTapDown: (_) => _c.forward(),
          onTapUp: (_) {
            if (_c.value < 1) {
              _c.reverse();
              setState(() => _showHint = true);
              _hint?.cancel();
              _hint = Timer(const Duration(seconds: 2), () {
                if (mounted) setState(() => _showHint = false);
              });
            }
          },
          onTapCancel: () => _c.reverse(),
          child: SizedBox(
            width: 56 * sc,
            height: 56 * sc,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), shape: BoxShape.circle),
                ),
                AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => SizedBox(
                    width: 52 * sc,
                    height: 52 * sc,
                    child: CircularProgressIndicator(
                      value: _c.value,
                      strokeWidth: 5,
                      color: Palette.orange,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                ),
                Icon(Icons.settings_rounded, color: Palette.ink.withValues(alpha: 0.6), size: 30 * sc),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final l = st.lang;
    final sc = uiScale(context).clamp(1.0, 1.3);
    final style = txt(18 * sc);
    Widget sw(String key, bool v, void Function(bool) f) => SwitchListTile(
      title: Text(tr(key, l), style: style),
      value: v,
      onChanged: f,
    );
    Widget group(String? title, List<Widget> children) => Padding(
      padding: EdgeInsets.only(bottom: 14 * sc),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: EdgeInsets.fromLTRB(8 * sc, 0, 8 * sc, 6 * sc),
              child: Text(title, style: txt(15 * sc, color: Palette.ink.withValues(alpha: 0.6))),
            ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20 * sc),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 3))],
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(children: children),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        backgroundColor: Palette.cream,
        surfaceTintColor: Colors.transparent,
        title: Text(tr('settings', l), style: txt(22 * sc)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560 * sc),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16 * sc, 8 * sc, 16 * sc, 24 * sc),
            children: [
              group(null, [
                ListTile(
                  title: Text(tr('language', l), style: style),
                  trailing: const LangSwitch(),
                ),
              ]),
              group(tr('soundGroup', l), [
                sw('music', st.music, st.setMusic),
                sw('sfx', st.sfx, st.setSfx),
                sw('voice', st.voice, st.setVoice),
                ListTile(
                  title: Text(tr('speechRate', l), style: style),
                  subtitle: Slider(
                    value: st.speechRate,
                    min: 0.25,
                    max: 0.65,
                    divisions: 8,
                    onChanged: st.setSpeechRate,
                  ),
                ),
              ]),
              group(tr('playGroup', l), [
                sw('unlockAll', st.unlockAll, st.setUnlockAll),
                ListTile(
                  title: Text(tr('progress', l), style: style),
                  trailing: Text('⭐ ${st.totalStars}', style: style),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Palette.red),
                  title: Text(tr('reset', l), style: style.copyWith(color: Palette.red)),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        content: Text(tr('resetConfirm', l), style: style),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel', l))),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('yes', l))),
                        ],
                      ),
                    );
                    if (ok == true) st.resetProgress();
                  },
                ),
              ]),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8 * sc),
                child: Text(
                  "Learn&Play v$kAppVersion\nVoice uses the phone's text-to-speech. For the best Bahasa Melayu and 中文 voices, install Google Speech Services and its language packs.",
                  style: txt(13 * sc, weight: 400, color: Colors.black54, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
