"""Simple drawings for words that have no emoji (bantal, jag, wig, kucing atas/bawah meja).
Run: python3 tools/draw_pics.py  (needs Pillow + Noto Color Emoji font)"""
import os
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'images', 'pics')
os.makedirs(OUT, exist_ok=True)
INK = (60, 45, 30, 255)
EMOJI = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'


def canvas():
    im = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def emoji(ch, size):
    f = ImageFont.truetype(EMOJI, 109, layout_engine=ImageFont.Layout.BASIC)
    im = Image.new('RGBA', (160, 160), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((10, 10), ch, font=f, embedded_color=True)
    im = im.crop(im.getbbox())
    return im.resize((size, int(size * im.height / im.width)), Image.LANCZOS)


# Pillow (bantal)
im, d = canvas()
fill = (225, 238, 255, 255)
for x, y, dx, dy in [(70, 125, -1, -1), (330, 125, 1, -1), (70, 275, -1, 1), (330, 275, 1, 1)]:
    d.polygon([(x - 25 * dx, y), (x + 38 * dx, y + 38 * dy), (x, y - 25 * dy)], fill=fill, outline=INK)
    d.line([(x - 25 * dx, y), (x + 38 * dx, y + 38 * dy), (x, y - 25 * dy)], fill=INK, width=7)
d.rounded_rectangle((55, 110, 345, 290), radius=60, fill=fill, outline=INK, width=8)
d.arc((90, 140, 310, 260), 200, 340, fill=(160, 185, 220, 255), width=6)
im.save(os.path.join(OUT, 'bantal.png'))

# Jug
im, d = canvas()
d.polygon([(110, 90), (290, 90), (320, 140), (300, 340), (100, 340), (80, 140)], fill=(200, 230, 255, 255), outline=INK)
d.line([(110, 90), (290, 90), (320, 140), (300, 340), (100, 340), (80, 140), (110, 90)], fill=INK, width=8, joint='curve')
d.polygon([(290, 90), (345, 70), (320, 140)], fill=(200, 230, 255, 255), outline=INK)
d.line([(290, 90), (345, 70), (320, 140)], fill=INK, width=8)
d.arc((20, 140, 140, 290), 90, 270, fill=INK, width=14)
d.rectangle((95, 200, 305, 330), fill=(255, 183, 77, 255))
d.line([(96, 200), (304, 200)], fill=INK, width=5)
im.save(os.path.join(OUT, 'jug.png'))

# Wig
im, d = canvas()
brown, dark = (140, 85, 45, 255), (95, 55, 25, 255)
d.pieslice((70, 60, 330, 330), 180, 360, fill=brown, outline=INK, width=8)
d.rectangle((70, 190, 130, 330), fill=brown)
d.rectangle((270, 190, 330, 330), fill=brown)
d.line([(70, 195), (70, 330), (130, 330), (130, 195)], fill=INK, width=8)
d.line([(270, 195), (270, 330), (330, 330), (330, 195)], fill=INK, width=8)
for x in range(100, 320, 30):
    d.line([(200, 75), (x, 190)], fill=dark, width=4)
d.arc((125, 150, 275, 260), 180, 360, fill=INK, width=8)
im.save(os.path.join(OUT, 'wig.png'))


# Cat on / under a table
def table(on):
    im, d = canvas()
    wood = (176, 120, 72, 255)
    top_y = 200 if on else 120
    d.rounded_rectangle((40, top_y, 360, top_y + 30), radius=8, fill=wood, outline=INK, width=6)
    d.rectangle((65, top_y + 30, 90, 370), fill=wood, outline=INK, width=5)
    d.rectangle((310, top_y + 30, 335, 370), fill=wood, outline=INK, width=5)
    d.line([(20, 372), (380, 372)], fill=(120, 160, 90, 255), width=6)
    cat = emoji('🐈', 150)
    if on:
        im.alpha_composite(cat, (125, top_y - cat.height + 6))
    else:
        im.alpha_composite(cat, (125, 368 - cat.height))
    return im


table(True).save(os.path.join(OUT, 'kucing_atas_meja.png'))
table(False).save(os.path.join(OUT, 'kucing_bawah_meja.png'))
print('ok')


# Planets and the Sun (simple shaded circles, bands and rings)
def planet(name, base, bands=None, ring=None, spots=None, r=150):
    im = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
    ball = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
    d = ImageDraw.Draw(ball)
    c = (200, 200)
    d.ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r), fill=base)
    for y0, y1, col in bands or []:
        d.rectangle((0, c[1] - r + y0 * 2 * r, 400, c[1] - r + y1 * 2 * r), fill=col)
    for (x, y, rr, col) in spots or []:
        d.ellipse((x - rr, y - rr * .7, x + rr, y + rr * .7), fill=col)
    mask = Image.new('L', (400, 400), 0)
    ImageDraw.Draw(mask).ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r), fill=255)
    shade = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    for k in range(40):  # light from top-left
        a = int(90 * k / 40)
        sd.ellipse((c[0] - r + 60 - k * 4, c[1] - r + 60 - k * 4, c[0] + r + k * 3, c[1] + r + k * 3), outline=(0, 0, 0, a), width=5)
    ball.alpha_composite(shade)
    hi = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
    ImageDraw.Draw(hi).ellipse((c[0] - r * .6, c[1] - r * .65, c[0] - r * .15, c[1] - r * .25), fill=(255, 255, 255, 70))
    ball.alpha_composite(hi)
    ball.putalpha(Image.composite(ball.getchannel('A'), Image.new('L', (400, 400), 0), mask))
    if ring:
        back = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
        ImageDraw.Draw(back).ellipse((10, 160, 390, 240), outline=ring, width=16)
        im.alpha_composite(back)
        im.alpha_composite(ball)
        front = Image.new('RGBA', (400, 400), (0, 0, 0, 0))
        ImageDraw.Draw(front).ellipse((10, 160, 390, 240), outline=ring, width=16)
        front.paste((0, 0, 0, 0), (0, 0, 400, 200))
        im.alpha_composite(front)
    else:
        im.alpha_composite(ball)
    im.save(os.path.join(OUT, f'planet_{name}.png'))


planet('sun', (255, 193, 7, 255), spots=[(150, 160, 40, (255, 152, 0, 255)), (260, 250, 30, (255, 160, 0, 255))], r=170)
planet('mercury', (158, 158, 158, 255), spots=[(150, 170, 25, (117, 117, 117, 255)), (240, 240, 30, (120, 120, 120, 255)), (230, 140, 15, (110, 110, 110, 255))], r=90)
planet('venus', (240, 190, 110, 255), bands=[(.3, .38, (225, 165, 90, 255)), (.6, .7, (230, 175, 95, 255))], r=120)
planet('earth', (33, 150, 243, 255), spots=[(150, 160, 55, (76, 175, 80, 255)), (250, 250, 60, (76, 175, 80, 255)), (240, 120, 30, (139, 195, 74, 255))], r=125)
planet('mars', (229, 90, 50, 255), spots=[(160, 220, 30, (190, 60, 30, 255)), (250, 160, 20, (200, 70, 35, 255))], r=100)
planet('jupiter', (230, 180, 130, 255), bands=[(.15, .23, (190, 120, 80, 255)), (.35, .45, (210, 150, 100, 255)), (.6, .68, (180, 110, 70, 255)), (.8, .86, (200, 140, 95, 255))], spots=[(250, 260, 30, (200, 80, 50, 255))], r=170)
planet('saturn', (235, 200, 140, 255), bands=[(.3, .4, (215, 175, 115, 255)), (.6, .7, (220, 180, 120, 255))], ring=(200, 170, 120, 255), r=110)
planet('uranus', (128, 222, 234, 255), bands=[(.45, .55, (110, 205, 220, 255))], r=115)
planet('neptune', (48, 100, 220, 255), bands=[(.35, .42, (40, 80, 190, 255)), (.65, .7, (60, 120, 230, 255))], r=115)
print('planets ok')


# Gift drawings: water bottle and binoculars
im, d = canvas()
d.rounded_rectangle((140, 110, 260, 360), radius=40, fill=(79, 195, 247, 255), outline=INK, width=8)
d.rounded_rectangle((165, 60, 235, 115), radius=12, fill=(255, 112, 67, 255), outline=INK, width=7)
d.rectangle((150, 190, 250, 280), fill=(255, 255, 255, 255))
d.line([(150, 190), (250, 190)], fill=INK, width=5)
d.line([(150, 280), (250, 280)], fill=INK, width=5)
im.alpha_composite(emoji('🚀', 70), (165, 200))
im.save(os.path.join(OUT, 'gift_bottle.png'))
im, d = canvas()
for x in (95, 235):
    d.rounded_rectangle((x, 140, x + 110, 300), radius=30, fill=(67, 160, 71, 255), outline=INK, width=8)
    d.ellipse((x + 10, 255, x + 100, 345), fill=(40, 40, 40, 255), outline=INK, width=8)
    d.ellipse((x + 30, 275, x + 60, 305), fill=(144, 202, 249, 255))
d.rectangle((195, 170, 245, 250), fill=(46, 125, 50, 255), outline=INK, width=7)
d.arc((90, 20, 340, 200), 200, 340, fill=(121, 85, 72, 255), width=10)
im.save(os.path.join(OUT, 'gift_binoculars.png'))
print('gifts ok')
