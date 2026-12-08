# Content pack format

A pack file (`assets/content/packs/<id>.json`):

```json
{
  "id": "bm_suku_kata",
  "template": "build_word",
  "lang": "ms",
  "rounds": 6,
  "title": {"ms": "Suku Kata", "en": "Syllables (BM)", "zh": "马来语音节"},
  "icon": "🧩",
  "sticker": "🦌",
  "instruction": {"ms": "Lengkapkan perkataan ikut gambar!", "en": "...", "zh": "..."},
  "items": [ ... ]
}
```

- `lang` is the language of the item content. Plain-string `say` values are spoken in it.
  Per-language maps are shown and spoken in the language the child picked.
- `rounds` is how many items are drawn (randomly) per play.
- `instruction` may contain `{label}`, replaced by the item's `label`. Items can override `instruction`.

## pick
```json
{"prompt": {"text": "Ba + ju"},
 "options": [{"emoji": "👕", "text": "Baju"}, {"emoji": "🐟", "text": "Ikan"}],
 "answer": 0,
 "say": "Ba, ju",
 "optionSay": ["Baju", "Ikan"],
 "shuffle": true}
```
`prompt: {"listen": true}` shows a big speaker: the child answers what they hear (`say`).

## build_word
```json
{"visual": {"emoji": "🦌"}, "parts": ["Ru", "sa"], "given": [0], "extra": ["ju", "gi"], "say": "Rusa"}
```
`given` are pre-filled boxes, `extra` are wrong tiles mixed in.

## match
```json
{"pairs": [[{"text": "A"}, {"text": "a"}], [{"text": "三"}, {"text": "3"}]], "say": ["A", "三"]}
```

## map
Pack: `"map": "maps/malaysia_states.json"`, optional `"mapPortrait"`, `"regions": {"johor": {"ms": "Johor", ...}}`,
`"markers": [ids of tiny regions]`, optional `"colors": {id: "#hex"}`.
Item: `{"target": "johor", "label": {...}, "hint": {"image": "flags/my/johor.png"}}`.
Map files come from `tools/maps.py` (GeoJSON → simplified polygons).

## test
```json
{"id": "ujian_mini", "template": "test", "sources": [{"pack": "bm_suku_kata", "n": 2}, ...], "items": []}
```
Stars: 3 for ≥90% right first time, 2 for ≥60%, else 1. Shows a certificate.

## pick_many
Tap ALL the right answers (e.g. every picture that begins with C).
```json
{"prompt": {"text": "Cc"}, "say": "C", "label": "C",
 "options": [{"emoji": "🐱", "sub": "cat"}, {"emoji": "🚗", "sub": "car"}, {"emoji": "🐶", "sub": "dog"}],
 "answers": [0, 1], "optionSay": ["cat", "car", "dog"]}
```

## Money visual
Any visual can show coins/notes: `{"money": ["s50", "s20", "RM1", "RM5", "RM10"], "crossed": 2}`.
`s10/s20/s50` are sen coins, `RM1/RM5/RM10` are notes, `crossed` crosses out the last N pieces.
`optionAspect` (e.g. 4.2 for sentences) makes pick tiles wide.

Worksheet-style packs (bm_suku_hilang, bm_ayat, bm_cari_huruf, en_sentence, en_find_letter, duit,
ujian_diagnostik) come from `tools/gen_worksheet.py`; run it after `tools/gen_content.py`.

## v1.1 content and gifts
Run the generators in order: `tools/gen_content.py`, `tools/gen_worksheet.py`, `tools/gen_v11.py`
(the last one writes the 13 places in adventure.json). Drawings: `tools/draw_pics.py`.

- Visual `{"clock": 3}` shows an analogue clock at 3 o'clock.
- build_word item `"rtl": true` fills boxes right to left (Jawi).
- pick item `"readAloud"` is spoken when the prompt card is tapped (used for stories).

Gifts live in `assets/content/gifts.json`: `rank` (common/rare/epic/legendary), `from` (first pick number it can
appear at), `emoji` or `image`, and either `wear` (on Raef, fractions of his 424x1100 picture; `shoes`/`cape` are
special; `back`, `flip`, `strap`, `busy`+`alt`) or `place` (in the collection scene: x centre, y bottom, size; drawn back to front by y). One gift pick per place won by stars, plus one
for finishing every game at the final stop.
