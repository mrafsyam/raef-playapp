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
