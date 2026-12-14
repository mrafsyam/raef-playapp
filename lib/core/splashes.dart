import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';
import 'theme.dart';

/// One splash: a full-screen picture (Raf's art) with Raef and a title.
class SplashDef {
  SplashDef({
    required this.id,
    required this.title,
    required this.emoji,
    required this.color,
    required this.pose,
    this.picture,
    this.raefLayer,
    this.raefBox,
  });
  final String id;
  final Map<String, String> title;
  final String emoji;
  final Color color;

  /// Which celebrate pose the placeholder uses (index into celebratePoses).
  final int pose;

  /// `assets/images/splash/splash_<id>.webp` (or .png/.jpg) when Raf's picture is in.
  final String? picture;

  /// Optional Raef cut-out (transparent) animated over the picture.
  final String? raefLayer;

  /// Where the cut-out sits, as fractions of the 16:9 picture (x, y, w, h).
  final Rect? raefBox;

  String titleFor(String lang) => title[lang] ?? title['en'] ?? id;
}

/// The splash list from assets/content/splashes.json. Adding a picture is
/// data only: drop `splash_<id>.webp` into assets/images/splash/.
class Splashes {
  Splashes._();
  static final I = Splashes._();

  final Map<String, SplashDef> _byId = {};
  final Map<String, String> _packs = {};

  bool get loaded => _byId.isNotEmpty;

  Future<void> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    try {
      final j = jsonDecode(await b.loadString('assets/content/splashes.json')) as Map<String, dynamic>;
      var files = <String>{};
      try {
        files = (await AssetManifest.loadFromAssetBundle(b)).listAssets().toSet();
      } catch (_) {}
      String? find(String base) {
        for (final ext in const ['webp', 'png', 'jpg']) {
          final p = 'assets/images/splash/$base.$ext';
          if (files.contains(p)) return p;
        }
        return null;
      }

      _byId.clear();
      _packs.clear();
      for (final e in (j['splashes'] as Map).entries) {
        final id = e.key as String;
        final m = (e.value as Map).cast<String, dynamic>();
        // Two layers only when the scene without Raef is there too.
        final bg = find('splash_${id}_bg');
        _byId[id] = SplashDef(
          id: id,
          title: (m['title'] as Map).cast<String, String>(),
          emoji: m['emoji'] as String? ?? '⭐',
          color: hex(m['color'] as String?),
          pose: (m['pose'] as num?)?.toInt() ?? 0,
          picture: bg ?? find('splash_$id'),
          raefLayer: bg == null ? null : find('splash_${id}_raef'),
          raefBox: m['raef'] is Map
              ? Rect.fromLTWH(
                  ((m['raef'] as Map)['x'] as num).toDouble(),
                  ((m['raef'] as Map)['y'] as num).toDouble(),
                  ((m['raef'] as Map)['w'] as num).toDouble(),
                  ((m['raef'] as Map)['h'] as num).toDouble(),
                )
              : null,
        );
      }
      for (final e in ((j['packs'] as Map?) ?? const {}).entries) {
        _packs[e.key as String] = e.value as String;
      }
    } catch (_) {
      // No splashes: screens open straight away.
    }
  }

  SplashDef? byId(String id) => _byId[id];

  /// The splash before a Quick Game pack: its family, tests share "ujian".
  SplashDef? forPack(Pack p) {
    final id = _packs[p.id] ?? (p.template == 'test' ? 'ujian' : 'quickgame');
    return _byId[id];
  }

  Iterable<SplashDef> get all => _byId.values;
}
