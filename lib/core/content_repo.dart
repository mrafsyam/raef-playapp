import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

/// Loads the adventure (stops) and every content pack listed in it.
/// To add content: drop a new pack JSON into assets/content/packs/ and list
/// its id in a stop's "games" in assets/content/adventure.json.
class ContentRepo {
  static Future<Adventure> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final adv = jsonDecode(await b.loadString('assets/content/adventure.json')) as Map<String, dynamic>;
    final stops = (adv['stops'] as List).map((e) => Stop.fromJson((e as Map).cast<String, dynamic>())).toList();
    final ids = <String>{for (final s in stops) ...s.games};
    final packs = <String, Pack>{};
    for (final id in ids) {
      final j = jsonDecode(await b.loadString('assets/content/packs/$id.json')) as Map<String, dynamic>;
      packs[id] = Pack.fromJson(j);
    }
    // Packs referenced by a test pack must be loaded too.
    for (final p in packs.values.toList()) {
      for (final s in (p.raw['sources'] as List? ?? const [])) {
        final sid = (s as Map)['pack'] as String;
        if (!packs.containsKey(sid)) {
          final j = jsonDecode(await b.loadString('assets/content/packs/$sid.json')) as Map<String, dynamic>;
          packs[sid] = Pack.fromJson(j);
        }
      }
    }
    var gifts = <Gift>[];
    try {
      final g = jsonDecode(await b.loadString('assets/content/gifts.json')) as Map<String, dynamic>;
      gifts = (g['gifts'] as List).map((e) => Gift.fromJson((e as Map).cast<String, dynamic>())).toList();
    } catch (_) {}
    return Adventure(stops, packs, gifts);
  }
}
