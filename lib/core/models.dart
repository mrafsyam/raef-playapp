// Data models for content packs. All learning content lives in JSON under
// assets/content, so new questions or whole new games are added as data.

/// Text that can be a plain string or a per-language map {"ms":..,"en":..,"zh":..}.
String resolveText(dynamic v, String lang) {
  if (v == null) return '';
  if (v is String) return v;
  if (v is num) return v.toString();
  if (v is Map) {
    final m = v.cast<String, dynamic>();
    return (m[lang] ?? m['en'] ?? m['ms'] ?? (m.values.isEmpty ? '' : m.values.first)).toString();
  }
  return v.toString();
}

/// Something spoken by the voice: text plus the language to speak it in.
class Speech {
  final String text;
  final String lang;
  const Speech(this.text, this.lang);
}

/// Resolve a "say" value. A per-language map is spoken in the UI language,
/// a plain string is spoken in the pack's content language.
Speech? resolveSpeech(dynamic v, String uiLang, String? contentLang) {
  if (v == null) return null;
  if (v is Map) return Speech(resolveText(v, uiLang), uiLang);
  final s = v.toString();
  if (s.isEmpty) return null;
  return Speech(s, contentLang ?? uiLang);
}

/// A picture / text shown on a card.
class Visual {
  final dynamic text; // String or per-language map
  final String? emoji;
  final String? image; // asset path under assets/
  final String? svg; // asset path under assets/
  final String? color; // "#RRGGBB" colour blob (or shape colour)
  final String? shape; // circle, square, triangle, star, heart, rectangle, oval, diamond
  final int? count; // repeat emoji N times
  final dynamic sub; // small caption under the visual
  final bool listen; // shows a big speaker button instead of content
  final List<String>? money; // coins/notes: s10 s20 s50 (sen), RM1 RM5 RM10
  final int? clock; // analogue clock showing this hour (1-12), minute hand at 12
  final int crossed; // how many of the money pieces (from the end) are crossed out

  const Visual({
    this.text,
    this.emoji,
    this.image,
    this.svg,
    this.color,
    this.shape,
    this.count,
    this.sub,
    this.listen = false,
    this.money,
    this.clock,
    this.crossed = 0,
  });

  factory Visual.fromJson(dynamic j) {
    if (j == null) return const Visual();
    if (j is String) return Visual(text: j);
    final m = (j as Map).cast<String, dynamic>();
    return Visual(
      text: m['text'],
      emoji: m['emoji'] as String?,
      image: m['image'] as String?,
      svg: m['svg'] as String?,
      color: m['color'] as String?,
      shape: m['shape'] as String?,
      count: (m['count'] as num?)?.toInt(),
      sub: m['sub'],
      listen: m['listen'] == true,
      money: (m['money'] as List?)?.map((e) => e.toString()).toList(),
      crossed: (m['crossed'] as num?)?.toInt() ?? 0,
      clock: (m['clock'] as num?)?.toInt(),
    );
  }

  /// Identity used to compare tiles / options.
  String key(String lang) =>
      '${resolveText(text, lang)}|$emoji|$image|$svg|$color|$shape|$count|${money?.join(',')}|$crossed|$clock';
}

class Pack {
  final String id;
  final String template; // pick, build_word, match, map, test
  final dynamic title;
  final String icon;
  final String sticker;
  final dynamic instruction;
  final String? lang; // content language: ms, en, zh
  final int rounds;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic> raw;

  Pack({
    required this.id,
    required this.template,
    required this.title,
    required this.icon,
    required this.sticker,
    required this.instruction,
    required this.lang,
    required this.rounds,
    required this.items,
    required this.raw,
  });

  factory Pack.fromJson(Map<String, dynamic> j) => Pack(
    id: j['id'] as String,
    template: j['template'] as String,
    title: j['title'],
    icon: (j['icon'] ?? '⭐') as String,
    sticker: (j['sticker'] ?? j['icon'] ?? '⭐') as String,
    instruction: j['instruction'],
    lang: j['lang'] as String?,
    rounds: (j['rounds'] as num?)?.toInt() ?? 6,
    items: ((j['items'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList(),
    raw: j,
  );
}

class Stop {
  final String id;
  final dynamic title;
  final dynamic story;
  final String icon;
  final String color;
  final int unlockStars;
  final List<String> games;

  Stop({
    required this.id,
    required this.title,
    required this.story,
    required this.icon,
    required this.color,
    required this.unlockStars,
    required this.games,
  });

  factory Stop.fromJson(Map<String, dynamic> j) => Stop(
    id: j['id'] as String,
    title: j['title'],
    story: j['story'],
    icon: (j['icon'] ?? '📍') as String,
    color: (j['color'] ?? '#4CAF50') as String,
    unlockStars: (j['unlockStars'] as num?)?.toInt() ?? 0,
    games: ((j['games'] as List?) ?? const []).cast<String>(),
  );
}

class Adventure {
  final List<Stop> stops;
  final Map<String, Pack> packs;
  final List<Gift> gifts;
  final List<GiftPlace> places;
  Adventure(this.stops, this.packs, [this.gifts = const [], this.places = const []]);
}

/// One place of Raef's Collection (gifts.json "places"): its own background,
/// and the gifts whose `place.at` names it stand there.
class GiftPlace {
  final String id;
  final dynamic name;
  final dynamic short;
  final String icon; // id of the gift whose picture is the place's tab icon
  final String bg;
  final bool dark;
  final double raefX; // where Raef stands, fraction of the stage width
  GiftPlace.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      name = j['name'],
      short = j['short'] ?? j['name'],
      icon = (j['icon'] ?? '') as String,
      bg = j['bg'] as String,
      dark = j['dark'] == true,
      raefX = (j['raefX'] as num?)?.toDouble() ?? 0.5;
}

/// A collectible reward (assets/content/gifts.json).
/// rank: common, rare, epic, legendary. from: first gift number it can be offered at.
/// wear: where it sits on Raef (fractions of his picture); place: where it sits in the collection scene.
class Gift {
  final String id;
  final String rank;
  final int from;
  final dynamic name;
  final String? emoji;
  final String? image;
  final Map<String, dynamic>? wear;
  final Map<String, dynamic>? place;

  /// One short line about the gift, shown on its info card.
  final dynamic info;

  Gift.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      rank = (j['rank'] ?? 'common') as String,
      from = (j['from'] as num?)?.toInt() ?? 1,
      name = j['name'],
      emoji = j['emoji'] as String?,
      image = j['image'] as String?,
      wear = (j['wear'] as Map?)?.cast<String, dynamic>(),
      place = (j['place'] as Map?)?.cast<String, dynamic>(),
      info = j['info'];

  /// The collection place this gift stands in (null for worn gifts).
  String? get placeId => place?['at'] as String?;

  static const ranks = ['common', 'rare', 'epic', 'legendary'];
  int get rankIndex => ranks.indexOf(rank).clamp(0, 3);
}
