"""Packs modelled on Malaysian 'Ujian Diagnostik Tahun 1' worksheets (added v1.0.5).

Run after tools/gen_content.py:  python3 tools/gen_worksheet.py
Writes: bm_suku_hilang, bm_ayat, en_sentence, en_find_letter, bm_cari_huruf, duit,
        ujian_diagnostik and adds them to adventure.json.
"""
import json, os, random

random.seed(11)
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'content')
PACKS = os.path.join(ROOT, 'packs')


def L(ms, en, zh):
    return {'ms': ms, 'en': en, 'zh': zh}


def load(pid):
    with open(os.path.join(PACKS, pid + '.json'), encoding='utf-8') as f:
        return json.load(f)


def write_pack(p):
    with open(os.path.join(PACKS, p['id'] + '.json'), 'w', encoding='utf-8') as f:
        json.dump(p, f, ensure_ascii=False, indent=1)


# ------------------------------------------------ BM: missing syllable (any position)
# Distractors keep the consonant and change the vowel (ta / to / ti), like the worksheet.
VOWELS = 'aeiou'


def vowel_swaps(syl):
    low = syl.lower()
    idx = next((i for i, ch in enumerate(low) if ch in VOWELS), None)
    if idx is None:
        return []
    out = []
    for v in VOWELS:
        if v == low[idx]:
            continue
        cand = low[:idx] + v + low[idx + 1:]
        out.append(cand)
    return out


words = {}
for it in load('bm_suku_kata')['items']:
    words[it['say'].lower()] = ([p.lower() for p in it['parts']], it['visual'])
for it in load('bm_eja')['items']:
    words[it['say'].lower()] = ([p.lower() for p in it['parts']], it['visual'])

hilang = []
for word, (parts, visual) in sorted(words.items()):
    if len(parts) < 2:
        continue
    for miss in sorted({0, len(parts) - 1}):
        if len(parts) > 2 and miss == len(parts) - 1:
            miss = random.randrange(1, len(parts))
        swaps = [s for s in vowel_swaps(parts[miss]) if s not in parts]
        if len(swaps) < 2:
            continue
        random.shuffle(swaps)
        hilang.append({'visual': visual, 'parts': parts, 'given': [i for i in range(len(parts)) if i != miss],
                       'extra': swaps[:2], 'say': word})
random.shuffle(hilang)
write_pack({
    'id': 'bm_suku_hilang', 'template': 'build_word', 'lang': 'ms', 'rounds': 12,
    'title': L('Suku Kata Hilang', 'Missing Syllable', '缺少的音节'), 'icon': '🔍', 'sticker': '🎩',
    'instruction': L('Suku kata mana yang hilang? Pilih yang betul!', 'Which Malay syllable is missing? Pick it!',
                     '缺了哪个音节?选一选!'),
    'items': hilang,
})

# ------------------------------------------------ Sentences (picture -> right sentence)
EN_SENT = [
    ('🦇', 'This is a bat.', 'This is a cat.', 'This is a hat.'),
    ('🦊', 'A fox runs fast.', 'A fox is sleeping.', 'A dog runs fast.'),
    ('👗', 'It is a beautiful dress.', 'It is a big hat.', 'It is a red shoe.'),
    ('😴', 'The boy is sleeping.', 'The boy is eating.', 'The boy is running.'),
    ('🏊', 'He is swimming.', 'He is reading.', 'He is cooking.'),
    ('🚴', 'She rides a bike.', 'She rides a horse.', 'She reads a book.'),
    ('📖', 'This is a book.', 'This is a bag.', 'This is a ball.'),
    ('🍎', 'The apple is red.', 'The apple is blue.', 'The banana is red.'),
    ('🍌', 'The banana is yellow.', 'The banana is blue.', 'The apple is yellow.'),
    ('🐟', 'The fish can swim.', 'The fish can fly.', 'The bird can swim.'),
    ('🐦', 'The bird can fly.', 'The bird can read.', 'The cow can fly.'),
    ('🌞', 'The sun is hot.', 'The moon is hot.', 'The sun is cold.'),
    ('🌧️', 'It is raining.', 'It is sunny.', 'It is snowing.'),
    ('⚽', 'I kick the ball.', 'I eat the ball.', 'I kick the cup.'),
    ('🐘', 'The elephant is big.', 'The ant is big.', 'The elephant is small.'),
    ('🐜', 'The ant is small.', 'The ant is big.', 'The elephant is small.'),
    ('🎂', 'This is a cake.', 'This is a car.', 'This is a cat.'),
    ('🚌', 'I go by bus.', 'I go by boat.', 'I go by plane.'),
    ('✈️', 'The plane is in the sky.', 'The plane is in the sea.', 'The ship is in the sky.'),
    ('🚢', 'The ship is on the sea.', 'The ship is in the sky.', 'The car is on the sea.'),
    ('🐶', 'This is a dog.', 'This is a duck.', 'This is a doll.'),
    ('🦆', 'This is a duck.', 'This is a dog.', 'This is a drum.'),
    ('🥚', 'This is an egg.', 'This is an apple.', 'This is a cup.'),
    ('🐄', 'The cow says moo.', 'The cat says moo.', 'The cow says quack.'),
    ('🐔', 'The hen lays eggs.', 'The cow lays eggs.', 'The hen reads books.'),
    ('🪥', 'I brush my teeth.', 'I brush my shoes.', 'I eat my teeth.'),
    ('🛁', 'He takes a bath.', 'He takes a bus.', 'He takes a book.'),
    ('🍚', 'I eat rice.', 'I drink rice.', 'I eat books.'),
    ('🥛', 'I drink milk.', 'I eat milk.', 'I drink sand.'),
    ('🎈', 'The balloon is red.', 'The balloon is green.', 'The ball is red.'),
    ('🐸', 'The frog can jump.', 'The frog can fly.', 'The frog can read.'),
    ('🚂', 'This is a train.', 'This is a tree.', 'This is a tray.'),
    ('🔥', 'The fire is hot.', 'The fire is cold.', 'The ice is hot.'),
    ('🍦', 'The ice cream is cold.', 'The ice cream is hot.', 'The fire is cold.'),
]
BM_SENT = [
    ('😴', 'Adik sedang tidur.', 'Adik sedang makan.', 'Adik sedang mandi.'),
    ('🏊', 'Abang sedang berenang.', 'Abang sedang membaca.', 'Abang sedang memasak.'),
    ('🚴', 'Kakak naik basikal.', 'Kakak naik kuda.', 'Kakak naik kapal.'),
    ('📖', 'Ini buku.', 'Ini bola.', 'Ini baju.'),
    ('🍎', 'Epal itu merah.', 'Epal itu biru.', 'Pisang itu merah.'),
    ('🍌', 'Pisang itu kuning.', 'Pisang itu biru.', 'Epal itu kuning.'),
    ('🐟', 'Ikan boleh berenang.', 'Ikan boleh terbang.', 'Burung boleh berenang.'),
    ('🐦', 'Burung boleh terbang.', 'Burung boleh membaca.', 'Lembu boleh terbang.'),
    ('🌞', 'Matahari panas.', 'Bulan panas.', 'Matahari sejuk.'),
    ('🌧️', 'Hari hujan.', 'Hari panas.', 'Hari cerah.'),
    ('⚽', 'Saya tendang bola.', 'Saya makan bola.', 'Saya tendang cawan.'),
    ('🐘', 'Gajah itu besar.', 'Semut itu besar.', 'Gajah itu kecil.'),
    ('🐜', 'Semut itu kecil.', 'Semut itu besar.', 'Gajah itu kecil.'),
    ('🎂', 'Ini kek.', 'Ini kereta.', 'Ini kucing.'),
    ('🚌', 'Saya naik bas.', 'Saya naik bot.', 'Saya naik kapal terbang.'),
    ('✈️', 'Kapal terbang di langit.', 'Kapal terbang di laut.', 'Kapal di langit.'),
    ('🐄', 'Lembu makan rumput.', 'Lembu makan buku.', 'Ikan makan rumput.'),
    ('🐔', 'Ayam bertelur.', 'Lembu bertelur.', 'Ayam membaca.'),
    ('🪥', 'Saya gosok gigi.', 'Saya gosok kasut.', 'Saya makan gigi.'),
    ('🛁', 'Adik mandi.', 'Adik memasak.', 'Adik menulis.'),
    ('🍚', 'Saya makan nasi.', 'Saya minum nasi.', 'Saya makan buku.'),
    ('🥛', 'Saya minum susu.', 'Saya makan susu.', 'Saya minum pasir.'),
    ('🎈', 'Belon itu merah.', 'Belon itu hijau.', 'Bola itu merah.'),
    ('🐸', 'Katak melompat.', 'Katak terbang.', 'Katak membaca.'),
    ('🚂', 'Ini kereta api.', 'Ini pokok.', 'Ini dulang.'),
    ('🐱', 'Ini kucing.', 'Ini kuda.', 'Ini kunci.'),
    ('🔥', 'Api itu panas.', 'Api itu sejuk.', 'Ais itu panas.'),
    ('🍦', 'Ais krim itu sejuk.', 'Ais krim itu panas.', 'Api itu sejuk.'),
    ('🌙', 'Saya nampak bulan.', 'Saya nampak matahari.', 'Saya nampak laut.'),
    ('🚗', 'Ayah memandu kereta.', 'Ayah memandu kapal.', 'Ayah membaca kereta.'),
]


def sentence_items(rows):
    out = []
    for emo, *opts in rows:
        out.append({'prompt': {'emoji': emo}, 'options': [{'text': t} for t in opts], 'answer': 0,
                    'optionSay': list(opts), 'optionAspect': 4.2})
    return out


write_pack({
    'id': 'bm_ayat', 'template': 'pick', 'lang': 'ms', 'rounds': 12,
    'title': L('Baca Ayat', 'Read a Sentence (BM)', '读马来语句子'), 'icon': '📜', 'sticker': '🐸',
    'instruction': L('Lihat gambar. Pilih ayat yang betul!', 'Look at the picture. Pick the right Malay sentence!',
                     '看图,选出正确的句子!'),
    'items': sentence_items(BM_SENT),
})
write_pack({
    'id': 'en_sentence', 'template': 'pick', 'lang': 'en', 'rounds': 12,
    'title': L('Baca Ayat (English)', 'Read the Sentence', '读英语句子'), 'icon': '📝', 'sticker': '🦊',
    'instruction': L('Lihat gambar. Pilih ayat English yang betul!', 'Look at the picture. Pick the right sentence!',
                     '看图,选出正确的英语句子!'),
    'items': sentence_items(EN_SENT),
})

# ------------------------------------------------ Find ALL pictures that begin with a letter
EN_PICS = {
    'b': [('⚽', 'ball'), ('🍌', 'banana'), ('🐻', 'bear'), ('🚌', 'bus'), ('🐦', 'bird'), ('📖', 'book'), ('🎈', 'balloon')],
    'c': [('🐱', 'cat'), ('🚗', 'car'), ('🎂', 'cake'), ('🐄', 'cow'), ('🥤', 'cup'), ('🧀', 'cheese')],
    'd': [('🐶', 'dog'), ('🦆', 'duck'), ('🥁', 'drum'), ('🚪', 'door'), ('🐬', 'dolphin'), ('👗', 'dress')],
    'f': [('🐟', 'fish'), ('🐸', 'frog'), ('🦊', 'fox'), ('🔥', 'fire'), ('🌸', 'flower'), ('🍴', 'fork')],
    'h': [('🎩', 'hat'), ('🏠', 'house'), ('🐴', 'horse'), ('✋', 'hand'), ('❤️', 'heart'), ('🐔', 'hen')],
    'm': [('🐒', 'monkey'), ('🌙', 'moon'), ('🥛', 'milk'), ('🐭', 'mouse'), ('🥭', 'mango'), ('🗺️', 'map')],
    's': [('☀️', 'sun'), ('⭐', 'star'), ('🐍', 'snake'), ('🧦', 'sock'), ('🚢', 'ship'), ('🥄', 'spoon')],
    't': [('🐯', 'tiger'), ('🌳', 'tree'), ('🚂', 'train'), ('🍅', 'tomato'), ('🐢', 'turtle'), ('📺', 'tv')],
    'p': [('🐼', 'panda'), ('🍕', 'pizza'), ('🐷', 'pig'), ('✏️', 'pencil'), ('🍍', 'pineapple'), ('🐧', 'penguin')],
    'r': [('🐰', 'rabbit'), ('🌈', 'rainbow'), ('🚀', 'rocket'), ('🌹', 'rose'), ('🍚', 'rice'), ('💍', 'ring')],
}
BM_PICS = {
    'b': [('⚽', 'bola'), ('📖', 'buku'), ('🌸', 'bunga'), ('🌙', 'bulan'), ('👕', 'baju'), ('🚲', 'basikal'), ('🐦', 'burung')],
    'k': [('🐱', 'kucing'), ('🚗', 'kereta'), ('🐴', 'kuda'), ('🦶', 'kaki'), ('🔑', 'kunci'), ('🎂', 'kek'), ('👟', 'kasut')],
    'p': [('🍌', 'pisang'), ('☂️', 'payung'), ('🚪', 'pintu'), ('🍍', 'nanas'), ('✏️', 'pensel'), ('🌳', 'pokok')],
    'r': [('🦌', 'rusa'), ('🏠', 'rumah'), ('🍞', 'roti'), ('🌿', 'rumput'), ('📻', 'radio')],
    's': [('🥛', 'susu'), ('🥄', 'sudu'), ('🛋️', 'sofa'), ('🧦', 'stoking'), ('🐜', 'semut')],
    'g': [('🐘', 'gajah'), ('🦷', 'gigi'), ('🎸', 'gitar'), ('🥛', 'gelas'), ('🦍', 'gorila')],
    't': [('🧢', 'topi'), ('✋', 'tangan'), ('🥚', 'telur'), ('📺', 'televisyen'), ('🪟', 'tingkap')],
    'i': [('🐟', 'ikan'), ('🦆', 'itik'), ('🍦', 'ais krim'), ('🐛', 'ulat')],
    'l': [('🚚', 'lori'), ('💡', 'lampu'), ('🐝', 'lebah'), ('🍋', 'limau'), ('🌊', 'laut')],
}


def find_items(pics, n_items, upper_first):
    # Check the word really starts with the key (fixes nanas/ais krim/ulat etc.).
    clean = {k: [(e, w) for e, w in v if w[0] == k] for k, v in pics.items()}
    all_pics = [(e, w) for v in clean.values() for e, w in v]
    out = []
    letters = [k for k, v in clean.items() if len(v) >= 3]
    for i in range(n_items):
        k = letters[i % len(letters)]
        good = random.sample(clean[k], random.choice([2, 3]))
        bad_pool = [p for p in all_pics if p[1][0] != k and p[0] not in {g[0] for g in good}]
        bad = []
        for p in random.sample(bad_pool, len(bad_pool)):
            if p[0] not in {b[0] for b in bad}:
                bad.append(p)
            if len(good) + len(bad) == 6:
                break
        opts = good + bad
        cap = (lambda w: w[0].upper() + w[1:]) if upper_first else (lambda w: w)
        out.append({
            'prompt': {'text': k.upper() + k},
            'say': k.upper(),
            'options': [{'emoji': e, 'sub': cap(w)} for e, w in opts],
            'optionSay': [w for _, w in opts],
            'answers': list(range(len(good))),
            'label': k.upper(),
        })
    return out


write_pack({
    'id': 'en_find_letter', 'template': 'pick_many', 'lang': 'en', 'rounds': 12,
    'title': L('Cari Semua (English)', 'Find Them All', '全部找出来'), 'icon': '🔎', 'sticker': '🐱',
    'instruction': L('Tekan SEMUA gambar yang bermula dengan huruf {label}!', 'Tap ALL the pictures that begin with {label}!',
                     '点出所有以{label}开头的图片!'),
    'items': find_items(EN_PICS, 40, False),
})
write_pack({
    'id': 'bm_cari_huruf', 'template': 'pick_many', 'lang': 'ms', 'rounds': 12,
    'title': L('Cari Semua', 'Find Them All (BM)', '全部找出来(马来语)'), 'icon': '🔦', 'sticker': '🐘',
    'instruction': L('Tekan SEMUA gambar yang bermula dengan huruf {label}!',
                     'Tap ALL the pictures whose Malay word begins with {label}!', '点出所有马来语以{label}开头的图片!'),
    'items': find_items(BM_PICS, 40, True),
})

# ------------------------------------------------ Money (Duit)
COINS = {'s10': 10, 's20': 20, 's50': 50}


def sen_text(v):
    return f'RM{v // 100}' if v % 100 == 0 else f'{v} sen'


def sen_say(v):
    return L(f'{v // 100} ringgit' if v % 100 == 0 else f'{v} sen', f'{v // 100} ringgit' if v % 100 == 0 else f'{v} sen',
             f'{v // 100}令吉' if v % 100 == 0 else f'{v}仙')


def near(v, step, lo, hi):
    c = {v + step * d for d in (-3, -2, -1, 1, 2, 3)}
    c = sorted(x for x in c if lo <= x <= hi and x != v)
    return random.sample(c, 2)


def coin_set(total):
    for _ in range(200):
        n = random.randint(2, 5)
        s = [random.choice(list(COINS)) for _ in range(n)]
        if sum(COINS[c] for c in s) == total:
            return sorted(s, key=lambda c: -COINS[c])
    return None


duit = []
ask_sen = L('Berapa jumlah duit ini?', 'How much money is this?', '一共多少钱?')
# A: count coins
for _ in range(14):
    s = None
    while not s:
        total = random.choice([20, 30, 40, 50, 60, 70, 80, 90, 100])
        s = coin_set(total)
    opts = [total] + near(total, 10, 10, 120)
    duit.append({'prompt': {'money': s}, 'instruction': ask_sen,
                 'options': [{'text': sen_text(v)} for v in opts], 'answer': 0,
                 'optionSay': [sen_say(v) for v in opts], 'optionAspect': 2.2})
# B: which set makes the amount (like 50 sen = 10 + 20 + 20)
for target in [30, 40, 50, 50, 60, 70, 80, 100, 100, 90]:
    right = coin_set(target)
    wrong = []
    while len(wrong) < 2:
        w = coin_set(random.choice([t for t in range(20, 130, 10) if t != target]))
        if w and w not in wrong:
            wrong.append(w)
    duit.append({'prompt': {'text': sen_text(target)}, 'say': sen_say(target),
                 'instruction': L('Pilih duit yang sama dengan {label}!', 'Pick the coins that make {label}!',
                                  '选出等于{label}的硬币!'),
                 'label': sen_text(target),
                 'options': [{'money': right}, {'money': wrong[0]}, {'money': wrong[1]}], 'answer': 0,
                 'optionAspect': 1.4})
# C: count notes
for _ in range(10):
    ones = random.randint(1, 4)
    fives = random.choice([0, 1, 1, 2])
    tens = random.choice([0, 0, 1])
    pieces = ['RM10'] * tens + ['RM5'] * fives + ['RM1'] * ones
    total = 10 * tens + 5 * fives + ones
    opts = [total] + near(total, 1, 1, 30)
    duit.append({'prompt': {'money': pieces}, 'instruction': ask_sen,
                 'options': [{'text': f'RM{v}'} for v in opts], 'answer': 0,
                 'optionSay': [L(f'{v} ringgit', f'{v} ringgit', f'{v}令吉') for v in opts], 'optionAspect': 2.2})
# D: spend (cross out) like RM8 - RM5 = RM3
for _ in range(12):
    have = random.randint(4, 10)
    spend = random.randint(1, have - 1)
    left = have - spend
    opts = [left] + near(left, 1, 0, 10)
    duit.append({'prompt': {'money': ['RM1'] * have, 'crossed': spend, 'sub': f'RM{have} − RM{spend} = ?'},
                 'say': L(f'{have} ringgit tolak {spend} ringgit', f'{have} ringgit minus {spend} ringgit',
                          f'{have}令吉减{spend}令吉'),
                 'instruction': L('Raef belanja duit yang dipangkah. Berapa baki?',
                                  'Raef spent the crossed-out notes. How much is left?', 'Raef花掉了打叉的钱。还剩多少?'),
                 'options': [{'text': f'RM{v}'} for v in opts], 'answer': 0,
                 'optionSay': [L(f'{v} ringgit', f'{v} ringgit', f'{v}令吉') for v in opts], 'optionAspect': 2.2})
write_pack({
    'id': 'duit', 'template': 'pick', 'rounds': 12,
    'title': L('Duit', 'Money', '钱币'), 'icon': '💰', 'sticker': '🪙',
    'instruction': ask_sen,
    'items': duit,
})

# ------------------------------------------------ Diagnostic test (worksheet sections)
write_pack({
    'id': 'ujian_diagnostik', 'template': 'test',
    'title': L('Ujian Diagnostik', 'Diagnostic Test', '诊断测验'), 'icon': '📋', 'sticker': '🎓',
    'instruction': L('Bahasa Melayu, English dan Matematik. Jom cuba!', 'Malay, English and Maths. Give it a go!',
                     '马来语、英语和数学。试试看!'),
    'sources': [{'pack': 'bm_suku_hilang', 'n': 2}, {'pack': 'bm_cantum', 'n': 1}, {'pack': 'bm_ayat', 'n': 2},
                {'pack': 'en_sentence', 'n': 2}, {'pack': 'en_find_letter', 'n': 1}, {'pack': 'en_spell', 'n': 1},
                {'pack': 'duit', 'n': 2}, {'pack': 'besar_kecil', 'n': 1}],
    'items': [],
})

# ------------------------------------------------ add to the adventure
ADD = {'kampung': ['bm_suku_hilang', 'bm_ayat', 'bm_cari_huruf'], 'kota_nombor': ['duit'],
       'english_island': ['en_sentence', 'en_find_letter'], 'hari_pertama': ['ujian_diagnostik']}
path = os.path.join(ROOT, 'adventure.json')
with open(path, encoding='utf-8') as f:
    adv = json.load(f)
for s in adv['stops']:
    for g in ADD.get(s['id'], []):
        if g not in s['games']:
            s['games'].append(g)
with open(path, 'w', encoding='utf-8') as f:
    json.dump(adv, f, ensure_ascii=False, indent=1)
print('ok', len(hilang), 'hilang', len(duit), 'duit')
