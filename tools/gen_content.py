"""Generates the v1 content packs in assets/content/.

The app only reads the JSON files; this script is just a convenient way to
write lots of items. New packs can also be written by hand (see docs/CONTENT.md).
Run: python3 tools/gen_content.py
"""
import json, os, random

random.seed(7)
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'content')
PACKS = os.path.join(ROOT, 'packs')
os.makedirs(PACKS, exist_ok=True)

def L(ms, en, zh):
    return {'ms': ms, 'en': en, 'zh': zh}

def write_pack(p):
    with open(os.path.join(PACKS, p['id'] + '.json'), 'w', encoding='utf-8') as f:
        json.dump(p, f, ensure_ascii=False, indent=1)

def others(pool, n, exclude, key=lambda x: x):
    c = [x for x in pool if key(x) != key(exclude)]
    random.shuffle(c)
    return c[:n]

def pick_item(prompt, options, answer_idx, **kw):
    d = {'prompt': prompt, 'options': options, 'answer': answer_idx}
    d.update(kw)
    return d

# ---------------------------------------------------------------- BM
BM_WORDS = [  # word, syllables, emoji
    ('Rusa', ['Ru', 'sa'], '🦌'), ('Lori', ['Lo', 'ri'], '🚚'), ('Baju', ['Ba', 'ju'], '👕'),
    ('Keju', ['Ke', 'ju'], '🧀'), ('Gigi', ['Gi', 'gi'], '🦷'), ('Bola', ['Bo', 'la'], '⚽'),
    ('Buku', ['Bu', 'ku'], '📖'), ('Kuda', ['Ku', 'da'], '🐴'), ('Topi', ['To', 'pi'], '🧢'),
    ('Roti', ['Ro', 'ti'], '🍞'), ('Susu', ['Su', 'su'], '🥛'), ('Kaki', ['Ka', 'ki'], '🦶'),
    ('Mata', ['Ma', 'ta'], '👁️'), ('Bunga', ['Bu', 'nga'], '🌸'), ('Pisang', ['Pi', 'sang'], '🍌'),
    ('Kereta', ['Ke', 're', 'ta'], '🚗'), ('Rumah', ['Ru', 'mah'], '🏠'), ('Ikan', ['I', 'kan'], '🐟'),
    ('Ayam', ['A', 'yam'], '🐔'), ('Kucing', ['Ku', 'cing'], '🐱'), ('Lampu', ['Lam', 'pu'], '💡'),
    ('Payung', ['Pa', 'yung'], '☂️'), ('Bulan', ['Bu', 'lan'], '🌙'), ('Kasut', ['Ka', 'sut'], '👟'),
    ('Epal', ['E', 'pal'], '🍎'), ('Gajah', ['Ga', 'jah'], '🐘'), ('Itik', ['I', 'tik'], '🦆'),
    ('Kunci', ['Kun', 'ci'], '🔑'), ('Bintang', ['Bin', 'tang'], '⭐'), ('Kapal', ['Ka', 'pal'], '🚢'),
    ('Telur', ['Te', 'lur'], '🥚'), ('Jam', ['Jam'], '⏰'), ('Lebah', ['Le', 'bah'], '🐝'),
    ('Ular', ['U', 'lar'], '🐍'), ('Nanas', ['Na', 'nas'], '🍍'), ('Tangan', ['Ta', 'ngan'], '✋'),
    ('Durian', ['Du', 'ri', 'an'], '🌰'), ('Harimau', ['Ha', 'ri', 'mau'], '🐯'), ('Sudu', ['Su', 'du'], '🥄'),
    ('Kek', ['Kek'], '🎂'), ('Bas', ['Bas'], '🚌'), ('Wau', ['Wau'], '🪁'),
]
# Durian emoji is a chestnut: drop it; Jam/Kek/Bas/Wau are 1 syllable: not for syllable games.
BM_WORDS = [w for w in BM_WORDS if w[0] != 'Durian']
SYL_WORDS = [w for w in BM_WORDS if len(w[1]) >= 2]
ALL_SYL = sorted({s.lower() for w in SYL_WORDS for s in w[1]})

suku = []
for word, syl, emo in SYL_WORDS:
    missing = len(syl) - 1
    extra = others(ALL_SYL, 2, syl[missing].lower())
    suku.append({'visual': {'emoji': emo}, 'parts': syl, 'given': list(range(missing)), 'extra': extra, 'say': word})
write_pack({
    'id': 'bm_suku_kata', 'template': 'build_word', 'lang': 'ms', 'rounds': 20,
    'title': L('Suku Kata', 'Syllables (BM)', '马来语音节'), 'icon': '🧩', 'sticker': '🦌',
    'instruction': L('Lengkapkan perkataan ikut gambar!', 'Finish the Malay word for the picture!', '看图完成马来语单词!'),
    'items': suku,
})

cantum = []
two = [w for w in SYL_WORDS if len(w[1]) == 2]
for word, syl, emo in two:
    opts_w = [(word, emo)] + [(o[0], o[2]) for o in others(two, 2, (word, syl, emo), key=lambda x: x[0])]
    random.shuffle(opts_w)
    cantum.append(pick_item({'text': f'{syl[0]} + {syl[1]}'},
                            [{'emoji': e, 'text': w} for w, e in opts_w],
                            [w for w, _ in opts_w].index(word),
                            say=f'{syl[0]}, {syl[1]}', sayAfter=word))
write_pack({
    'id': 'bm_cantum', 'template': 'pick', 'lang': 'ms', 'rounds': 20,
    'title': L('Cantum Suku Kata', 'Join Syllables', '拼音节'), 'icon': '➕', 'sticker': '🧸',
    'instruction': L('Cantumkan suku kata. Pilih perkataan yang betul!', 'Join the syllables. Pick the right word!', '把音节拼起来,选出正确的词!'),
    'items': cantum,
})

EJA_BM = [  # everyday objects and verbs, split into syllables
    ('basikal', 'ba-si-kal', '🚲'), ('pintu', 'pin-tu', '🚪'), ('sofa', 'so-fa', '🛋️'), ('kerusi', 'ke-ru-si', '🪑'),
    ('tingkap', 'ting-kap', '🪟'), ('cawan', 'ca-wan', '☕'), ('katil', 'ka-til', '🛏️'), ('gunting', 'gun-ting', '✂️'),
    ('pensel', 'pen-sel', '✏️'), ('sabun', 'sa-bun', '🧼'), ('sikat', 'si-kat', '🪮'), ('payung', 'pa-yung', '☂️'),
    ('kasut', 'ka-sut', '👟'), ('seluar', 'se-lu-ar', '👖'), ('stokin', 'sto-kin', '🧦'), ('kereta', 'ke-re-ta', '🚗'),
    ('lampu', 'lam-pu', '💡'), ('cermin', 'cer-min', '🪞'), ('kunci', 'kun-ci', '🔑'), ('sudu', 'su-du', '🥄'),
    ('garpu', 'gar-pu', '🍴'), ('telefon', 'te-le-fon', '📱'), ('televisyen', 'te-le-vi-syen', '📺'), ('penyapu', 'pe-nya-pu', '🧹'),
    ('beg', 'beg', None), ('nasi', 'na-si', '🍚'), ('roti', 'ro-ti', '🍞'), ('susu', 'su-su', '🥛'), ('bola', 'bo-la', '⚽'),
    ('makan', 'ma-kan', '🍽️'), ('minum', 'mi-num', '🥤'), ('tidur', 'ti-dur', '😴'), ('mandi', 'man-di', '🛁'),
    ('lari', 'la-ri', '🏃'), ('baca', 'ba-ca', '📖'), ('tulis', 'tu-lis', '✍️'), ('nyanyi', 'nya-nyi', '🎤'),
    ('masak', 'ma-sak', '🍳'), ('menari', 'me-na-ri', '💃'), ('berenang', 'be-re-nang', '🏊'), ('menangis', 'me-na-ngis', '😢'),
    ('ketawa', 'ke-ta-wa', '😂'), ('sapu', 'sa-pu', '🧹'), ('main', 'ma-in', '🧸'), ('tolak', 'to-lak', '🛒'),
]
EJA_BM = [w for w in EJA_BM if w[2] and '-' in w[1]]
EJA_SYL = sorted({x.upper() for w in EJA_BM for x in w[1].split('-')} | {x.upper() for x in ALL_SYL})
eja = []
for word, split, emo in EJA_BM:
    parts = [x.upper() for x in split.split('-')]
    extra = others([x for x in EJA_SYL if x not in parts], 3 if len(parts) <= 2 else 2, None)
    eja.append({'visual': {'emoji': emo}, 'parts': parts, 'given': [], 'extra': extra, 'say': word})
write_pack({
    'id': 'bm_eja', 'template': 'build_word', 'lang': 'ms', 'rounds': 20,
    'title': L('Eja Suku Kata', 'Spell by Syllables (BM)', '马来语拼读'), 'icon': '🔤', 'sticker': '🚲',
    'instruction': L('Dengar, kemudian eja ikut suku kata!', 'Listen, then spell the Malay word by syllables!', '听一听,按音节拼出马来语单词!'),
    'items': eja,
})

awal = []
by_first = {}
for word, syl, emo in BM_WORDS:
    by_first.setdefault(word[0], []).append((word, emo))
for word, syl, emo in BM_WORDS:
    ch = word[0]
    wrong = [w for w in BM_WORDS if w[0][0] != ch]
    random.shuffle(wrong)
    opts = [(word, emo)] + [(w[0], w[2]) for w in wrong[:2]]
    random.shuffle(opts)
    awal.append(pick_item({'text': ch + ch.lower()}, [{'emoji': e} for _, e in opts],
                          [w for w, _ in opts].index(word), say=ch, optionSay=[w for w, _ in opts]))
write_pack({
    'id': 'bm_huruf_awal', 'template': 'pick', 'lang': 'ms', 'rounds': 20,
    'title': L('Huruf Awal', 'First Letter (BM)', '首字母(马来语)'), 'icon': '🅱️', 'sticker': '🐝',
    'instruction': L('Gambar mana bermula dengan huruf ini?', 'Which picture starts with this letter in Malay?', '哪个图片的马来语以这个字母开头?'),
    'items': awal,
})

COLORS = [
    ('#E53935', L('merah', 'red', '红色')), ('#1E88E5', L('biru', 'blue', '蓝色')),
    ('#FDD835', L('kuning', 'yellow', '黄色')), ('#43A047', L('hijau', 'green', '绿色')),
    ('#FB8C00', L('oren', 'orange', '橙色')), ('#8E24AA', L('ungu', 'purple', '紫色')),
    ('#F06292', L('merah jambu', 'pink', '粉红色')), ('#212121', L('hitam', 'black', '黑色')),
    ('#FFFFFF', L('putih', 'white', '白色')), ('#795548', L('coklat', 'brown', '棕色')),
]
SHAPES = [
    ('circle', L('bulatan', 'circle', '圆形')), ('square', L('segi empat sama', 'square', '正方形')),
    ('triangle', L('segi tiga', 'triangle', '三角形')), ('rectangle', L('segi empat tepat', 'rectangle', '长方形')),
    ('star', L('bintang', 'star', '星形')), ('heart', L('hati', 'heart', '心形')),
    ('oval', L('bujur', 'oval', '椭圆形')), ('diamond', L('berlian', 'diamond', '菱形')),
]
wb = []
for c, name in COLORS:
    opts = [(c, name)] + others(COLORS, 3, (c, name), key=lambda x: x[0])
    random.shuffle(opts)
    wb.append(pick_item({'text': name}, [{'color': o[0]} for o in opts], [o[0] for o in opts].index(c),
                        instruction=L('Tekan warna {label}!', 'Tap the colour {label}!', '点一点{label}!'),
                        label=name, say=name, optionSay=[o[1] for o in opts]))
shape_colors = ['#E53935', '#1E88E5', '#43A047', '#FB8C00', '#8E24AA', '#F06292']
for s, name in SHAPES:
    opts = [(s, name)] + others(SHAPES, 3, (s, name), key=lambda x: x[0])
    random.shuffle(opts)
    wb.append(pick_item({'text': name}, [{'shape': o[0], 'color': random.choice(shape_colors)} for o in opts],
                        [o[0] for o in opts].index(s),
                        instruction=L('Tekan bentuk {label}!', 'Tap the {label}!', '点一点{label}!'),
                        label=name, say=name, optionSay=[o[1] for o in opts]))
write_pack({
    'id': 'warna_bentuk', 'template': 'pick', 'rounds': 20,
    'title': L('Warna & Bentuk', 'Colours & Shapes', '颜色和形状'), 'icon': '🎨', 'sticker': '🌈',
    'instruction': L('Tekan yang betul!', 'Tap the right one!', '点正确的!'),
    'items': wb,
})

# ---------------------------------------------------------------- Numbers
EMOJI_COUNT = ['🍎', '🐟', '⭐', '🚗', '🎈', '🐤', '🍌', '⚽', '🌸', '🍪']
NUM_WORDS = {1: L('satu', 'one', '一'), 2: L('dua', 'two', '二'), 3: L('tiga', 'three', '三'), 4: L('empat', 'four', '四'),
             5: L('lima', 'five', '五'), 6: L('enam', 'six', '六'), 7: L('tujuh', 'seven', '七'), 8: L('lapan', 'eight', '八'),
             9: L('sembilan', 'nine', '九'), 10: L('sepuluh', 'ten', '十')}
kira = []
for n in range(1, 11):
    for e in random.sample(EMOJI_COUNT, 2):
        opts = [n] + random.sample([x for x in range(1, 11) if x != n and abs(x - n) <= 3], 2)
        random.shuffle(opts)
        kira.append(pick_item({'emoji': e, 'count': n}, [{'text': str(o)} for o in opts], opts.index(n),
                              optionSay=[NUM_WORDS[o] for o in opts]))
write_pack({
    'id': 'kira', 'template': 'pick', 'rounds': 20,
    'title': L('Jom Kira', "Let's Count", '数一数'), 'icon': '🔢', 'sticker': '🎈',
    'instruction': L('Ada berapa? Kira dan tekan nombornya.', 'How many? Count and tap the number.', '有几个?数一数,点出数字。'),
    'items': kira,
})

bk = []
for i in range(30):
    big = random.random() < 0.5
    hi = 10 if i < 14 else 99
    nums = random.sample(range(0, hi + 1), 3)
    target = max(nums) if big else min(nums)
    bk.append(pick_item({'emoji': '🐘' if big else '🐭', 'sub': L('paling besar' if big else 'paling kecil',
                                                                     'biggest' if big else 'smallest',
                                                                     '最大' if big else '最小')},
                        [{'text': str(n)} for n in nums], nums.index(target),
                        instruction=L('Tekan nombor paling besar!' if big else 'Tekan nombor paling kecil!',
                                      'Tap the biggest number!' if big else 'Tap the smallest number!',
                                      '点出最大的数字!' if big else '点出最小的数字!'),
                        optionSay=[str(n) for n in nums], shuffle=False))
write_pack({
    'id': 'besar_kecil', 'template': 'pick', 'rounds': 20,
    'title': L('Besar & Kecil', 'Big & Small', '大和小'), 'icon': '🐘', 'sticker': '🐭',
    'instruction': L('Bandingkan nombor!', 'Compare the numbers!', '比一比数字!'),
    'items': bk,
})

tt = []
for i in range(30):
    e = random.choice(EMOJI_COUNT)
    if i % 3 == 2:
        a = random.randint(2, 6); b = random.randint(1, a - 1); ans = a - b
        prompt = {'text': e * a, 'sub': f'{a} − {b} = ?'}
        say = L(f'{a} tolak {b}', f'{a} take away {b}', f'{a}减{b}')
    else:
        a = random.randint(1, 5); b = random.randint(1, 5); ans = a + b
        prompt = {'text': e * a + ' + ' + e * b, 'sub': f'{a} + {b} = ?'}
        say = L(f'{a} tambah {b}', f'{a} plus {b}', f'{a}加{b}')
    opts = [ans] + random.sample([x for x in range(0, 11) if x != ans and abs(x - ans) <= 3], 2)
    random.shuffle(opts)
    tt.append(pick_item(prompt, [{'text': str(o)} for o in opts], opts.index(ans), say=say, optionSay=[str(o) for o in opts]))
write_pack({
    'id': 'tambah_tolak', 'template': 'pick', 'rounds': 20,
    'title': L('Tambah & Tolak', 'Add & Take Away', '加法和减法'), 'icon': '➕', 'sticker': '🧮',
    'instruction': L('Berapa jawapannya?', "What's the answer?", '答案是多少?'),
    'items': tt,
})

# ---------------------------------------------------------------- English
EN_EVERYDAY = [('eat', '🍽️'), ('drink', '🥤'), ('sleep', '😴'), ('run', '🏃'), ('read', '📖'), ('swim', '🏊'),
               ('sing', '🎤'), ('cook', '🍳'), ('dance', '💃'), ('cry', '😢'), ('laugh', '😂'), ('walk', '🚶'),
               ('write', '✍️'), ('jump', '🦘'), ('play', '🧸'), ('wash', '🧼'), ('door', '🚪'), ('sofa', '🛋️'),
               ('chair', '🪑'), ('bed', '🛏️'), ('bike', '🚲'), ('clock', '⏰'), ('phone', '📱'), ('lamp', '💡'),
               ('spoon', '🥄'), ('fork', '🍴'), ('cup', '☕'), ('shoe', '👟'), ('shirt', '👕'), ('sock', '🧦'),
               ('key', '🔑'), ('pencil', '✏️'), ('comb', '🪮'), ('mirror', '🪞'), ('window', '🪟'), ('broom', '🧹')]
ALPHA = list('ABCDEFGHIJKLMNOPRSTUVWY')
ev = []
for word, emo in EN_EVERYDAY:
    letters = list(word.upper())
    extra = others([c for c in ALPHA if c not in letters], 1 if len(letters) >= 5 else 2, None)
    ev.append({'visual': {'emoji': emo}, 'parts': letters, 'given': [0] if len(letters) >= 6 else [], 'extra': extra, 'say': word})
write_pack({
    'id': 'en_everyday', 'template': 'build_word', 'lang': 'en', 'rounds': 20,
    'title': L('Eja Perkataan Harian', 'Spell Everyday Words', '拼日常单词'), 'icon': '🛋️', 'sticker': '🦜',
    'instruction': L('Dengar, kemudian eja perkataan (English).', 'Listen, then spell the word.', '听一听,拼出英文单词。'),
    'items': ev,
})

EN_WORDS = [('ball', '⚽'), ('car', '🚗'), ('cat', '🐱'), ('apple', '🍎'), ('hat', '🎩'), ('cake', '🎂'),
            ('dog', '🐶'), ('egg', '🥚'), ('fish', '🐟'), ('goat', '🐐'), ('house', '🏠'), ('ice cream', '🍦'),
            ('jam', '🍓'), ('kite', '🪁'), ('lion', '🦁'), ('moon', '🌙'), ('nest', '🪺'), ('orange', '🍊'),
            ('pig', '🐷'), ('queen', '👸'), ('rabbit', '🐰'), ('sun', '☀️'), ('tiger', '🐯'), ('umbrella', '☂️'),
            ('van', '🚐'), ('watch', '⌚'), ('yo-yo', '🪀'), ('zebra', '🦓'), ('bus', '🚌'), ('cup', '🥤'),
            ('bed', '🛏️'), ('fox', '🦊'), ('bee', '🐝'), ('ant', '🐜'), ('lemon', '🍋'), ('table', '🪑'),
            ('candy', '🍬'), ('duck', '🦆'), ('frog', '🐸'), ('book', '📖'), ('cow', '🐄'), ('sock', '🧦')]
EN_WORDS = [w for w in EN_WORDS if w[0] != 'table']
fl = []
for word, emo in EN_WORDS:
    ch = word[0].upper()
    wrong = [w for w in EN_WORDS if w[0][0].upper() != ch]
    random.shuffle(wrong)
    opts = [(word, emo)] + wrong[:2]
    random.shuffle(opts)
    fl.append(pick_item({'text': ch + ch.lower()}, [{'emoji': e} for _, e in opts], [w for w, _ in opts].index(word),
                        say=ch, optionSay=[w for w, _ in opts]))
write_pack({
    'id': 'en_first_letter', 'template': 'pick', 'lang': 'en', 'rounds': 20,
    'title': L('First Letter', 'First Letter', '首字母'), 'icon': '🅲', 'sticker': '🐱',
    'instruction': L('Gambar mana bermula dengan huruf ini (English)?', 'Which picture begins with this letter?', '哪个图片的英文以这个字母开头?'),
    'items': fl,
})

spell = []
for word, emo in EN_WORDS:
    if not word.isalpha() or len(word) > 5:
        continue
    letters = list(word.upper())
    given = [0] if len(letters) >= 5 else []
    spell.append({'visual': {'emoji': emo}, 'parts': letters, 'given': given, 'extra': [], 'say': word})
write_pack({
    'id': 'en_spell', 'template': 'build_word', 'lang': 'en', 'rounds': 20,
    'title': L('Eja Perkataan', 'Spell It', '拼单词'), 'icon': '✏️', 'sticker': '🐯',
    'instruction': L('Susun huruf untuk eja perkataan (English).', 'Put the letters in order to spell the word.', '排好字母拼出英文单词。'),
    'items': spell,
})

cvc = [w for w in EN_WORDS if len(w[0]) <= 4 and w[0].isalpha()]
words = []
for word, emo in cvc:
    opts = [(word, emo)] + others(cvc, 2, (word, emo), key=lambda x: x[0])
    random.shuffle(opts)
    words.append(pick_item({'text': word}, [{'emoji': e} for _, e in opts], [w for w, _ in opts].index(word),
                           say=word, optionSay=[w for w, _ in opts]))
write_pack({
    'id': 'en_words', 'template': 'pick', 'lang': 'en', 'rounds': 20,
    'title': L('Baca & Padan', 'Read & Match', '读一读'), 'icon': '📖', 'sticker': '🐸',
    'instruction': L('Baca perkataan. Tekan gambar yang betul.', 'Read the word. Tap the right picture.', '读单词,点正确的图片。'),
    'items': words,
})

# ---------------------------------------------------------------- Chinese
HANZI = [('人', 'rén', '🧍'), ('口', 'kǒu', '👄'), ('山', 'shān', '⛰️'), ('水', 'shuǐ', '💧'), ('火', 'huǒ', '🔥'),
         ('木', 'mù', '🌳'), ('日', 'rì', '☀️'), ('月', 'yuè', '🌙'), ('手', 'shǒu', '✋'), ('目', 'mù', '👁️'),
         ('鱼', 'yú', '🐟'), ('鸟', 'niǎo', '🐦'), ('马', 'mǎ', '🐎'), ('牛', 'niú', '🐄'), ('羊', 'yáng', '🐑'),
         ('雨', 'yǔ', '🌧️'), ('花', 'huā', '🌸'), ('车', 'chē', '🚗'), ('大', 'dà', '🐘'), ('小', 'xiǎo', '🐭'),
         ('门', 'mén', '🚪'), ('书', 'shū', '📖'), ('猫', 'māo', '🐱'), ('狗', 'gǒu', '🐶')]
hz = []
for h, py, emo in HANZI:
    if h in '大小':
        continue
    opts = [(h, emo)] + [(o[0], o[2]) for o in others(HANZI, 2, (h, py, emo), key=lambda x: x[0]) if o[0] not in '大小'][:2]
    random.shuffle(opts)
    hz.append(pick_item({'text': h, 'sub': py}, [{'emoji': e} for _, e in opts], [x for x, _ in opts].index(h), say=h, optionSay=[x for x, _ in opts]))
write_pack({
    'id': 'zh_hanzi', 'template': 'pick', 'lang': 'zh', 'rounds': 20,
    'title': L('Hanzi Mudah', 'Simple Hanzi', '简单汉字'), 'icon': '🀄', 'sticker': '🐼',
    'instruction': L('Apa maksud huruf Cina ini? Tekan gambarnya.', 'What does this Chinese character mean? Tap the picture.', '这个字是什么意思?点图片。'),
    'items': hz,
})

ZH_NUM = ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十']
zn = []
for i in range(10):
    ns = random.sample(range(1, 11), 4)
    zn.append({'pairs': [[{'text': ZH_NUM[n - 1]}, {'text': str(n)}] for n in ns], 'say': [ZH_NUM[n - 1] for n in ns]})
write_pack({
    'id': 'zh_numbers', 'template': 'match', 'lang': 'zh', 'rounds': 20,
    'title': L('Nombor Cina 一 - 十', 'Chinese Numbers 一 - 十', '数字 一 至 十'), 'icon': '🧧', 'sticker': '🏮',
    'instruction': L('Padankan nombor Cina dengan nombor.', 'Match the Chinese number with the number.', '把汉字数字和数字配对。'),
    'items': zn,
})

ZH_WORDS = [('猫', 'māo', '🐱'), ('狗', 'gǒu', '🐶'), ('苹果', 'píngguǒ', '🍎'), ('香蕉', 'xiāngjiāo', '🍌'),
            ('爸爸', 'bàba', '👨'), ('妈妈', 'māma', '👩'), ('宝宝', 'bǎobao', '👶'), ('熊猫', 'xióngmāo', '🐼'),
            ('汽车', 'qìchē', '🚗'), ('飞机', 'fēijī', '✈️'), ('太阳', 'tàiyáng', '☀️'), ('月亮', 'yuèliang', '🌙'),
            ('西瓜', 'xīguā', '🍉'), ('老虎', 'lǎohǔ', '🐯'), ('鱼', 'yú', '🐟'), ('房子', 'fángzi', '🏠'),
            ('书包', 'shūbāo', '🎒'), ('球', 'qiú', '⚽'), ('牛奶', 'niúnǎi', '🥛'), ('米饭', 'mǐfàn', '🍚')]
zw = []
for w, py, emo in ZH_WORDS:
    opts = [(w, emo)] + [(o[0], o[2]) for o in others(ZH_WORDS, 2, (w, py, emo), key=lambda x: x[0])]
    random.shuffle(opts)
    zw.append(pick_item({'listen': True}, [{'emoji': e} for _, e in opts], [x for x, _ in opts].index(w), say=w,
                        optionSay=[x for x, _ in opts], sayAfter=w))
write_pack({
    'id': 'zh_words', 'template': 'pick', 'lang': 'zh', 'rounds': 20,
    'title': L('Dengar & Pilih', 'Listen & Pick', '听一听'), 'icon': '👂', 'sticker': '🐉',
    'instruction': L('Dengar perkataan Cina. Tekan gambar yang betul.', 'Listen to the Chinese word. Tap the right picture.', '听词语,点正确的图片。'),
    'items': zw,
})

# ---------------------------------------------------------------- Malaysia
STATES = [  # id, BM, EN, ZH
    ('johor', 'Johor', 'Johor', '柔佛'), ('kedah', 'Kedah', 'Kedah', '吉打'), ('kelantan', 'Kelantan', 'Kelantan', '吉兰丹'),
    ('malacca', 'Melaka', 'Malacca', '马六甲'), ('negeri-sembilan', 'Negeri Sembilan', 'Negeri Sembilan', '森美兰'),
    ('pahang', 'Pahang', 'Pahang', '彭亨'), ('penang', 'Pulau Pinang', 'Penang', '槟城'), ('perak', 'Perak', 'Perak', '霹雳'),
    ('perlis', 'Perlis', 'Perlis', '玻璃市'), ('sabah', 'Sabah', 'Sabah', '沙巴'), ('sarawak', 'Sarawak', 'Sarawak', '砂拉越'),
    ('selangor', 'Selangor', 'Selangor', '雪兰莪'), ('terengganu', 'Terengganu', 'Terengganu', '登嘉楼'),
    ('kuala-lumpur', 'Kuala Lumpur', 'Kuala Lumpur', '吉隆坡'), ('labuan', 'Labuan', 'Labuan', '纳闽'),
    ('putrajaya', 'Putrajaya', 'Putrajaya', '布城'),
]
sname = {s[0]: L(s[1], s[2], s[3]) for s in STATES}
flag = lambda sid: {'image': f'flags/my/{sid}.png'}

sf = []
for sid, *_ in STATES:
    opts = [sid] + others([s[0] for s in STATES], 2, sid)
    random.shuffle(opts)
    sf.append(pick_item({'text': sname[sid]}, [flag(o) for o in opts], opts.index(sid), label=sname[sid], say=sname[sid],
                        optionSay=[sname[o] for o in opts]))
write_pack({
    'id': 'my_state_flags', 'template': 'pick', 'rounds': 20,
    'title': L('Bendera Negeri', 'State Flags', '州旗'), 'icon': '🚩', 'sticker': '🎌',
    'instruction': L('Mana bendera {label}?', 'Which is the flag of {label}?', '哪一个是{label}的州旗?'),
    'items': sf,
})

mp = []
for sid, *_ in STATES:
    mp.append({'target': sid, 'label': sname[sid], 'hint': flag(sid), 'say': sname[sid]})
write_pack({
    'id': 'my_map', 'template': 'map', 'rounds': 20,
    'title': L('Peta Malaysia', 'Map of Malaysia', '马来西亚地图'), 'icon': '🗺️', 'sticker': '🚂',
    'instruction': L('Tekan negeri {label} pada peta!', 'Tap {label} on the map!', '在地图上点{label}!'),
    'map': 'maps/malaysia_states.json', 'mapPortrait': 'maps/malaysia_states_portrait.json', 'regions': sname,
    'markers': ['kuala-lumpur', 'putrajaya', 'labuan', 'penang', 'malacca', 'perlis'], 'markerRadius': 13,
    'items': mp,
})

mf = []
ids = [s[0] for s in STATES]
for i in range(8):
    pick4 = random.sample(ids, 4)
    mf.append({'pairs': [[{'text': sname[s]}, flag(s)] for s in pick4], 'say': [sname[s] for s in pick4]})
write_pack({
    'id': 'my_flag_match', 'template': 'match', 'rounds': 20,
    'title': L('Padan Bendera', 'Match the Flags', '州旗配对'), 'icon': '🧷', 'sticker': '🏳️',
    'instruction': L('Padankan nama negeri dengan benderanya.', 'Match each state with its flag.', '把州名和州旗配对。'),
    'items': mf,
})

# ---------------------------------------------------------------- World
COUNTRIES = [
    ('my', 'Malaysia', 'Malaysia', '马来西亚'), ('sg', 'Singapura', 'Singapore', '新加坡'), ('id', 'Indonesia', 'Indonesia', '印度尼西亚'),
    ('th', 'Thailand', 'Thailand', '泰国'), ('bn', 'Brunei', 'Brunei', '文莱'), ('ph', 'Filipina', 'Philippines', '菲律宾'),
    ('vn', 'Vietnam', 'Vietnam', '越南'), ('la', 'Laos', 'Laos', '老挝'), ('kh', 'Kemboja', 'Cambodia', '柬埔寨'),
    ('mm', 'Myanmar', 'Myanmar', '缅甸'), ('cn', 'China', 'China', '中国'), ('jp', 'Jepun', 'Japan', '日本'),
    ('kr', 'Korea Selatan', 'South Korea', '韩国'), ('in', 'India', 'India', '印度'), ('sa', 'Arab Saudi', 'Saudi Arabia', '沙特阿拉伯'),
    ('ae', 'Emiriah Arab Bersatu', 'United Arab Emirates', '阿联酋'), ('tr', 'Turki', 'Turkey', '土耳其'),
    ('gb', 'United Kingdom', 'United Kingdom', '英国'), ('fr', 'Perancis', 'France', '法国'), ('de', 'Jerman', 'Germany', '德国'),
    ('it', 'Itali', 'Italy', '意大利'), ('es', 'Sepanyol', 'Spain', '西班牙'), ('nl', 'Belanda', 'Netherlands', '荷兰'),
    ('us', 'Amerika Syarikat', 'United States', '美国'), ('ca', 'Kanada', 'Canada', '加拿大'), ('br', 'Brazil', 'Brazil', '巴西'),
    ('ar', 'Argentina', 'Argentina', '阿根廷'), ('mx', 'Mexico', 'Mexico', '墨西哥'), ('au', 'Australia', 'Australia', '澳大利亚'),
    ('nz', 'New Zealand', 'New Zealand', '新西兰'), ('eg', 'Mesir', 'Egypt', '埃及'), ('ng', 'Nigeria', 'Nigeria', '尼日利亚'),
    ('ke', 'Kenya', 'Kenya', '肯尼亚'), ('za', 'Afrika Selatan', 'South Africa', '南非'), ('ru', 'Rusia', 'Russia', '俄罗斯'),
]
cname = {c[0]: L(c[1], c[2], c[3]) for c in COUNTRIES}
wf = []
codes = [c[0] for c in COUNTRIES]
for code in codes:
    opts = [code] + others(codes, 2, code)
    random.shuffle(opts)
    wf.append(pick_item({'text': cname[code]}, [{'svg': f'flags/world/{o}.svg'} for o in opts], opts.index(code),
                        label=cname[code], say=cname[code], optionSay=[cname[o] for o in opts], optionAspect=1.2))
write_pack({
    'id': 'world_flags', 'template': 'pick', 'rounds': 20,
    'title': L('Bendera Dunia', 'World Flags', '世界国旗'), 'icon': '🏳️', 'sticker': '✈️',
    'instruction': L('Mana bendera {label}?', 'Which is the flag of {label}?', '哪一个是{label}的国旗?'),
    'items': wf,
})

CONT = [('asia', L('Asia', 'Asia', '亚洲'), '🐼'), ('europe', L('Eropah', 'Europe', '欧洲'), '🏰'),
        ('africa', L('Afrika', 'Africa', '非洲'), '🦒'), ('north-america', L('Amerika Utara', 'North America', '北美洲'), '🦅'),
        ('south-america', L('Amerika Selatan', 'South America', '南美洲'), '🦜'), ('oceania', L('Oceania', 'Oceania', '大洋洲'), '🦘')]
CONT_COLORS = {'asia': '#FFB74D', 'europe': '#9FA8DA', 'africa': '#FFE082', 'north-america': '#A5D6A7',
               'south-america': '#F48FB1', 'oceania': '#80DEEA'}
wm = []
for cid, nm, animal in CONT:
    wm.append({'target': cid, 'label': nm, 'hint': {'emoji': animal}, 'say': nm})
    wm.append({'target': cid, 'label': nm, 'hint': {'emoji': animal}, 'say': nm})
write_pack({
    'id': 'world_map', 'template': 'map', 'rounds': 20,
    'title': L('Peta Dunia', 'World Map', '世界地图'), 'icon': '🌍', 'sticker': '🌏',
    'instruction': L('Tekan benua {label}!', 'Tap {label}!', '点{label}!'),
    'map': 'maps/world_continents.json', 'regions': {c[0]: c[1] for c in CONT}, 'colors': CONT_COLORS,
    'items': wm,
})

# ---------------------------------------------------------------- Mini test
write_pack({
    'id': 'ujian_mini', 'template': 'test',
    'title': L('Ujian Mini', 'Mini Test', '小测验'), 'icon': '📝', 'sticker': '🏅',
    'instruction': L('Jawab 20 soalan!', 'Answer 20 questions!', '回答20道题!'),
    'sources': [{'pack': 'bm_eja', 'n': 4}, {'pack': 'bm_cantum', 'n': 2}, {'pack': 'en_first_letter', 'n': 4},
                {'pack': 'en_everyday', 'n': 2}, {'pack': 'besar_kecil', 'n': 4}, {'pack': 'tambah_tolak', 'n': 2},
                {'pack': 'zh_hanzi', 'n': 2}],
    'items': [],
})
write_pack({
    'id': 'ujian_geografi', 'template': 'test',
    'title': L('Kuiz Pengembara', 'Explorer Quiz', '探险家小测验'), 'icon': '🧭', 'sticker': '🧭',
    'instruction': L('Jawab soalan!', 'Answer the questions!', '回答问题!'),
    'sources': [{'pack': 'my_state_flags', 'n': 6}, {'pack': 'my_map', 'n': 4}, {'pack': 'world_flags', 'n': 6}, {'pack': 'world_map', 'n': 4}],
    'items': [],
})

# ---------------------------------------------------------------- Adventure
adventure = {
    'version': 2,
    'stops': [
        {'id': 'kampung', 'icon': '🏡', 'color': '#4CAF50', 'unlockStars': 0,
         'title': L('Gelang Patah', 'Gelang Patah', '振林山'),
         'story': L('Di Gelang Patah, Nenek perlukan bantuan label barang di kedai runcit. Jom eja perkataan!',
                    "In Gelang Patah, Grandma needs help labelling things in her shop. Let's spell some words!",
                    '在振林山,奶奶的杂货店需要帮忙贴标签。我们来拼单词吧!'),
         'games': ['bm_eja', 'bm_suku_kata', 'bm_cantum', 'bm_huruf_awal', 'warna_bentuk']},
        {'id': 'kota_nombor', 'icon': '🍍', 'color': '#FF9800', 'unlockStars': 3,
         'title': L('Pekan Nanas', 'Pekan Nanas', '北干那那'),
         'story': L('Di Pekan Nanas, pak cik peladang perlukan bantuan kira nanas. Jom kira!',
                    "In Pekan Nanas, the pineapple farmer needs help counting pineapples. Let's count!",
                    '在北干那那,黄梨农夫需要帮忙数黄梨。我们来数一数!'),
         'games': ['kira', 'besar_kecil', 'tambah_tolak']},
        {'id': 'english_island', 'icon': '🎣', 'color': '#03A9F4', 'unlockStars': 6,
         'title': L('Pontian', 'Pontian', '笨珍'),
         'story': L('Di jeti Pontian, Raef jumpa pelancong yang cakap English. Jom belajar English!',
                    "At the Pontian jetty, Raef meets visitors who speak English. Let's learn English!",
                    '在笨珍的码头,Raef遇到说英语的游客。我们来学英语吧!'),
         'games': ['en_everyday', 'en_first_letter', 'en_spell', 'en_words']},
        {'id': 'taman_panda', 'icon': '🏮', 'color': '#E53935', 'unlockStars': 10,
         'title': L('Batu Pahat', 'Batu Pahat', '峇株巴辖'),
         'story': L('Di Batu Pahat, kawan panda di kedai kopi mahu ajar Raef bahasa Cina. Ni hao!',
                    'In Batu Pahat, a panda friend at the coffee shop wants to teach Raef some Chinese. Ni hao!',
                    '在峇株巴辖,咖啡店的熊猫朋友要教Raef说华语。你好!'),
         'games': ['zh_hanzi', 'zh_numbers', 'zh_words']},
        {'id': 'jelajah_malaysia', 'icon': '🌉', 'color': '#3F51B5', 'unlockStars': 14,
         'title': L('Muar', 'Muar', '麻坡'),
         'story': L('Di Bandar Diraja Muar, Raef buka peta Malaysia. Jom kenal semua negeri dan benderanya!',
                    "In the royal town of Muar, Raef opens a map of Malaysia. Let's learn every state and its flag!",
                    '在皇城麻坡,Raef打开马来西亚地图。我们来认识每个州和州旗!'),
         'games': ['my_map', 'my_state_flags', 'my_flag_match']},
        {'id': 'world_tour', 'icon': '🚢', 'color': '#9C27B0', 'unlockStars': 18,
         'title': L('Melaka', 'Melaka', '马六甲'),
         'story': L('Dulu kapal dari seluruh dunia datang ke pelabuhan Melaka. Jom kenal benua dan bendera dunia!',
                    "Long ago, ships from all over the world came to Melaka's port. Let's learn the continents and world flags!",
                    '很久以前,世界各地的船都来到马六甲港口。我们来认识大洲和世界国旗!'),
         'games': ['world_map', 'world_flags', 'ujian_geografi']},
        {'id': 'hari_pertama', 'icon': '🎒', 'color': '#795548', 'unlockStars': 22,
         'title': L('Tahun Pertama Tadika', 'First Year Kindergarten', '幼儿园第一年'),
         'story': L('Hari besar di tadika! Jawab ujian mini dan dapatkan sijil.',
                    'A big day at kindergarten! Do the mini test and earn your certificate.',
                    '幼儿园的大日子!完成小测验,获得证书。'),
         'games': ['ujian_mini']},
    ],
}
with open(os.path.join(ROOT, 'adventure.json'), 'w', encoding='utf-8') as f:
    json.dump(adventure, f, ensure_ascii=False, indent=1)
print('ok', len(os.listdir(PACKS)), 'packs')
