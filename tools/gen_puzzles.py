"""Writes the Brain Teaser + Jom Tulis content packs (assets/content/puzzles/).

  mazes.json   - mazes by level. Each maze is built in the app from cols/rows/seed,
                 so it is always solvable. Add a maze = add a line.
  letters.json - stroke font for tracing: every capital letter as strokes, in
                 writing order and direction, on a box 100 units tall.
  jigsaw.json  - jigsaw pictures by level (Raef's book pages), cut by seed in the app.
  wordsearch.json - word search grids (words only -> or down, each exactly once).
  tracing.json - what to trace: syllables / short words per language and level,
                 with a picture word that uses them (BA -> BAJU).

Run: python tools/gen_puzzles.py
"""
import json
import math
import os

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'content', 'puzzles')


# ---------------------------------------------------------------- mazes
GOALS = [  # emoji, ms, en ("Help Raef find {en}!")
    ('🏫', 'sekolah', 'the school'), ('🍦', 'aiskrim', 'the ice cream'), ('🚲', 'basikal', 'his bike'),
    ('🏠', 'rumah', 'his house'), ('⚽', 'bola', 'the ball'), ('🌳', 'taman', 'the park'),
    ('👵', 'nenek', 'Grandma'), ('🎂', 'kek', 'the cake'), ('🐱', 'kucing', 'the cat'),
    ('🏖️', 'pantai', 'the beach'), ('🏪', 'kedai', 'the shop'), ('🍎', 'epal', 'the apple'),
    ('🚌', 'bas sekolah', 'the school bus'), ('🚂', 'kereta api', 'the train'), ('📚', 'buku', 'his books'),
    ('🚀', 'roket', 'the rocket'), ('🦖', 'dinosaur', 'the dinosaur'), ('🌈', 'pelangi', 'the rainbow'),
]
LEVELS = [(1, 4, 5, {'ms': 'Mudah', 'en': 'Easy'}), (2, 6, 7, {'ms': 'Sederhana', 'en': 'Medium'}),
          (3, 7, 9, {'ms': 'Susah', 'en': 'Hard'})]


def mazes():
    out, i = [], 0
    for level, cols, rows, _ in LEVELS:
        for k in range(6):
            emoji, ms, en = GOALS[i]
            out.append({
                'id': f'm{i + 1}', 'level': level, 'cols': cols, 'rows': rows, 'seed': 101 + i * 37,
                'goal': emoji, 'name': {'ms': ms.capitalize(), 'en': en[0].upper() + en[1:]},
                'say': {'ms': f'Tolong Raef cari {ms}!', 'en': f'Help Raef find {en}!'},
            })
            i += 1
    return {'levels': [{'level': l, 'name': n} for l, _, _, n in LEVELS], 'mazes': out}


# ---------------------------------------------------------------- stroke font
def arc(cx, cy, rx, ry, a0, a1, n=None):
    """Points on an ellipse from angle a0 to a1 (degrees, 0 = right, 90 = down)."""
    n = n or max(6, int(abs(a1 - a0) / 12))
    return [[round(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * t / n)), 1),
             round(cy + ry * math.sin(math.radians(a0 + (a1 - a0) * t / n)), 1)] for t in range(n + 1)]


def L(*pts):
    return [list(p) for p in pts]


O_ = arc(40, 50, 36, 50, -90, -450)
P_ = L((8, 0), (30, 0)) + arc(30, 26, 26, 26, -90, 90)[1:-1] + L((30, 52), (8, 52))
LETTERS = {
    'A': (80, [L((40, 0), (5, 100)), L((40, 0), (75, 100)), L((19, 62), (61, 62))]),
    'B': (66, [L((8, 0), (8, 100)),
               L((8, 0), (36, 0)) + arc(36, 24, 24, 24, -90, 90)[1:-1] + L((36, 48), (8, 48)),
               L((8, 48), (38, 48)) + arc(38, 74, 26, 26, -90, 90)[1:-1] + L((38, 100), (8, 100))]),
    'C': (76, [arc(42, 50, 36, 50, -40, -320)]),
    'D': (72, [L((8, 0), (8, 100)), L((8, 0), (24, 0)) + arc(24, 50, 42, 50, -90, 90)[1:-1] + L((24, 100), (8, 100))]),
    'E': (60, [L((8, 0), (8, 100)), L((8, 0), (55, 0)), L((8, 50), (48, 50)), L((8, 100), (55, 100))]),
    'F': (58, [L((8, 0), (8, 100)), L((8, 0), (55, 0)), L((8, 50), (46, 50))]),
    'G': (80, [arc(42, 50, 36, 50, -40, -360), L((46, 52), (78, 52))]),
    'H': (70, [L((8, 0), (8, 100)), L((62, 0), (62, 100)), L((8, 50), (62, 50))]),
    'I': (40, [L((20, 0), (20, 100)), L((4, 0), (36, 0)), L((4, 100), (36, 100))]),
    'J': (56, [L((46, 0), (46, 72)) + arc(26, 72, 20, 28, 0, 180)[1:]]),
    'K': (66, [L((8, 0), (8, 100)), L((60, 0), (8, 56)), L((26, 38), (62, 100))]),
    'L': (56, [L((8, 0), (8, 100), (52, 100))]),
    'M': (86, [L((8, 0), (8, 100)), L((8, 0), (43, 62), (78, 0)), L((78, 0), (78, 100))]),
    'N': (72, [L((8, 0), (8, 100)), L((8, 0), (64, 100)), L((64, 100), (64, 0))]),
    'O': (80, [O_]),
    'P': (62, [L((8, 0), (8, 100)), P_]),
    'Q': (82, [O_, L((50, 72), (80, 102))]),
    'R': (66, [L((8, 0), (8, 100)), P_, L((30, 52), (62, 100))]),
    'S': (62, [arc(31, 25, 26, 25, -35, -270)[:-1] + arc(31, 75, 26, 25, -90, 145)]),
    'T': (62, [L((2, 0), (60, 0)), L((31, 0), (31, 100))]),
    'U': (68, [L((8, 0), (8, 66)) + arc(34, 66, 26, 34, 180, 0)[1:-1] + L((60, 66), (60, 0))]),
    'V': (72, [L((4, 0), (36, 100), (68, 0))]),
    'W': (96, [L((4, 0), (25, 100), (48, 32), (71, 100), (92, 0))]),
    'X': (66, [L((5, 0), (61, 100)), L((61, 0), (5, 100))]),
    'Y': (66, [L((5, 0), (33, 50)), L((61, 0), (33, 50)), L((33, 50), (33, 100))]),
    'Z': (62, [L((5, 0), (57, 0), (5, 100), (57, 100))]),
}


# ---------------------------------------------------------------- what to trace
# (text, example word, emoji). The text is found inside the example word.
MS = {
    1: [('BA', 'BAJU', '👕'), ('BU', 'BUKU', '📖'), ('KA', 'KAKI', '🦶'), ('BO', 'BOLA', '⚽'),
        ('MA', 'MATA', '👁️'), ('SU', 'SUSU', '🥛'), ('RO', 'ROTI', '🍞'), ('KU', 'KUDA', '🐴'),
        ('GI', 'GIGI', '🦷'), ('NA', 'NASI', '🍚'), ('TO', 'TOPI', '🧢'), ('SA', 'SAPU', '🧹')],
    2: [('BAS', 'BAS', '🚌'), ('API', 'API', '🔥'), ('IBU', 'IBU', '👩'), ('UBI', 'UBI', '🍠'),
        ('BEG', 'BEG', '🎒'), ('JAM', 'JAM', '⏰'), ('PAN', 'PANDA', '🐼'), ('LAM', 'LAMPU', '💡'),
        ('BUN', 'BUNGA', '🌸'), ('TAN', 'TANGAN', '✋'), ('KAM', 'KAMBING', '🐐'), ('SAM', 'SAMPAN', '🛶')],
}
EN = {
    1: [('AT', 'CAT', '🐱'), ('AN', 'VAN', '🚐'), ('UG', 'BUG', '🐛'), ('OP', 'MOP', '🧹'),
        ('IG', 'PIG', '🐷'), ('EN', 'HEN', '🐔'), ('UN', 'SUN', '☀️'), ('ED', 'BED', '🛏️'),
        ('OX', 'FOX', '🦊'), ('UP', 'CUP', '☕'), ('IN', 'PIN', '📌'), ('OG', 'DOG', '🐶')],
    2: [('CAT', 'CAT', '🐱'), ('DOG', 'DOG', '🐶'), ('SUN', 'SUN', '☀️'), ('BUS', 'BUS', '🚌'),
        ('CUP', 'CUP', '☕'), ('PAN', 'PAN', '🍳'), ('HAT', 'HAT', '👒'), ('BED', 'BED', '🛏️'),
        ('PIG', 'PIG', '🐷'), ('FOX', 'FOX', '🦊'), ('HEN', 'HEN', '🐔'), ('BUG', 'BUG', '🐛')],
}
TRACE_LEVELS = [
    {'level': 1, 'name': {'ms': 'Suku Kata', 'en': 'Word Endings'}},
    {'level': 2, 'name': {'ms': 'Perkataan Pendek', 'en': 'Short Words'}},
]


def tracing():
    items = []
    for lang, table in (('ms', MS), ('en', EN)):
        for level, rows in table.items():
            for text, word, emoji in rows:
                assert text in word, (text, word)
                items.append({'id': f'{lang}_{text.lower()}', 'lang': lang, 'level': level, 'text': text,
                              'word': word, 'pic': emoji, 'say': text.lower(), 'sayWord': word.lower()})
    return {'rounds': 3, 'levels': TRACE_LEVELS, 'items': items}


# ---------------------------------------------------------------- jigsaw
# Pictures are Raef's own book pages (4:3). Level: (cols, rows, ghost opacity).
JIG_LEVELS = [
    {'level': 1, 'name': {'ms': '6 keping', 'en': '6 pieces'}, 'cols': 3, 'rows': 2, 'ghost': 0.25},
    {'level': 2, 'name': {'ms': '12 keping', 'en': '12 pieces'}, 'cols': 4, 'rows': 3, 'ghost': 0.15},
    {'level': 3, 'name': {'ms': '16 keping', 'en': '16 pieces'}, 'cols': 4, 'rows': 4, 'ghost': 0.0},
]
JIG = {
    1: [('sekolah', 6, 'Sekolah Raef', "Raef's school"), ('taman', 4, 'Gelongsor', 'The slide'),
        ('sekolah', 3, 'Sarapan', 'Breakfast'), ('taman', 5, 'Buaian', 'The swing'),
        ('sekolah', 9, 'Main bola', 'Football')],
    2: [('sekolah', 1, 'Bangun pagi', 'Good morning'), ('sekolah', 5, 'Naik kereta', 'In the car'),
        ('taman', 6, 'Panjat jaring', 'The climbing net'), ('taman', 7, 'Rama-rama', 'The butterfly'),
        ('sekolah', 8, 'Mewarna', 'Colouring')],
    3: [('sekolah', 2, 'Gosok gigi', 'Brushing teeth'), ('sekolah', 7, 'Dalam kelas', 'In class'),
        ('taman', 2, 'Hari cuti', 'Holiday'), ('taman', 9, 'Gol!', 'Goal!'), ('taman', 10, 'Pulang', 'Going home')],
}


def jigsaw():
    out = []
    for level, rows in JIG.items():
        for i, (book, page, ms, en) in enumerate(rows):
            out.append({'id': f'j{level}{i + 1}', 'level': level, 'image': f'images/books/{book}/p{page:02d}.webp',
                        'title': {'ms': ms, 'en': en}, 'seed': 500 + level * 31 + i * 7})
    return {'levels': JIG_LEVELS, 'puzzles': out}


# ---------------------------------------------------------------- word search
# Everyday 3-4 letter words with a picture. Only left-to-right and top-to-bottom.
WS_WORDS = {
    'ms': [('BAS', '🚌'), ('LORI', '🚚'), ('VAN', '🚐'), ('BOT', '🚤'), ('KEK', '🎂'), ('ROTI', '🍞'),
           ('NASI', '🍚'), ('SUSU', '🥛'), ('TEH', '🍵'), ('KOPI', '☕'), ('EPAL', '🍎'), ('IKAN', '🐟'),
           ('AYAM', '🐔'), ('KUDA', '🐴'), ('ULAR', '🐍'), ('JAM', '⏰'), ('BEG', '🎒'), ('PEN', '🖊️'),
           ('BUKU', '📖'), ('SUDU', '🥄'), ('TOPI', '🧢'), ('BAJU', '👕'), ('BOLA', '⚽'), ('API', '🔥'),
           ('KAKI', '🦶'), ('MATA', '👁️'), ('GIGI', '🦷'), ('LARI', '🏃'), ('BACA', '📚'), ('TARI', '💃'),
           ('SAPU', '🧹')],
    'en': [('BUS', '🚌'), ('CAR', '🚗'), ('VAN', '🚐'), ('BIKE', '🚲'), ('BOAT', '⛵'), ('CAT', '🐱'),
           ('DOG', '🐶'), ('FISH', '🐟'), ('CUP', '☕'), ('HAT', '👒'), ('BED', '🛏️'), ('BOX', '📦'),
           ('KEY', '🔑'), ('PEN', '🖊️'), ('BOOK', '📖'), ('BALL', '⚽'), ('DOOR', '🚪'), ('SHOE', '👟'),
           ('CAKE', '🎂'), ('MILK', '🥛'), ('SUN', '☀️'), ('STAR', '⭐'), ('RUN', '🏃'), ('EAT', '🍽️'),
           ('HOP', '🐇'), ('SWIM', '🏊'), ('READ', '📚')],
}
# level: (grid size, word counts, allowed lengths)
WS_LEVELS = {1: (4, (3,), (3,)), 2: (5, (3, 4), (3, 4)), 3: (6, (4,), (3, 4))}
WS_LEVEL_NAMES = [
    {'level': 1, 'name': {'ms': '4×4 · 3 perkataan', 'en': '4×4 · 3 words'}},
    {'level': 2, 'name': {'ms': '5×5 · 3–4 perkataan', 'en': '5×5 · 3–4 words'}},
    {'level': 3, 'name': {'ms': '6×6 · 4 perkataan', 'en': '6×6 · 4 words'}},
]
FILL = 'ABDEGIKLMNOPRSTU'


def lines(grid):
    n = len(grid)
    return [''.join(r) for r in grid] + [''.join(grid[r][c] for r in range(n)) for c in range(n)]


def count(grid, word):
    return sum(line.count(word) for line in lines(grid))


def make_ws(rnd, size, words):
    for _ in range(2000):
        g = [[None] * size for _ in range(size)]
        spots, ok = [], True
        for w, pic in words:
            opts = []
            for d in 'hv':
                for r in range(size):
                    for c in range(size):
                        cells = [(r, c + i) if d == 'h' else (r + i, c) for i in range(len(w))]
                        if any(x >= size or y >= size for x, y in cells):
                            continue
                        if all(g[x][y] in (None, w[i]) for i, (x, y) in enumerate(cells)):
                            opts.append((d, r, c, cells))
            if not opts:
                ok = False
                break
            d, r, c, cells = rnd.choice(opts)
            for i, (x, y) in enumerate(cells):
                g[x][y] = w[i]
            spots.append({'w': w, 'pic': pic, 'say': w.lower(), 'r': r, 'c': c, 'dir': d})
        if not ok:
            continue
        for x in range(size):
            for y in range(size):
                if g[x][y] is None:
                    g[x][y] = rnd.choice(FILL)
        # every word exactly once (reading -> or down), and no word hides inside another line backwards
        if all(count(g, w) == 1 for w, _ in words) and \
                all(''.join(reversed(line)).count(w) == 0 for line in lines(g) for w, _ in words if w != w[::-1]):
            return [''.join(r) for r in g], spots
    raise RuntimeError('could not place', words)


def wordsearch():
    import random
    out = []
    for lang, pool in WS_WORDS.items():
        rnd = random.Random(77 if lang == 'ms' else 78)
        for level, (size, counts, lens) in WS_LEVELS.items():
            usable = [w for w in pool if len(w[0]) in lens and len(w[0]) <= size]
            used = {w: 0 for w in usable}
            for k in range(6):
                n = counts[k % len(counts)]
                # spread the words out: least-used first
                words = sorted(usable, key=lambda w: (used[w], rnd.random()))[:n]
                for w in words:
                    used[w] += 1
                grid, spots = make_ws(rnd, size, words)
                out.append({'id': f'{lang}_w{level}{k + 1}', 'lang': lang, 'level': level, 'grid': grid, 'words': spots})
    return {'levels': WS_LEVEL_NAMES, 'puzzles': out}


def main():
    os.makedirs(OUT, exist_ok=True)
    for t in tracing()['items']:
        for ch in t['text'] + t['word']:
            assert ch in LETTERS, ch
    files = {
        'mazes.json': mazes(),
        'letters.json': {'height': 100, 'gap': 16,
                         'letters': {k: {'w': w, 'strokes': s} for k, (w, s) in LETTERS.items()}},
        'tracing.json': tracing(),
        'jigsaw.json': jigsaw(),
        'wordsearch.json': wordsearch(),
    }
    for name, data in files.items():
        with open(os.path.join(OUT, name), 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        print(name)


if __name__ == '__main__':
    main()
