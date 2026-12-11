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

## Baca Buku (books)

Books live in `assets/content/books/`. `index.json` lists the levels (1 Mudah,
2 Sederhana, 3 Susah) and the book ids in shelf order. Each book is
`books/<id>.json`:

```json
{
  "id": "sekolah",
  "level": 1,
  "title": {"ms": "Raef Pergi ke Sekolah", "en": "Raef Goes to School"},
  "cover": "images/books/sekolah/cover.webp",
  "pages": [
    {"image": "images/books/sekolah/p01.webp",
     "text": {"ms": "Hari sudah pagi. Raef bangun dari katil.", "en": "It is morning. Raef gets out of bed."},
     "audio": {"ms": "sounds/books/sekolah_p01_ms.mp3"}}
  ],
  "questions": [ ...same items as the "pick" template... ]
}
```

- A book shows on the shelf for every language its `title` has; the page text is
  read in the app language. Keep pages to 1-2 short sentences.
- `audio` is optional: a recorded narration file (e.g. a parent's voice) played
  instead of the phone's voice. Without it the phone reads the page and lights up
  each word as it is read.
- Finishing every book of a level (in the current language) opens the next level.
  Every 3 finished books earn a gift pick (shared with Quick Game).
- Add the book's picture folder to `pubspec.yaml` assets (a test checks this).
- `tools/draw_books.py` draws the two sample books and the home tile pictures.

## Brain Teaser mazes and Jom Tulis tracing (assets/content/puzzles)

Made by `python tools/gen_puzzles.py`; edit the lists in that script, or the JSON directly.

- `mazes.json`: `levels` (names) and `mazes`: `{"id","level","cols","rows","seed","goal":"🏫","name":{..},"say":{..}}`.
  The app builds the maze from cols/rows/seed (always solvable, same on every device) and turns it so
  the long side follows the screen. Finishing every maze of a level opens the next level.
- `letters.json`: stroke font. Every capital letter is a list of strokes in writing order and direction,
  as points on a box 100 units tall (`w` = letter width).
- `tracing.json`: `rounds` (guide fades each round) and `items`:
  `{"id","lang":"ms"|"en","level","text":"BA","word":"BAJU","pic":"👕","say":"ba","sayWord":"baju"}`.
  `text` must appear inside `word` (it is coloured in the picture word). Chinese uses the Malay list for now.
- Every 3 finished mazes, and every 3 traced items, earn one gift pick (`AppState.puzzlesPerGift`).

### Jigsaw and Word Search (Brain Teaser)
- `jigsaw.json`: `levels` (cols, rows, ghost opacity: 3×2 25%, 4×3 15%, 4×4 none) and `puzzles` (`id`, `level`, `image` under assets/, `title` {ms,en}, `seed`). The seed fixes where the tabs go, so a picture always cuts the same way. A new jigsaw = an image + one line.
- `wordsearch.json`: `levels` (4×4, 5×5, 6×6) and `puzzles` per language: `grid` (rows of letters) and `words` (`w`, `pic` emoji, `say`, start `r`,`c`, `dir` "h" or "v"). Words only go right or down and appear once. `tools/gen_puzzles.py` makes them and checks the rules.
- Progress: prefs `puzzleStars` keys `jig:<id>` and `word:<id>`. Every 3 finished of a type = 1 gift.

### Shadow Match / Padanan Bayang (Brain Teaser)
- `shadows.json`: `levels` (Tahap 1 age 4: `size` 0.30 of the picture height, `glow` true; Tahap 2 age 5 challenge: size 0.19, no glow) and `puzzles` (`id`, `level`, `scene`, `title` {ms,en}, `items`).
- Item: `e` emoji (the colour picture; its shadow is the same emoji painted dark), `ms`, `en` words (spoken "Payung, Umbrella!" on a match), `x`,`y` centre as a fraction of the 16:9 picture, `tilt` starting turn in degrees (multiple of 45; 0 in Tahap 1). Pieces turn 45° per tap; a piece within 45° of upright straightens itself on its shadow.
- Backgrounds are Raf's drawings: `assets/images/shadow/<scene>.webp` (1600×900). Put spots on open areas (mat, grass, road, sky, sand). `tools/gen_puzzles.py` writes the file; the test checks spots don't overlap.
- Progress: prefs `puzzleStars` key `shadow:<id>`. Every 3 done = 1 gift.
