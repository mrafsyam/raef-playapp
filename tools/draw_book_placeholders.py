"""Placeholder pictures for the new Baca Buku books, until Raf's drawings come in.

Soft pastel scene per book with Raef (one of his poses) and big emoji showing the page.
Skips any page whose picture already exists, so Raf's real pictures are never overwritten.
Use --force to redraw all.  Run from the repo root:  python3 tools/draw_book_placeholders.py
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from draw_books import IMG, OUT, POSE, Scene, W, H, S  # noqa: E402

EMOJI_FONT = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'

# book: (sky top, sky bottom, ground, [cover emoji, p01..p10 emoji], [poses])
BOOKS = {
    'pasaraya': ((255, 225, 200), (255, 245, 225), (225, 205, 170),
                 ['🛒🍎', '🏬', '🛒', '🍎🍌', '🥦🐟', '🥛🍞', '🍪', '☝️🍪', '🧾', '💳', '🛍️']),
    'kolam': ((150, 210, 255), (215, 240, 255), (120, 200, 235),
              ['🏊🛟', '🏊', '🥽', '🛟', '🥶', '💦', '🛟', '🫧', '🛝', '🧺', '🥪']),
    'pantai': ((140, 205, 255), (215, 240, 255), (245, 225, 170),
               ['🏰🌴', '🏖️', '🤲', '🏰', '🌊', '🦀', '🐚', '🌊', '🪁', '🥥', '🌅']),
    'pasarmalam': ((45, 55, 110), (120, 90, 150), (110, 95, 90),
                   ['🏮🎈', '🏮', '💡🏮', '🤝', '🍢', '🥞', '🥤', '🎈🎈', '🎈', '😴', '🌙']),
    'pasarbasah': ((200, 225, 235), (240, 248, 250), (170, 190, 195),
                   ['🐟🧺', '🧺', '💧', '🐟', '🦐', '🦀', '🦑', '🐟', '⚖️', '🌶️🥬', '🍽️']),
    'motosikal': ((150, 205, 255), (220, 240, 255), (150, 150, 155),
                  ['🛵⛑️', '🛵', '⛑️', '⛑️👍', '🛵', '💨', '🔴', '🟢', '🚓', '🚑', '🏠']),
    'cyberjaya': ((160, 210, 255), (225, 242, 255), (140, 205, 130),
                  ['🏢🏞️', '🚗', '🏢', '🛗', '👦👧', '🏞️', '🛝', '🏃', '🏊', '🍜', '👋']),
    'genting': ((185, 205, 220), (235, 240, 245), (95, 160, 100),
                ['🚡🌫️', '⛰️', '🌳', '🚡', '🌫️', '🧥', '🍓', '🚂', '☂️', '☕', '🚡']),
    'berkhemah': ((40, 60, 95), (90, 120, 120), (70, 120, 70),
                  ['⛺⭐', '🏞️', '⛺', '🌧️', '⛺', '🏮', '🔥', '🌽', '📽️', '✨', '💦']),
    'melaka': ((255, 210, 170), (255, 238, 215), (170, 200, 120),
               ['👵🐱', '🚗', '🎶', '👵', '🐱', '🐱', '🏍️', '🏍️', '🍲', '🛺', '🌙']),
    'kemhutan': ((150, 200, 170), (220, 240, 215), (95, 145, 80),
                 ['⛺🌳', '📝🍳', '🚩🎶', '🥾🌳', '🌿💧', '⛺🌿', '🩹🍃', '🛏️', '🪢🌊', '🌊', '🍵', '🐟', '🔥', '🐟🔥', '🍛👍']),
}
POSES = ['wave', 'stand', 'cheer', 'thumb', 'flag', 'kick', 'sit']

_font = None


def emoji(sc, text, cx, cy, size):
    global _font
    if _font is None:
        _font = ImageFont.truetype(EMOJI_FONT, 109)
    chars = [c for c in text if ord(c) > 0x2000 and c not in '️‍']
    tiles = []
    for c in chars:
        im = Image.new('RGBA', (160, 160))
        ImageDraw.Draw(im).text((80, 80), c + ('️' if c in '☝⚖☂' else ''), font=_font,
                                embedded_color=True, anchor='mm')
        bb = im.getbbox()
        if bb:
            tiles.append(im.crop(bb))
    n = len(tiles)
    px = size * S
    gap = int(px * 0.1)
    total = n * px + (n - 1) * gap
    x = cx * S - total // 2
    for t in tiles:
        r = px / max(t.size)
        t = t.resize((int(t.width * r), int(t.height * r)), Image.LANCZOS)
        sc.im.alpha_composite(t, (x + (px - t.width) // 2, cy * S - t.height // 2))
        x += px + gap


def draw(book, k, top, bottom, ground, emo):
    sc = Scene(top=top, bottom=bottom)
    sc.rect(-10, 700, W + 10, H + 10, ground, outline=False)
    sc.line([(0, 700), (W, 700)], w=4)
    # soft card behind the emoji
    sc.d.rounded_rectangle([620 * S, 170 * S, 1130 * S, 640 * S], 60 * S, fill=(255, 252, 245), outline=(60, 45, 35), width=5 * S)
    emoji(sc, emo, 875, 405, 300 if len(emo) <= 2 else 200)
    sc.raef(POSES[k % len(POSES)], 330, 860, 560)
    return sc


def main():
    force = '--force' in sys.argv
    for book, (top, bottom, ground, emos) in BOOKS.items():
        d = os.path.join(OUT, book)
        os.makedirs(d, exist_ok=True)
        for k, emo in enumerate(emos):
            name = 'cover.webp' if k == 0 else f'p{k:02d}.webp'
            path = os.path.join(d, name)
            if os.path.exists(path) and not force:
                continue
            draw(book, k, top, bottom, ground, emo).save(path)
        print(book, 'done')


if __name__ == '__main__':
    main()
