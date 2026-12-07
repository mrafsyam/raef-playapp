import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../core/theme.dart';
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: AnimatedOpacity(
            opacity: _showHint ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Text(tr('holdToOpen', lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: txt(14 * sc)),
            ),
          ),
        ),
        const SizedBox(width: 8),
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
    return Scaffold(
      backgroundColor: Palette.cream,
      appBar: AppBar(
        backgroundColor: Palette.cream,
        title: Text(tr('settings', l), style: txt(22 * sc)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              ListTile(
                title: Text(tr('language', l), style: style),
                trailing: const LangSwitch(),
              ),
              sw('music', st.music, st.setMusic),
              sw('sfx', st.sfx, st.setSfx),
              sw('voice', st.voice, st.setVoice),
              ListTile(
                title: Text(tr('speechRate', l), style: style),
                subtitle: Slider(value: st.speechRate, min: 0.25, max: 0.65, divisions: 8, onChanged: st.setSpeechRate),
              ),
              sw('unlockAll', st.unlockAll, st.setUnlockAll),
              const Divider(),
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
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  "Raef's Adventure Backpack v1.0\nVoice uses the phone's text-to-speech. For the best Bahasa Melayu and 中文 voices, install Google Speech Services and its language packs.",
                  style: txt(13, weight: 400, color: Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
