import 'package:flutter/services.dart';

/// The phone's media volume (Android), so the book reader can make the
/// reading voice louder with a big button. Where the phone can't be asked
/// (web, tests) it keeps a level of its own, 0..10, and the caller turns that
/// into the app's own voice volume.
class PhoneVolume {
  PhoneVolume._();
  static final PhoneVolume I = PhoneVolume._();

  static const _ch = MethodChannel('raef/volume');

  int level = 10;
  int max = 10;

  /// True when [level] is the phone's own volume.
  bool native = false;

  double get fraction => max == 0 ? 0 : level / max;

  Future<void> refresh() async {
    try {
      final r = await _ch.invokeListMethod<int>('get');
      if (r != null && r.length == 2) {
        level = r[0];
        max = r[1];
        native = true;
      }
    } catch (_) {
      native = false;
    }
  }

  /// One press of + or -: about a tenth of the way, at least one step.
  Future<void> step(int dir) async {
    final s = (max / 10).ceil().clamp(1, max == 0 ? 1 : max);
    final want = (level + dir * s).clamp(0, max);
    if (native) {
      try {
        final r = await _ch.invokeListMethod<int>('set', want);
        if (r != null && r.length == 2) {
          level = r[0];
          max = r[1];
          return;
        }
      } catch (_) {
        native = false;
      }
    }
    level = want;
  }
}
