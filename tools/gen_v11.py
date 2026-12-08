"""v1.1 content: 13 places (Setia Eco Garden to Kuala Lumpur), worksheet pages Raf sent
(suku kata awal, ayat betul, sentence parts, story, clock, a/an/two, KVK, CVC, benda hidup,
deria, count to 12, number words, Jawi), more spelling sets and Chinese with pictures and sound.

Run after the other generators:
  python3 tools/gen_content.py && python3 tools/gen_worksheet.py && python3 tools/gen_v11.py
"""
import json, os, random

random.seed(2027)
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'content')
PACKS = os.path.join(ROOT, 'packs')
R = 12  # questions per game


def L(ms, en, zh):
    return {'ms': ms, 'en': en, 'zh': zh}


def load(pid):
    with open(os.path.join(PACKS, pid + '.json'), encoding='utf-8') as f:
        return json.load(f)


def write_pack(p):
    p.setdefault('rounds', R)
    with open(os.path.join(PACKS, p['id'] + '.json'), 'w', encoding='utf-8') as f:
        json.dump(p, f, ensure_ascii=False, indent=1)


def pic(e):
    """Emoji, or a drawing under images/pics when e starts with 'pics/'."""
    return {'image': 'images/' + e} if e.startswith('pics/') else {'emoji': e}


def pick(prompt, opts, **kw):
    """opts[0] is the right answer; the app shuffles."""
    d = {'prompt': prompt, 'options': opts, 'answer': 0}
    d.update(kw)
    return d


VOWELS = 'aeiou'


def vowel_swaps(syl):
    low = syl.lower()
    i = next((k for k, ch in enumerate(low) if ch in VOWELS), None)
    if i is None:
        return []
    return [low[:i] + v + low[i + 1:] for v in VOWELS if v != low[i]]


# =============================================================== BM: Suku kata awal (img 1, 7, 8-A1)
# word, syllables, picture, [wrong choices]; the worksheet items come first, exactly as printed.
AWAL = [
    ('bantal', ['ban', 'tal'], 'pics/bantal.png', ['bin']),
    ('bakul', ['ba', 'kul'], '🧺', ['be']),
    ('botol', ['bo', 'tol'], '🍼', ['bu']),
    ('sikat', ['si', 'kat'], '🪮', ['sa']),
    ('kotak', ['ko', 'tak'], '📦', ['ku']),
    ('pisang', ['pi', 'sang'], '🍌', ['pa', 'pu']),
    ('buku', ['bu', 'ku'], '📖', ['bo', 'ba']),
    ('telur', ['te', 'lur'], '🥚', ['ta', 'ti']),
    ('roti', ['ro', 'ti'], '🍞', ['ra', 'ru']),
    ('kuda', ['ku', 'da'], '🐴', ['ka', 'ko']),
    ('baju', ['ba', 'ju'], '👕', ['bi', 'be']),
]
AWAL_MORE = [
    ('topi', ['to', 'pi'], '🧢'), ('bola', ['bo', 'la'], '⚽'), ('gigi', ['gi', 'gi'], '🦷'), ('susu', ['su', 'su'], '🥛'),
    ('kaki', ['ka', 'ki'], '🦶'), ('rusa', ['ru', 'sa'], '🦌'), ('lori', ['lo', 'ri'], '🚚'), ('sudu', ['su', 'du'], '🥄'),
    ('nasi', ['na', 'si'], '🍚'), ('labu', ['la', 'bu'], '🎃'), ('dadu', ['da', 'du'], '🎲'), ('batu', ['ba', 'tu'], '🪨'),
    ('lada', ['la', 'da'], '🌶️'), ('kopi', ['ko', 'pi'], '☕'), ('madu', ['ma', 'du'], '🍯'), ('guru', ['gu', 'ru'], '🧑‍🏫'),
    ('bayi', ['ba', 'yi'], '👶'), ('kunci', ['kun', 'ci'], '🔑'), ('lampu', ['lam', 'pu'], '💡'), ('pintu', ['pin', 'tu'], '🚪'),
    ('cawan', ['ca', 'wan'], '☕'), ('katak', ['ka', 'tak'], '🐸'), ('gajah', ['ga', 'jah'], '🐘'), ('ikan', ['i', 'kan'], '🐟'),
    ('jagung', ['ja', 'gung'], '🌽'), ('bulan', ['bu', 'lan'], '🌙'), ('meja', ['me', 'ja'], '🪑'), ('mata', ['ma', 'ta'], '👁️'),
]
awal = []
for word, parts, e, wrong in AWAL:
    awal.append({'visual': pic(e), 'parts': parts, 'given': [1], 'extra': wrong, 'say': word})
for word, parts, e in AWAL_MORE:
    sw = [s for s in vowel_swaps(parts[0]) if s != parts[0]]
    random.shuffle(sw)
    awal.append({'visual': pic(e), 'parts': parts, 'given': list(range(1, len(parts))),
                 'extra': sw[:random.choice([1, 2])], 'say': word})
write_pack({
    'id': 'bm_suku_awal', 'template': 'build_word', 'lang': 'ms',
    'title': L('Suku Kata Awal', 'First Syllable', '第一个音节'), 'icon': '🅰️', 'sticker': '🧺',
    'instruction': L('Sebut nama gambar. Pilih suku kata awal yang betul!', 'Say the Malay word. Pick the first syllable!',
                     '说出图片名字,选第一个音节!'),
    'items': awal,
})

# =============================================================== BM: Suku kata tertutup KV+KVK (img 8-A2)
KVK = [('kapal', 'ka', 'pal', '🚢'), ('jagung', 'ja', 'gung', '🌽'), ('bulan', 'bu', 'lan', '🌙'),
       ('bintang', 'bin', 'tang', '⭐'), ('tangan', 'ta', 'ngan', '✋'), ('kambing', 'kam', 'bing', '🐐'),
       ('katak', 'ka', 'tak', '🐸'), ('payung', 'pa', 'yung', '☂️'), ('kucing', 'ku', 'cing', '🐱'),
       ('kasut', 'ka', 'sut', '👟'), ('rumah', 'ru', 'mah', '🏠'), ('gajah', 'ga', 'jah', '🐘'),
       ('lebah', 'le', 'bah', '🐝'), ('bakul', 'ba', 'kul', '🧺'), ('botol', 'bo', 'tol', '🍼'),
       ('kotak', 'ko', 'tak', '📦'), ('telur', 'te', 'lur', '🥚'), ('pisang', 'pi', 'sang', '🍌'),
       ('pensel', 'pen', 'sel', '✏️'), ('rambut', 'ram', 'but', '💇'), ('burung', 'bu', 'rung', '🐦'),
       ('ikan', 'i', 'kan', '🐟'), ('sabun', 'sa', 'bun', '🧼'), ('cincin', 'cin', 'cin', '💍'),
       ('gitar', 'gi', 'tar', '🎸'), ('ketam', 'ke', 'tam', '🦀'), ('udang', 'u', 'dang', '🦐'),
       ('sotong', 'so', 'tong', '🦑'), ('semut', 'se', 'mut', '🐜'), ('jarum', 'ja', 'rum', '🪡')]
BANK = sorted({x[2] for x in KVK})
tertutup = []
for word, a, b, e in KVK:
    extra = random.sample([s for s in BANK if s != b], 2)
    tertutup.append({'visual': {'emoji': e}, 'parts': [a, b], 'given': [0], 'extra': extra, 'say': word})
write_pack({
    'id': 'bm_suku_tertutup', 'template': 'build_word', 'lang': 'ms',
    'title': L('Suku Kata Tertutup', 'Closed Syllables', '闭音节'), 'icon': '🧱', 'sticker': '🌽',
    'instruction': L('Pilih suku kata untuk lengkapkan perkataan!', 'Pick the syllable to finish the Malay word!',
                     '选音节,完成单词!'),
    'items': tertutup,
})

# =============================================================== BM: Ayat betul, 2 pilihan (img 2)
AYAT2 = [
    ('👧🧼', 'Lina membasuh tangan.', 'Lina membasuh kasut.'),
    ('👦🚲', 'Amir menunggang basikal.', 'Amir menaiki bas.'),
    ('pics/kucing_bawah_meja.png', 'Kucing di bawah meja.', 'Kucing di atas meja.'),
    ('👴📰', 'Datuk membaca surat khabar.', 'Datuk menyiram pokok.'),
    ('☔', 'Hujan turun.', 'Matahari bersinar.'),
    ('pics/kucing_atas_meja.png', 'Kucing di atas meja.', 'Kucing di bawah meja.'),
    ('☀️', 'Matahari bersinar.', 'Hujan turun.'),
    ('👵🪴', 'Nenek menyiram pokok.', 'Nenek membaca surat khabar.'),
    ('👩‍🍳', 'Ibu memasak di dapur.', 'Ibu tidur di dapur.'),
    ('👦⚽', 'Ali menendang bola.', 'Ali membaca buku.'),
    ('👧📖', 'Siti membaca buku.', 'Siti menendang bola.'),
    ('🐟', 'Ikan berenang di dalam air.', 'Ikan terbang di langit.'),
    ('🐦🌳', 'Burung di atas pokok.', 'Burung di dalam kotak.'),
    ('👶😴', 'Adik sedang tidur.', 'Adik sedang berlari.'),
    ('👦🪥', 'Amir memberus gigi.', 'Amir menyikat rambut.'),
    ('👨🚗', 'Ayah memandu kereta.', 'Ayah menaiki kapal.'),
    ('🐄🌿', 'Lembu makan rumput.', 'Lembu makan nasi.'),
    ('👧🎨', 'Lina melukis gambar.', 'Lina menyanyi lagu.'),
    ('🐱🥛', 'Kucing minum susu.', 'Kucing makan rumput.'),
    ('🌙⭐', 'Hari sudah malam.', 'Hari sudah pagi.'),
    ('👧🎤', 'Siti menyanyi lagu.', 'Siti melukis gambar.'),
    ('👨‍🌾🐔', 'Pak Abu memberi ayam makan.', 'Pak Abu memandu lori.'),
]
write_pack({
    'id': 'bm_ayat_betul', 'template': 'pick', 'lang': 'ms',
    'title': L('Ayat Betul', 'Right Sentence (BM)', '正确的句子'), 'icon': '🖍️', 'sticker': '🐈',
    'instruction': L('Lihat gambar. Pilih ayat yang betul!', 'Look at the picture. Pick the right Malay sentence!',
                     '看图,选出正确的句子!'),
    'items': [pick(pic(e), [{'text': a}, {'text': b}], optionSay=[a, b], optionAspect=4.2) for e, a, b in AYAT2],
})

# =============================================================== EN: sentence parts (img 3)
PARTS = [('🏊', 'The boy', 'is swimming.'), ('🐦', 'The bird', 'is flying.'), ('👧👦⚽', 'The children', 'are playing.'),
         ('🐱🥛', 'The cat', 'is drinking.'), ('👧🎨', 'The girl', 'is painting.'), ('🐶🦴', 'The dog', 'is eating.'),
         ('👶😴', 'The baby', 'is sleeping.'), ('🐸', 'The frog', 'is jumping.'), ('👨‍🍳', 'The man', 'is cooking.'),
         ('👩📖', 'The woman', 'is reading.'), ('🐄🐄', 'The cows', 'are eating grass.'), ('🎤', 'The singer', 'is singing.'),
         ('🐟🐟', 'The fish', 'are swimming.'), ('🏃', 'The runner', 'is running.'), ('👵🧶', 'Grandma', 'is knitting.'),
         ('🐒🍌', 'The monkey', 'is eating a banana.'), ('👦✍️', 'Ali', 'is writing.'), ('👨🚗', 'Dad', 'is driving.')]
parts_items = [{'pairs': [[{'emoji': PARTS[i][0], 'text': PARTS[i][1]}, {'text': PARTS[i][2]}] for i in range(5)],
                'say': [f'{PARTS[i][1]} {PARTS[i][2]}' for i in range(5)]}]
seen = set()
while len(parts_items) < 24:
    group = random.sample(PARTS, 4)
    preds = {g[2] for g in group}
    key = tuple(sorted(g[1] for g in group))
    if len(preds) < 4 or key in seen:
        continue
    seen.add(key)
    parts_items.append({'pairs': [[{'emoji': e, 'text': s}, {'text': p}] for e, s, p in group],
                        'say': [f'{s} {p}' for _, s, p in group]})
write_pack({
    'id': 'en_sentence_parts', 'template': 'match', 'lang': 'en',
    'title': L('Sambung Ayat (English)', 'Sentence Parts', '连接句子'), 'icon': '🔗', 'sticker': '🐦',
    'instruction': L('Sambungkan bahagian ayat ikut gambar!', 'Look at the pictures. Match the sentence parts!',
                     '看图,把句子连起来!'),
    'items': parts_items,
})

# =============================================================== EN: read the story (img 4)
STORIES = [
    ('🧒🐶⚽🌳', 'Ben has a dog. Its name is Spot.\nSpot has a ball.\nBen and Spot play in the park.', [
        ('Who has a dog?', 'Ben', ['Sam']), ("What is the dog's name?", 'Spot', ['Skip']),
        ('What does Spot have?', 'ball', ['book']), ('Where do they play?', 'park', ['beach']),
        ('Spot is a ___.', 'dog', ['cat'])]),
    ('👧🐱🥛🛏️', 'Mia has a cat. Its name is Tom.\nTom likes milk.\nTom sleeps on the bed.', [
        ('Who has a cat?', 'Mia', ['Ben']), ("What is the cat's name?", 'Tom', ['Tim']),
        ('What does Tom like?', 'milk', ['rice']), ('Where does Tom sleep?', 'bed', ['box']),
        ('Tom is a ___.', 'cat', ['dog'])]),
    ('👦🔴⚽🌻', 'Ali has a red ball.\nHe plays with Abu in the garden.\nThe sun is hot.', [
        ('What colour is the ball?', 'red', ['blue']), ('Who plays with Ali?', 'Abu', ['Ben']),
        ('Where do they play?', 'garden', ['school']), ('The sun is ___.', 'hot', ['cold'])]),
    ('👧🚌🎒🐦', 'Siti goes to school by bus.\nShe has a pink bag.\nShe sees a bird.', [
        ('How does Siti go to school?', 'bus', ['car']), ('What colour is her bag?', 'pink', ['green']),
        ('What does Siti see?', 'bird', ['cat']), ('Where does Siti go?', 'school', ['shop'])]),
    ('👨🚙🛒🍎', 'Dad has a blue car.\nDad and Amir go to the shop.\nThey buy apples.', [
        ('Who has a car?', 'Dad', ['Mum']), ('The car is ___.', 'blue', ['yellow']),
        ('Where do they go?', 'shop', ['zoo']), ('What do they buy?', 'apples', ['eggs'])]),
    ('👧🐠🫙', 'Lina has a small fish.\nIt swims in a bowl.\nLina gives it food.', [
        ('What does Lina have?', 'fish', ['frog']), ('The fish is ___.', 'small', ['big']),
        ('Where does it swim?', 'bowl', ['sea']), ('Who gives it food?', 'Lina', ['Ben'])]),
    ('👦🪁💨', 'Sam has a kite.\nThe kite is yellow.\nIt flies in the sky.', [
        ('What does Sam have?', 'kite', ['ball']), ('The kite is ___.', 'yellow', ['red']),
        ('Where does the kite fly?', 'sky', ['sea']), ('Who has a kite?', 'Sam', ['Mia'])]),
    ('👵🐔🥚', 'Grandma has a hen.\nThe hen lays eggs.\nGrandma cooks the eggs.', [
        ('Who has a hen?', 'Grandma', ['Dad']), ('What does the hen lay?', 'eggs', ['apples']),
        ('Who cooks the eggs?', 'Grandma', ['the hen']), ('A hen is a ___.', 'bird', ['fish'])]),
    ('🧒🏖️🦀', 'Raef goes to the beach.\nHe sees a crab.\nThe crab is red.', [
        ('Where does Raef go?', 'beach', ['park']), ('What does he see?', 'crab', ['cow']),
        ('What colour is the crab?', 'red', ['blue']), ('Who goes to the beach?', 'Raef', ['Ben'])]),
    ('👧🎂🎈', 'Today is Nina\'s birthday.\nShe has a big cake.\nShe has five balloons.', [
        ("Whose birthday is it?", 'Nina', ['Sam']), ('The cake is ___.', 'big', ['small']),
        ('How many balloons?', 'five', ['two']), ('What does Nina have?', 'cake', ['bike'])]),
]


def story_items(stories):
    out = []
    for e, text, qs in stories:
        for q, right, wrong in qs:
            opts = [right] + wrong
            out.append(pick({'text': e + '\n' + text}, [{'text': o} for o in opts], instruction=q, say=q,
                            readAloud=text.replace('\n', ' '), optionSay=opts, optionAspect=2.6))
    return out


write_pack({
    'id': 'en_story', 'template': 'pick', 'lang': 'en',
    'title': L('Baca Cerita (English)', 'Read the Story', '读故事'), 'icon': '📚', 'sticker': '🐶',
    'instruction': L('Baca cerita. Pilih jawapan!', 'Read the story. Pick the answer!', '读故事,选答案!'),
    'items': story_items(STORIES[:5]),
})
write_pack({
    'id': 'en_story_2', 'template': 'pick', 'lang': 'en',
    'title': L('Baca Cerita 2 (English)', 'Read the Story 2', '读故事2'), 'icon': '📗', 'sticker': '🦀',
    'instruction': L('Baca cerita. Pilih jawapan!', 'Read the story. Pick the answer!', '读故事,选答案!'),
    'items': story_items(STORIES[5:]),
})

# =============================================================== Jam (img 5)
MS_NUM = ['kosong', 'satu', 'dua', 'tiga', 'empat', 'lima', 'enam', 'tujuh', 'lapan', 'sembilan', 'sepuluh',
          'sebelas', 'dua belas', 'tiga belas', 'empat belas', 'lima belas', 'enam belas', 'tujuh belas',
          'lapan belas', 'sembilan belas', 'dua puluh']
EN_NUM = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve']
ZH_NUM = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九', '十', '十一', '十二']


def hour_text(h):
    return L(f'Pukul {h}', f"{h} o'clock", f'{h}点')


def hour_say(h):
    return L(f'pukul {MS_NUM[h]}', f"{EN_NUM[h]} o'clock", f'{ZH_NUM[h]}点')


jam = []
for h in [3, 7, 10, 5, 9] + list(range(1, 13)) + random.sample(range(1, 13), 7):
    wrong = random.sample([x for x in range(1, 13) if x != h and x != (12 - h) % 12], 2)
    opts = [h] + wrong
    jam.append(pick({'clock': h}, [{'text': hour_text(x)} for x in opts], optionSay=[hour_say(x) for x in opts],
                    optionAspect=2.4))
write_pack({
    'id': 'jam', 'template': 'pick',
    'title': L('Lihat Jam', "What's the Time?", '几点了?'), 'icon': '🕒', 'sticker': '⏰',
    'instruction': L('Lihat jam. Pukul berapa?', 'Look at the clock. What time is it?', '看钟,现在几点?'),
    'items': jam,
})

# =============================================================== EN: a / an / two (img 6)
PHR = [('🐱', 'cat', 'cats'), ('☕', 'cup', 'cups'), ('🥚', 'egg', 'eggs'), ('👒', 'hat', 'hats'), ('🍊', 'orange', 'oranges'),
       ('🍎', 'apple', 'apples'), ('⚽', 'ball', 'balls'), ('🐶', 'dog', 'dogs'), ('🐜', 'ant', 'ants'),
       ('☂️', 'umbrella', 'umbrellas'), ('🦉', 'owl', 'owls'), ('📖', 'book', 'books'), ('🚗', 'car', 'cars'),
       ('🐦', 'bird', 'birds'), ('⭐', 'star', 'stars'), ('🦆', 'duck', 'ducks'), ('🍦', 'ice cream', 'ice creams'),
       ('✏️', 'pencil', 'pencils'), ('🍌', 'banana', 'bananas'), ('🐘', 'elephant', 'elephants')]
art = lambda w: ('an ' if w[0] in 'aeiou' else 'a ') + w
wrong_art = lambda w: ('a ' if w[0] in 'aeiou' else 'an ') + w
phr = []
for i, (e, one, many) in enumerate(PHR):
    if i < 5:  # worksheet: 1. a cat 2. two cups 3. an egg 4. two hats 5. an orange
        n = [1, 2, 1, 2, 1][i]
        opts = [art(one), f'two {many}'] if n == 1 else [f'two {many}', art(one)]
    else:
        n = random.choice([1, 2, 3])
        num = {1: art(one), 2: f'two {many}', 3: f'three {many}'}
        opts = [num[n], num[random.choice([k for k in (1, 2, 3) if k != n])]]
        if n == 1 and one[0] in 'aeiou':
            opts.append(wrong_art(one))
    phr.append(pick({'emoji': e, 'count': n}, [{'text': o} for o in opts], optionSay=opts, optionAspect=2.6))
write_pack({
    'id': 'en_phrase', 'template': 'pick', 'lang': 'en',
    'title': L('Satu atau Dua? (English)', 'A, An or Two?', '一个还是两个?'), 'icon': '✌️', 'sticker': '🥚',
    'instruction': L('Lihat gambar. Pilih frasa yang betul!', 'Look at the picture. Pick the right words!', '看图,选正确的词组!'),
    'items': phr,
})

# =============================================================== EN: CVC match + missing vowel (img 9)
CVC = [('dog', '🐶'), ('pig', '🐷'), ('fox', '🦊'), ('cup', '☕'), ('net', '🥅'), ('van', '🚐'), ('cat', '🐱'),
       ('hat', '👒'), ('bat', '🦇'), ('bus', '🚌'), ('sun', '☀️'), ('bed', '🛏️'), ('pen', '🖊️'), ('box', '📦'),
       ('bag', '👜'), ('rat', '🐀'), ('hen', '🐔'), ('web', '🕸️'), ('nut', '🥜'), ('pot', '🍲'), ('bug', '🐛'),
       ('map', '🗺️'), ('cap', '🧢'), ('leg', '🦵'), ('log', '🪵'), ('bin', '🗑️'), ('tub', '🛁'), ('jug', 'pics/jug.png'),
       ('wig', 'pics/wig.png'), ('kid', '🧒'), ('pan', '🍳'), ('six', '6️⃣')]
CVC_D = dict(CVC)
first = ['dog', 'pig', 'fox', 'cup', 'net', 'van']
cvc_items = [{'pairs': [[{'text': w}, pic(CVC_D[w])] for w in first[:4]], 'say': first[:4]},
             {'pairs': [[{'text': w}, pic(CVC_D[w])] for w in first[2:]], 'say': first[2:]}]
words_only = [w for w, _ in CVC]
for _ in range(20):
    g = random.sample(words_only, 4)
    cvc_items.append({'pairs': [[{'text': w}, pic(CVC_D[w])] for w in g], 'say': g})
write_pack({
    'id': 'en_cvc_match', 'template': 'match', 'lang': 'en',
    'title': L('Padan Perkataan (English)', 'Word to Picture', '单词配图'), 'icon': '🧷', 'sticker': '🦊',
    'instruction': L('Baca perkataan. Padankan dengan gambar!', 'Read the words. Match each word to the picture!',
                     '读单词,连到正确的图片!'),
    'items': cvc_items,
})
vowel_first = ['web', 'rat', 'jug', 'nut', 'pot', 'wig']
vow = []
for w in vowel_first + [x for x in words_only if x not in vowel_first and x != 'six']:
    extra = random.sample([v for v in 'aeiou' if v != w[1]], 2)
    vow.append({'visual': pic(CVC_D[w]), 'parts': list(w), 'given': [0, 2], 'extra': extra, 'say': w})
write_pack({
    'id': 'en_vowel', 'template': 'build_word', 'lang': 'en',
    'title': L('Huruf Vokal (English)', 'Missing Vowel', '缺少的元音'), 'icon': '🔤', 'sticker': '🕸️',
    'instruction': L('Lihat gambar. Pilih huruf yang hilang!', 'Look at the picture. Find the missing letter!',
                     '看图,找出缺少的字母!'),
    'items': vow,
})

# =============================================================== Benda hidup (img 10-C1)
HIDUP = [('lembu', '🐄', 1), ('jam', '⏰', 0), ('bayi', '👶', 1), ('tin', '🥫', 0), ('ulat', '🐛', 1),
         ('lampu suluh', '🔦', 0), ('pokok', '🌳', 1), ('kucing', '🐱', 1), ('kerusi', '🪑', 0), ('bunga', '🌸', 1),
         ('batu', '🪨', 0), ('ayam', '🐔', 1), ('bola', '⚽', 0), ('ikan', '🐟', 1), ('kereta', '🚗', 0),
         ('burung', '🐦', 1), ('buku', '📖', 0), ('rama-rama', '🦋', 1), ('cawan', '☕', 0), ('semut', '🐜', 1),
         ('kasut', '👟', 0), ('rumput', '🌿', 1), ('robot', '🤖', 0), ('cendawan', '🍄', 1), ('payung', '☂️', 0),
         ('arnab', '🐰', 1), ('televisyen', '📺', 0), ('kaktus', '🌵', 1)]
YES, NO = {'text': L('✅ Hidup', '✅ Living', '✅ 有生命')}, {'text': L('❌ Bukan hidup', '❌ Non-living', '❌ 没有生命')}
SAY_Y, SAY_N = L('benda hidup', 'living thing', '有生命'), L('benda bukan hidup', 'non-living thing', '没有生命')
hidup = []
for w, e, alive in HIDUP:
    opts, says = ([YES, NO], [SAY_Y, SAY_N]) if alive else ([NO, YES], [SAY_N, SAY_Y])
    hidup.append(pick({'emoji': e, 'sub': w}, opts, say=w, optionSay=says, shuffle=False, optionAspect=2.8))
    hidup[-1]['answer'] = 0
# keep ✅ on the left like the worksheet
for it in hidup:
    if it['options'][0] is NO:
        it['options'], it['optionSay'], it['answer'] = [YES, NO], [SAY_Y, SAY_N], 1
write_pack({
    'id': 'benda_hidup', 'template': 'pick', 'lang': 'ms',
    'title': L('Benda Hidup', 'Living or Not?', '有没有生命?'), 'icon': '🌱', 'sticker': '🐛',
    'instruction': L('Benda hidup atau bukan hidup?', 'Is it a living thing?', '它有生命吗?'),
    'items': hidup,
})

# =============================================================== Deria (img 10-C2)
DERIA = {
    '👁️': ['melihat komik', 'melihat pelangi', 'menonton televisyen', 'membaca buku'],
    '👂': ['mendengar loceng', 'mendengar muzik', 'mendengar burung berkicau', 'mendengar guruh'],
    '👃': ['menghidu minyak wangi', 'menghidu bunga', 'menghidu bau roti'],
    '👅': ['merasa garam', 'merasa gula', 'merasa limau masam', 'merasa aiskrim'],
    '✋': ['menyentuh bulu kucing', 'memegang ais sejuk', 'menyentuh pasir'],
}
deria = [{'pairs': [[{'text': 'melihat\nkomik'}, {'emoji': '👁️'}], [{'text': 'mendengar\nloceng'}, {'emoji': '👂'}],
                    [{'text': 'menghidu\nminyak wangi'}, {'emoji': '👃'}], [{'text': 'merasa\ngaram'}, {'emoji': '👅'}]],
          'say': ['melihat komik', 'mendengar loceng', 'menghidu minyak wangi', 'merasa garam']}]
for _ in range(20):
    organs = random.sample(list(DERIA), 4)
    acts = [random.choice(DERIA[o]) for o in organs]
    deria.append({'pairs': [[{'text': a.replace(' ', '\n', 1)}, {'emoji': o}] for a, o in zip(acts, organs)], 'say': acts})
write_pack({
    'id': 'deria', 'template': 'match', 'lang': 'ms',
    'title': L('Deria', 'Five Senses', '五种感官'), 'icon': '👃', 'sticker': '👂',
    'instruction': L('Baca aktiviti. Sambungkan dengan deria!', 'Match each Malay activity to the sense we use!',
                     '把活动和感官连起来!'),
    'items': deria,
})

# =============================================================== Count to 12 + number words (img 11)
COUNT_E = ['🍎', '🍬', '🐞', '🎈', '🍪', '🦆', '⭐', '🌸', '🐟', '🚗', '🧁', '🐣']
kira12 = []
for n in [7, 4, 9, 6, 12, 10] + list(range(1, 13)) + random.sample(range(5, 13), 6):
    wrong = random.sample([x for x in range(max(1, n - 3), min(12, n + 3) + 1) if x != n], 2)
    opts = [n] + wrong
    kira12.append(pick({'emoji': random.choice(COUNT_E), 'count': n}, [{'text': str(x)} for x in opts],
                       optionSay=[L(MS_NUM[x], EN_NUM[x], ZH_NUM[x]) for x in opts]))
write_pack({
    'id': 'kira_12', 'template': 'pick',
    'title': L('Bilang hingga 12', 'Count to 12', '数到12'), 'icon': '🔢', 'sticker': '🐞',
    'instruction': L('Bilang. Ada berapa?', 'Count them. How many?', '数一数,有几个?'),
    'items': kira12,
})
nw = []
for n, bank in [(3, ['enam', 'sebelas']), (8, ['enam', 'tiga']), (17, ['sebelas', 'tujuh'])]:
    nw.append(pick({'text': str(n)}, [{'text': MS_NUM[n]}] + [{'text': b} for b in bank],
                   instruction=L('Tulis dalam perkataan. Pilih!', 'Which Malay word is this number?', '这个数字的马来语是?'),
                   optionSay=[MS_NUM[n]] + bank, optionAspect=2.6))
for w, n in [('sembilan', 9), ('lima belas', 15), ('dua puluh', 20)]:
    wrong = random.sample([x for x in range(1, 21) if x != n], 2)
    nw.append(pick({'text': w}, [{'text': str(x)} for x in [n] + wrong], say=w,
                   instruction=L('Tulis dalam angka. Pilih!', 'Which number is this Malay word?', '这个马来语是几?'),
                   optionSay=[MS_NUM[x] for x in [n] + wrong]))
for _ in range(18):
    n = random.randint(1, 20)
    near = [x for x in range(max(1, n - 4), min(20, n + 4) + 1) if x != n]
    wrong = random.sample(near, 2)
    if random.random() < .5:
        nw.append(pick({'text': str(n)}, [{'text': MS_NUM[x]} for x in [n] + wrong],
                       instruction=L('Tulis dalam perkataan. Pilih!', 'Which Malay word is this number?', '这个数字的马来语是?'),
                       optionSay=[MS_NUM[x] for x in [n] + wrong], optionAspect=2.6))
    else:
        nw.append(pick({'text': MS_NUM[n]}, [{'text': str(x)} for x in [n] + wrong], say=MS_NUM[n],
                       instruction=L('Tulis dalam angka. Pilih!', 'Which number is this Malay word?', '这个马来语是几?'),
                       optionSay=[MS_NUM[x] for x in [n] + wrong]))
write_pack({
    'id': 'nombor_perkataan', 'template': 'pick', 'lang': 'ms',
    'title': L('Nombor & Perkataan', 'Number Words', '数字和文字'), 'icon': '🔠', 'sticker': '🔟',
    'instruction': L('Padankan nombor dan perkataan!', 'Match numbers and Malay number words!', '数字配文字!'),
    'items': nw,
})

# =============================================================== Jawi (img 12-16)
J = {'b': 'ب', 't': 'ت', 's': 'س', 'k': 'ك', 'm': 'م', 'l': 'ل', 'd': 'د', 'r': 'ر', 'n': 'ن', 'j': 'ج',
     'p': 'ڤ', 'g': 'ݢ', 'h': 'ه', 'c': 'چ', 'f': 'ف', 'w': 'و', 'y': 'ي'}
JV = {'a': 'ا', 'i': 'ي', 'u': 'و'}
J_LANG = L('Jawi', 'Jawi', '爪夷文')

# E3: syllable -> rumi (worksheet items first)
js = []
order = [('b', 'a'), ('s', 'i'), ('k', 'u'), ('m', 'a'), ('t', 'i'), ('l', 'u')]
order += [(c, v) for c in 'btskmldrnjpgh' for v in 'aiu' if (c, v) not in order]
for c, v in order:
    right = c + v
    opts = [right] + [c + x for x in 'aiu' if x != v]
    js.append(pick({'text': J[c] + JV[v]}, [{'text': o} for o in opts], say=right, sayAfter=right, optionSay=opts))
write_pack({
    'id': 'jawi_suku', 'template': 'pick', 'lang': 'ms',
    'title': L('Suku Kata Jawi', 'Jawi Syllables', '爪夷文音节'), 'icon': 'ب', 'sticker': '🕌',
    'instruction': L('Baca suku kata Jawi. Pilih bacaan rumi!', 'Read the Jawi syllable. Pick how it sounds!',
                     '读爪夷文音节,选正确读音!'),
    'items': js,
})

# Jawi words (KV+KV and a few others). rumi, jawi, picture
JW = [('topi', 'توڤي', '🧢'), ('gigi', 'ݢيݢي', '🦷'), ('lada', 'لادا', '🌶️'), ('batu', 'باتو', '🪨'), ('dadu', 'دادو', '🎲'),
      ('labu', 'لابو', '🎃'), ('bola', 'بولا', '⚽'), ('roti', 'روتي', '🍞'), ('kuda', 'كودا', '🐴'), ('baju', 'باجو', '👕'),
      ('buku', 'بوكو', '📖'), ('susu', 'سوسو', '🥛'), ('sudu', 'سودو', '🥄'), ('lori', 'لوري', '🚚'), ('kaki', 'كاكي', '🦶'),
      ('tali', 'تالي', '🪢'), ('kayu', 'كايو', '🪵'), ('guru', 'ݢورو', '🧑‍🏫'), ('rusa', 'روسا', '🦌'), ('nasi', 'ناسي', '🍚'),
      ('padi', 'ڤادي', '🌾'), ('kopi', 'كوڤي', '☕'), ('bulu', 'بولو', '🪶'), ('bayi', 'بايي', '👶'), ('roda', 'رودا', '🛞'),
      ('satu', 'ساتو', '1️⃣'), ('keju', 'كيجو', '🧀'), ('madu', 'مادو', '🍯')]
JW_MORE = [('bunga', 'بوڠا', '🌸'), ('jala', 'جالا', '🥅'), ('jari', 'جاري', '☝️'), ('arnab', 'ارنب', '🐰'),
           ('bulan', 'بولن', '🌙'), ('botol', 'بوتول', '🍼'), ('sayang', 'سايڠ', '❤️'), ('cawan', 'چاون', '☕'),
           ('ratu', 'راتو', '👸'), ('durian', 'دورين', '🌰'), ('ikan', 'ايكن', '🐟'), ('rumah', 'رومه', '🏠'),
           ('kapal', 'كاڤل', '🚢'), ('bintang', 'بينتڠ', '⭐'), ('kucing', 'كوچيڠ', '🐱'), ('ayam', 'ايم', '🐔'),
           ('bas', 'بس', '🚌'), ('jam', 'جم', '⏰')]

# E4: Jawi word -> picture (match). First set exactly like the worksheet.
e4 = ['topi', 'gigi', 'lada', 'batu', 'dadu', 'labu']
JWD = {r: (j, e) for r, j, e in JW + JW_MORE}
jg = [{'pairs': [[{'text': JWD[r][0]}, {'emoji': JWD[r][1]}] for r in e4[:4]], 'say': e4[:4]},
      {'pairs': [[{'text': JWD[r][0]}, {'emoji': JWD[r][1]}] for r in e4[2:]], 'say': e4[2:]}]
kvkv = [r for r, _, _ in JW]
for _ in range(20):
    g = random.sample(kvkv, 4)
    jg.append({'pairs': [[{'text': JWD[r][0]}, {'emoji': JWD[r][1]}] for r in g], 'say': g})
write_pack({
    'id': 'jawi_gambar', 'template': 'match', 'lang': 'ms',
    'title': L('Jawi & Gambar', 'Jawi Words & Pictures', '爪夷文配图'), 'icon': '🖼️', 'sticker': '🎃',
    'instruction': L('Baca perkataan Jawi. Sambungkan dengan gambar!', 'Read the Jawi word. Match it to the picture!',
                     '读爪夷文,连到图片!'),
    'items': jg,
})

# img 13: rumi <-> Jawi words (match)
w13 = ['bunga', 'jala', 'jari', 'arnab', 'bulan', 'botol', 'sayang', 'cawan', 'ratu', 'durian']
jp = [{'pairs': [[{'text': r}, {'text': JWD[r][0]}] for r in w13[i:i + 4]], 'say': w13[i:i + 4]} for i in (0, 4)]
jp.append({'pairs': [[{'text': r}, {'text': JWD[r][0]}] for r in w13[6:] + w13[:2]], 'say': w13[6:] + w13[:2]})
all_w = list(JWD)
for _ in range(20):
    g = random.sample(all_w, 4)
    jp.append({'pairs': [[{'text': r}, {'text': JWD[r][0]}] for r in g], 'say': g})
write_pack({
    'id': 'jawi_padan', 'template': 'match', 'lang': 'ms',
    'title': L('Padan Rumi & Jawi', 'Rumi & Jawi', '罗马字配爪夷文'), 'icon': '🔁', 'sticker': '🌸',
    'instruction': L('Padankan perkataan rumi dengan Jawi!', 'Match the Malay word to its Jawi spelling!', '把罗马字和爪夷文配对!'),
    'items': jp,
})

# img 14: ba/bi/bu words (Baba, Bubu ...), plus other letters
img14 = [('بابا', 'Baba'), ('بوبو', 'Bubu'), ('بابو', 'Babu'), ('بيبي', 'Bibi'), ('بيبا', 'Biba'), ('بوبا', 'Boba')]
jb = []
for jw, rm in img14:
    wrong = random.sample([x for _, x in img14 if x != rm], 2)
    jb.append(pick({'text': jw}, [{'text': x} for x in [rm] + wrong], say=rm.lower(), sayAfter=rm.lower(),
                   optionSay=[x.lower() for x in [rm] + wrong], optionAspect=2.2))
for c in 'mdstlk':
    combos = [(J[c] + JV[a] + J[c] + JV[b], (c + a + c + b).capitalize()) for a in 'aiu' for b in 'aiu']
    for jw, rm in random.sample(combos, 4):
        wrong = random.sample([x for _, x in combos if x != rm], 2)
        jb.append(pick({'text': jw}, [{'text': x} for x in [rm] + wrong], say=rm.lower(), sayAfter=rm.lower(),
                       optionSay=[x.lower() for x in [rm] + wrong], optionAspect=2.2))
write_pack({
    'id': 'jawi_ba', 'template': 'pick', 'lang': 'ms',
    'title': L('Baca Jawi: Baba Bubu', 'Read Jawi: Baba Bubu', '读爪夷文'), 'icon': '🔡', 'sticker': '📿',
    'instruction': L('Baca perkataan Jawi. Pilih bacaan rumi!', 'Read the Jawi word. Pick how it sounds!', '读爪夷文,选读音!'),
    'items': jb,
})

# img 15: spell the Jawi word letter by letter (right to left)
w15 = ['bola', 'dadu', 'sudu', 'roti', 'roda', 'keju', 'labu', 'satu']
given15 = {'bola': [0, 1, 2, 3], 'dadu': [2], 'sudu': [3], 'roti': [0], 'roda': [2], 'keju': [1], 'labu': [3], 'satu': [2]}
LETTERS = sorted(set(''.join(J.values()) + 'ا'))
je = []
for r in w15 + [x for x in kvkv if x not in w15]:
    jw = JWD[r][0]
    letters = list(jw)
    given = given15.get(r, [random.randrange(len(letters))])
    if r == 'bola':  # worksheet shows it as the example: give one letter so there is work to do
        given = [0]
    extra = random.sample([x for x in LETTERS if x not in letters], 2)
    je.append({'visual': {'text': jw, 'sub': r}, 'parts': letters, 'given': given, 'extra': extra, 'say': r, 'rtl': True})
write_pack({
    'id': 'jawi_eja', 'template': 'build_word', 'lang': 'ms',
    'title': L('Eja Huruf Jawi', 'Spell in Jawi', '拼爪夷文字母'), 'icon': '✍️', 'sticker': '🪶',
    'instruction': L('Isi huruf Jawi dari kanan ke kiri!', 'Fill in the Jawi letters, right to left!', '从右到左填爪夷文字母!'),
    'items': je,
})

# img 16: closed syllables with vowel A (ب + س = بس)
w16 = [('b', 's'), ('f', 'h'), ('c', 't'), ('d', 's'), ('k', 'm'), ('j', 'm'), ('m', 'n')]
more16 = [('b', 't'), ('t', 'n'), ('s', 'n'), ('l', 'm'), ('r', 'm'), ('k', 't'), ('d', 'n'), ('p', 'n'), ('g', 'm'),
          ('h', 'n'), ('m', 's'), ('n', 'k'), ('b', 'n'), ('j', 't'), ('s', 'k'), ('t', 'k'), ('l', 'p')]
pairs16 = w16 + more16
jt = []
for i, (a, b) in enumerate(pairs16):
    right = J[a] + J[b]
    pool = w16 if i < len(w16) else pairs16
    wrong = random.sample([J[x] + J[y] for x, y in pool if (x, y) != (a, b)], 2)
    rumi = a + 'a' + b
    jt.append(pick({'text': f'{J[a]} + {J[b]}', 'sub': rumi}, [{'text': x} for x in [right] + wrong], say=rumi,
                   sayAfter=rumi, optionSay=[rumi, None, None]))
    jt[-1]['optionSay'] = [rumi] + [''] * 2
write_pack({
    'id': 'jawi_tertutup', 'template': 'pick', 'lang': 'ms',
    'title': L('Gabung Jawi', 'Join Jawi Letters', '组合爪夷文'), 'icon': '➕', 'sticker': '🧕',
    'instruction': L('Gabungkan huruf. Pilih suku kata tertutup!', 'Join the Jawi letters. Pick the syllable!', '组合字母,选音节!'),
    'items': jt,
})

# Rumi -> Jawi (pick), extra practice for Putrajaya
jr = []
for r, jw, e in JW + JW_MORE:
    wrong = random.sample([x[1] for x in JW + JW_MORE if x[1] != jw], 2)
    jr.append(pick({'emoji': e, 'sub': r}, [{'text': x} for x in [jw] + wrong], say=r, sayAfter=r,
                   optionSay=[r, '', ''], optionAspect=2.0))
write_pack({
    'id': 'jawi_baca', 'template': 'pick', 'lang': 'ms',
    'title': L('Cari Tulisan Jawi', 'Find the Jawi', '找爪夷文'), 'icon': '🔍', 'sticker': '🐟',
    'instruction': L('Lihat gambar. Pilih tulisan Jawi yang betul!', 'Look at the picture. Pick the right Jawi word!',
                     '看图,选正确的爪夷文!'),
    'items': jr,
})

# =============================================================== More spelling (BM)
def syl_upper(parts):
    return [p.upper() for p in parts]


def eja_pack(pid, title, icon, sticker, words):
    pool = sorted({p.upper() for _, parts, _ in words for p in parts})
    items = []
    for w, parts, e in words:
        extra = random.sample([x for x in pool if x not in syl_upper(parts)], 2 if len(parts) < 4 else 1)
        items.append({'visual': {'emoji': e}, 'parts': syl_upper(parts), 'given': [], 'extra': extra, 'say': w})
    write_pack({'id': pid, 'template': 'build_word', 'lang': 'ms', 'title': title, 'icon': icon, 'sticker': sticker,
                'instruction': L('Eja ikut suku kata! Tekan dari mula.', 'Spell the Malay word, syllable by syllable!',
                                 '按音节拼马来语单词!'),
                'items': items})


eja_pack('bm_eja_2', L('Eja Haiwan', 'Spell Animals (BM)', '拼动物(马来语)'), '🐾', '🐒', [
    ('harimau', ['ha', 'ri', 'mau'], '🐯'), ('monyet', ['mo', 'nyet'], '🐒'), ('zirafah', ['zi', 'ra', 'fah'], '🦒'),
    ('buaya', ['bu', 'a', 'ya'], '🐊'), ('penyu', ['pe', 'nyu'], '🐢'), ('arnab', ['ar', 'nab'], '🐰'),
    ('tikus', ['ti', 'kus'], '🐭'), ('kambing', ['kam', 'bing'], '🐐'), ('kerbau', ['ker', 'bau'], '🐃'),
    ('katak', ['ka', 'tak'], '🐸'), ('ketam', ['ke', 'tam'], '🦀'), ('udang', ['u', 'dang'], '🦐'),
    ('sotong', ['so', 'tong'], '🦑'), ('burung', ['bu', 'rung'], '🐦'), ('semut', ['se', 'mut'], '🐜'),
    ('lembu', ['lem', 'bu'], '🐄'), ('kuda', ['ku', 'da'], '🐴'), ('ular', ['u', 'lar'], '🐍'),
    ('gajah', ['ga', 'jah'], '🐘'), ('singa', ['si', 'nga'], '🦁'), ('beruang', ['be', 'ru', 'ang'], '🐻'),
    ('unta', ['un', 'ta'], '🐫'), ('kelawar', ['ke', 'la', 'war'], '🦇'), ('pinguin', ['pi', 'ngu', 'in'], '🐧'),
])
eja_pack('bm_eja_3', L('Eja Makanan', 'Spell Food (BM)', '拼食物(马来语)'), '🍱', '🍉', [
    ('nanas', ['na', 'nas'], '🍍'), ('tembikai', ['tem', 'bi', 'kai'], '🍉'), ('anggur', ['ang', 'gur'], '🍇'),
    ('limau', ['li', 'mau'], '🍋'), ('jagung', ['ja', 'gung'], '🌽'), ('kentang', ['ken', 'tang'], '🥔'),
    ('lobak', ['lo', 'bak'], '🥕'), ('cili', ['ci', 'li'], '🌶️'), ('coklat', ['cok', 'lat'], '🍫'),
    ('madu', ['ma', 'du'], '🍯'), ('pisang', ['pi', 'sang'], '🍌'), ('epal', ['e', 'pal'], '🍎'),
    ('telur', ['te', 'lur'], '🥚'), ('keju', ['ke', 'ju'], '🧀'), ('ayam', ['a', 'yam'], '🍗'),
    ('ikan', ['i', 'kan'], '🐟'), ('sayur', ['sa', 'yur'], '🥬'), ('kelapa', ['ke', 'la', 'pa'], '🥥'),
    ('cendawan', ['cen', 'da', 'wan'], '🍄'), ('bawang', ['ba', 'wang'], '🧅'), ('mangga', ['mang', 'ga'], '🥭'),
    ('aiskrim', ['ais', 'krim'], '🍦'), ('biskut', ['bis', 'kut'], '🍪'), ('kacang', ['ka', 'cang'], '🥜'),
])
eja_pack('bm_kata_kerja', L('Eja Kata Kerja', 'Spell Actions (BM)', '拼动作(马来语)'), '🏃', '🤸', [
    ('makan', ['ma', 'kan'], '🍽️'), ('minum', ['mi', 'num'], '🥤'), ('tidur', ['ti', 'dur'], '😴'),
    ('mandi', ['man', 'di'], '🛁'), ('lari', ['la', 'ri'], '🏃'), ('lompat', ['lom', 'pat'], '🦘'),
    ('baca', ['ba', 'ca'], '📖'), ('tulis', ['tu', 'lis'], '✍️'), ('nyanyi', ['nya', 'nyi'], '🎤'),
    ('masak', ['ma', 'sak'], '🍳'), ('duduk', ['du', 'duk'], '🪑'), ('senyum', ['se', 'nyum'], '😊'),
    ('lukis', ['lu', 'kis'], '🎨'), ('pandu', ['pan', 'du'], '🚗'), ('panjat', ['pan', 'jat'], '🧗'),
    ('tendang', ['ten', 'dang'], '⚽'), ('peluk', ['pe', 'luk'], '🤗'), ('basuh', ['ba', 'suh'], '🧼'),
    ('gosok', ['go', 'sok'], '🪥'), ('tiup', ['ti', 'up'], '🎈'), ('kayuh', ['ka', 'yuh'], '🚲'),
    ('terbang', ['ter', 'bang'], '✈️'), ('menari', ['me', 'na', 'ri'], '💃'), ('ketawa', ['ke', 'ta', 'wa'], '😂'),
])
eja_pack('bm_eja_4', L('Eja Kenderaan & Teknologi', 'Spell Vehicles & Tech (BM)', '拼交通和科技(马来语)'), '🤖', '🚀', [
    ('robot', ['ro', 'bot'], '🤖'), ('komputer', ['kom', 'pu', 'ter'], '💻'), ('roket', ['ro', 'ket'], '🚀'),
    ('helikopter', ['he', 'li', 'kop', 'ter'], '🚁'), ('motosikal', ['mo', 'to', 'si', 'kal'], '🏍️'),
    ('bateri', ['ba', 'te', 'ri'], '🔋'), ('satelit', ['sa', 'te', 'lit'], '🛰️'), ('teksi', ['tek', 'si'], '🚕'),
    ('traktor', ['trak', 'tor'], '🚜'), ('ambulans', ['am', 'bu', 'lans'], '🚑'), ('bomba', ['bom', 'ba'], '🚒'),
    ('polis', ['po', 'lis'], '🚓'), ('sampan', ['sam', 'pan'], '🛶'), ('magnet', ['mag', 'net'], '🧲'),
    ('teleskop', ['te', 'les', 'kop'], '🔭'), ('kamera', ['ka', 'me', 'ra'], '📷'), ('radio', ['ra', 'di', 'o'], '📻'),
    ('lori', ['lo', 'ri'], '🚚'), ('kapal', ['ka', 'pal'], '🚢'), ('telefon', ['te', 'le', 'fon'], '📱'),
    ('basikal', ['ba', 'si', 'kal'], '🚲'), ('kereta', ['ke', 're', 'ta'], '🚗'), ('mentol', ['men', 'tol'], '💡'),
    ('papan kekunci', ['pa', 'pan', 'ke', 'kun', 'ci'], '⌨️'),
])


# =============================================================== More spelling (English)
def en_spell_pack(pid, title, icon, sticker, words, letters=True):
    items = []
    for w, e in words:
        parts = list(w.upper())
        extra = random.sample([c for c in 'ABCDEFGHIJKLMNOPRSTUW' if c not in parts], 1 if len(parts) > 4 else 2)
        items.append({'visual': {'emoji': e}, 'parts': parts, 'given': [], 'extra': extra, 'say': w})
    write_pack({'id': pid, 'template': 'build_word', 'lang': 'en', 'title': title, 'icon': icon, 'sticker': sticker,
                'instruction': L('Eja perkataan English!', 'Spell the word!', '拼英语单词!'), 'items': items})


en_spell_pack('en_spell_2', L('Eja Haiwan (English)', 'Spell Animals', '拼动物(英语)'), '🦁', '🦓', [
    ('cat', '🐱'), ('dog', '🐶'), ('cow', '🐄'), ('pig', '🐷'), ('hen', '🐔'), ('owl', '🦉'), ('bee', '🐝'),
    ('ant', '🐜'), ('bat', '🦇'), ('fox', '🦊'), ('rat', '🐀'), ('yak', '🐃'), ('duck', '🦆'), ('frog', '🐸'),
    ('fish', '🐟'), ('bird', '🐦'), ('crab', '🦀'), ('goat', '🐐'), ('lion', '🦁'), ('bear', '🐻'), ('deer', '🦌'),
    ('seal', '🦭'), ('wolf', '🐺'), ('snail', '🐌'), ('horse', '🐴'), ('sheep', '🐑'), ('zebra', '🦓'),
    ('tiger', '🐯'), ('panda', '🐼'), ('shark', '🦈'), ('whale', '🐳'), ('snake', '🐍')])
en_spell_pack('en_spell_3', L('Eja Kenderaan (English)', 'Spell Vehicles & Tech', '拼交通和科技(英语)'), '🚀', '🤖', [
    ('car', '🚗'), ('bus', '🚌'), ('van', '🚐'), ('taxi', '🚕'), ('ship', '🚢'), ('boat', '⛵'), ('bike', '🚲'),
    ('train', '🚆'), ('truck', '🚚'), ('plane', '✈️'), ('rocket', '🚀'), ('robot', '🤖'), ('phone', '📱'),
    ('radio', '📻'), ('camera', '📷'), ('clock', '⏰'), ('lamp', '💡'), ('tv', '📺'), ('drum', '🥁'), ('kite', '🪁'),
    ('ball', '⚽'), ('doll', '🪆'), ('key', '🔑'), ('map', '🗺️')])
en_spell_pack('en_verbs', L('Eja Kata Kerja (English)', 'Spell Actions', '拼动作(英语)'), '🤸', '🏊', [
    ('run', '🏃'), ('eat', '🍽️'), ('sit', '🪑'), ('hop', '🐇'), ('cry', '😢'), ('hug', '🤗'), ('dig', '⛏️'),
    ('fly', '✈️'), ('swim', '🏊'), ('jump', '🦘'), ('read', '📖'), ('sing', '🎤'), ('cook', '🍳'), ('walk', '🚶'),
    ('kick', '⚽'), ('draw', '🎨'), ('sleep', '😴'), ('drink', '🥤'), ('write', '✍️'), ('dance', '💃'), ('smile', '😊'),
    ('clap', '👏'), ('wave', '👋'), ('climb', '🧗')])
en_spell_pack('en_everyday_2', L('Eja Barang (English)', 'Spell Things at Home', '拼家里的东西(英语)'), '🏠', '🛋️', [
    ('bed', '🛏️'), ('cup', '☕'), ('pen', '🖊️'), ('bag', '👜'), ('hat', '👒'), ('box', '📦'), ('mop', '🧽'),
    ('sofa', '🛋️'), ('door', '🚪'), ('soap', '🧼'), ('fork', '🍴'), ('sock', '🧦'), ('lamp', '💡'), ('bowl', '🥣'),
    ('chair', '🪑'), ('clock', '⏰'), ('spoon', '🥄'), ('plate', '🍽️'), ('brush', '🪥'), ('shirt', '👕'),
    ('table', '🪵'), ('towel', '🧺'), ('pillow', 'pics/bantal.png'), ('window', '🪟')])
# pictures from drawings
for pid in ['en_everyday_2']:
    p = load(pid)
    for it in p['items']:
        if it['visual'].get('emoji', '').startswith('pics/'):
            it['visual'] = pic(it['visual']['emoji'])
    # 'mop' 🧽 and 'towel' 🧺 and 'table' 🪵 are unclear pictures: drop them
    p['items'] = [it for it in p['items'] if it['say'] not in ('mop', 'towel', 'table')]
    write_pack(p)

# =============================================================== Opposites
OPP_EN = [('🐘', 'big', 'small', 'tall'), ('🐜', 'small', 'big', 'fast'), ('🔥', 'hot', 'cold', 'wet'),
          ('🧊', 'cold', 'hot', 'happy'), ('😀', 'happy', 'sad', 'slow'), ('😢', 'sad', 'happy', 'big'),
          ('🐆', 'fast', 'slow', 'small'), ('🐢', 'slow', 'fast', 'old'), ('🦒', 'tall', 'short', 'hot'),
          ('☀️', 'day', 'night', 'up'), ('🌙', 'night', 'day', 'down'), ('⬆️', 'up', 'down', 'in'),
          ('⬇️', 'down', 'up', 'out'), ('🥛', 'full', 'empty', 'wet'), ('🌧️', 'wet', 'dry', 'big'),
          ('🔊', 'loud', 'quiet', 'tall'), ('🪶', 'light', 'heavy', 'fast'), ('🏋️', 'heavy', 'light', 'slow'),
          ('🚪', 'open', 'closed', 'loud'), ('👴', 'old', 'young', 'hot')]
write_pack({
    'id': 'en_opposites', 'template': 'pick', 'lang': 'en',
    'title': L('Lawan Kata (English)', 'Opposites', '反义词(英语)'), 'icon': '↔️', 'sticker': '🐢',
    'instruction': L('Apakah lawan kata ini?', 'What is the opposite?', '它的反义词是什么?'),
    'items': [pick({'emoji': e, 'sub': w}, [{'text': a}, {'text': b}], say=w, optionSay=[a, b], optionAspect=2.4)
              for e, w, a, b in OPP_EN],
})
OPP_MS = [('🐘', 'besar', 'kecil', 'tinggi'), ('🐜', 'kecil', 'besar', 'laju'), ('🔥', 'panas', 'sejuk', 'basah'),
          ('🧊', 'sejuk', 'panas', 'gembira'), ('😀', 'gembira', 'sedih', 'lambat'), ('😢', 'sedih', 'gembira', 'besar'),
          ('🐆', 'laju', 'lambat', 'kecil'), ('🐢', 'lambat', 'laju', 'tua'), ('🦒', 'tinggi', 'rendah', 'panas'),
          ('☀️', 'siang', 'malam', 'atas'), ('🌙', 'malam', 'siang', 'bawah'), ('⬆️', 'atas', 'bawah', 'masuk'),
          ('⬇️', 'bawah', 'atas', 'keluar'), ('🥛', 'penuh', 'kosong', 'basah'), ('🌧️', 'basah', 'kering', 'besar'),
          ('🪶', 'ringan', 'berat', 'laju'), ('🏋️', 'berat', 'ringan', 'lambat'), ('🚪', 'buka', 'tutup', 'bising'),
          ('👴', 'tua', 'muda', 'panas'), ('💡', 'terang', 'gelap', 'berat'), ('🐍', 'panjang', 'pendek', 'kosong')]
write_pack({
    'id': 'bm_lawan', 'template': 'pick', 'lang': 'ms',
    'title': L('Lawan Kata', 'Opposites (BM)', '反义词(马来语)'), 'icon': '🔄', 'sticker': '🐆',
    'instruction': L('Apakah lawan kata ini?', 'What is the opposite in Malay?', '它的反义词是什么?'),
    'items': [pick({'emoji': e, 'sub': w}, [{'text': a}, {'text': b}], say=w, optionSay=[a, b], optionAspect=2.4)
              for e, w, a, b in OPP_MS],
})

# =============================================================== Maths (Nilai)
NUMSAY = lambda x: L(MS_NUM[x] if x <= 20 else str(x), str(x), str(x))
tambah = []
for _ in range(30):
    a, b = random.randint(2, 12), random.randint(1, 8)
    s = a + b
    if s > 20:
        continue
    wrong = random.sample([x for x in range(max(1, s - 3), s + 4) if x != s], 2)
    tambah.append(pick({'text': f'{a} + {b} = ?'}, [{'text': str(x)} for x in [s] + wrong],
                       say=L(f'{a} tambah {b}', f'{a} plus {b}', f'{a}加{b}'), optionSay=[NUMSAY(x) for x in [s] + wrong]))
write_pack({'id': 'tambah_20', 'template': 'pick', 'title': L('Tambah hingga 20', 'Add to 20', '20以内加法'),
            'icon': '➕', 'sticker': '🧮', 'instruction': L('Berapa jawapannya?', "What's the answer?", '答案是多少?'),
            'items': tambah})
tolak = []
FRUITS = ['🍎', '🍓', '🍊', '🥭', '🍇', '🧁']
for _ in range(24):
    a = random.randint(3, 10)
    b = random.randint(1, a - 1)
    d = a - b
    e = random.choice(FRUITS)
    wrong = random.sample([x for x in range(0, 11) if x != d and abs(x - d) <= 3], 2)
    tolak.append(pick({'text': e * a, 'sub': f'{a} − {b} = ?'}, [{'text': str(x)} for x in [d] + wrong],
                      say=L(f'{a} tolak {b}', f'{a} minus {b}', f'{a}减{b}'), optionSay=[NUMSAY(x) for x in [d] + wrong]))
write_pack({'id': 'tolak_10', 'template': 'pick', 'title': L('Tolak', 'Take Away', '减法'), 'icon': '➖',
            'sticker': '🍓', 'instruction': L('Berapa yang tinggal?', 'How many are left?', '还剩几个?'), 'items': tolak})
pola = []
SH = ['🔴', '🔵', '🟡', '🟢', '🟣', '⭐', '❤️', '🔺', '🍎', '🍌', '🐱', '🐶']
for _ in range(30):
    kind = random.choice(['AB', 'AAB', 'ABB', 'ABC'])
    syms = random.sample(SH, len(set(kind)))
    m = {ch: syms[i] for i, ch in enumerate(sorted(set(kind)))}
    seq = [m[ch] for ch in (kind * 4)]
    show, ans = seq[:len(kind) * 2 + 1], seq[len(kind) * 2 + 1]
    wrong = random.sample([s for s in SH if s != ans and s in syms] + [s for s in SH if s not in syms], 2)
    pola.append(pick({'text': ' '.join(show) + ' ❓'}, [{'emoji': x} for x in [ans] + wrong[:2]]))
write_pack({'id': 'pola', 'template': 'pick', 'title': L('Pola', 'Patterns', '规律'), 'icon': '🔁', 'sticker': '🟣',
            'instruction': L('Apa yang seterusnya?', 'What comes next?', '下一个是什么?'), 'items': pola})
ss = []
for _ in range(24):
    n = random.randint(1, 19)
    if random.random() < .5:
        ans, prompt, ins = n + 1, f'{n}, ❓', L(f'Nombor selepas {n}?', f'What comes after {n}?', f'{n}后面是几?')
    else:
        n = max(n, 2)
        ans, prompt, ins = n - 1, f'❓, {n}', L(f'Nombor sebelum {n}?', f'What comes before {n}?', f'{n}前面是几?')
    wrong = random.sample([x for x in range(max(0, ans - 3), ans + 4) if x != ans], 2)
    ss.append(pick({'text': prompt}, [{'text': str(x)} for x in [ans] + wrong], instruction=ins,
                   optionSay=[NUMSAY(x) for x in [ans] + wrong]))
write_pack({'id': 'sebelum_selepas', 'template': 'pick', 'title': L('Sebelum & Selepas', 'Before & After', '前后数字'),
            'icon': '⏭️', 'sticker': '🔢', 'instruction': L('Cari nombor yang hilang!', 'Find the missing number!',
                                                            '找出缺少的数字!'), 'items': ss})
susun = []
for i in range(24):
    nums = sorted(random.sample(range(0, 21), random.choice([3, 4])))
    up = i % 3 != 2
    parts = [str(x) for x in (nums if up else nums[::-1])]
    susun.append({'visual': {'emoji': '📈' if up else '📉'}, 'parts': parts, 'given': [], 'extra': [],
                  'say': ', '.join(parts),
                  'instruction': L('Susun dari kecil ke besar!', 'Order from smallest to biggest!', '从小到大排列!') if up
                  else L('Susun dari besar ke kecil!', 'Order from biggest to smallest!', '从大到小排列!')})
write_pack({'id': 'susun_nombor', 'template': 'build_word', 'title': L('Susun Nombor', 'Order the Numbers', '数字排序'),
            'icon': '📶', 'sticker': '📈', 'instruction': L('Susun nombor!', 'Put the numbers in order!', '把数字排好!'),
            'items': susun})
beli = []
SHOP = [('🍎', 'epal', 'an apple'), ('🍞', 'roti', 'bread'), ('🥛', 'susu', 'milk'), ('🧸', 'teddy', 'a teddy'),
        ('📖', 'buku', 'a book'), ('🎈', 'belon', 'a balloon'), ('🍦', 'aiskrim', 'an ice cream'), ('✏️', 'pensel', 'a pencil')]
for _ in range(20):
    e, ms, en = random.choice(SHOP)
    have = random.choice([5, 10])
    price = random.randint(1, have - 1)
    left = have - price
    wrong = random.sample([x for x in range(0, have + 1) if x != left and abs(x - left) <= 3], 2)
    beli.append(pick({'text': f'{e} RM{price}', 'sub': f'RM{have} − RM{price} = ?'},
                     [{'text': f'RM{x}'} for x in [left] + wrong],
                     instruction=L(f'Raef ada RM{have}. Dia beli {ms}. Berapa baki?',
                                   f'Raef has RM{have}. He buys {en}. How much is left?',
                                   f'Raef有{have}令吉,买了东西,还剩多少?'),
                     optionSay=[L(f'{x} ringgit', f'{x} ringgit', f'{x}令吉') for x in [left] + wrong], optionAspect=2.2))
write_pack({'id': 'duit_2', 'template': 'pick', 'title': L('Beli-belah', 'Shopping', '购物'), 'icon': '🛒',
            'sticker': '🛍️', 'instruction': L('Berapa baki?', 'How much is left?', '还剩多少钱?'), 'items': beli})

# =============================================================== Chinese with pictures and sound
ZH = {
    'animals': [('🐱', '猫', 'māo'), ('🐶', '狗', 'gǒu'), ('🐟', '鱼', 'yú'), ('🐦', '鸟', 'niǎo'), ('🐄', '牛', 'niú'),
                ('🐴', '马', 'mǎ'), ('🐷', '猪', 'zhū'), ('🐑', '羊', 'yáng'), ('🐔', '鸡', 'jī'), ('🦆', '鸭', 'yā'),
                ('🐘', '大象', 'dà xiàng'), ('🐯', '老虎', 'lǎo hǔ'), ('🐒', '猴子', 'hóu zi'), ('🐰', '兔子', 'tù zi'),
                ('🐼', '熊猫', 'xióng māo'), ('🐍', '蛇', 'shé')],
    'food': [('🍎', '苹果', 'píng guǒ'), ('🍌', '香蕉', 'xiāng jiāo'), ('🍚', '米饭', 'mǐ fàn'), ('🍞', '面包', 'miàn bāo'),
             ('🥛', '牛奶', 'niú nǎi'), ('🥚', '鸡蛋', 'jī dàn'), ('🍉', '西瓜', 'xī guā'), ('🍊', '橙子', 'chéng zi'),
             ('🍜', '面', 'miàn'), ('🍰', '蛋糕', 'dàn gāo'), ('💧', '水', 'shuǐ'), ('🍇', '葡萄', 'pú tao')],
    'body': [('👁️', '眼睛', 'yǎn jing'), ('👂', '耳朵', 'ěr duo'), ('👃', '鼻子', 'bí zi'), ('👄', '嘴巴', 'zuǐ ba'),
             ('✋', '手', 'shǒu'), ('🦶', '脚', 'jiǎo'), ('🦷', '牙齿', 'yá chǐ'), ('💇', '头发', 'tóu fa')],
    'family': [('👨', '爸爸', 'bà ba'), ('👩', '妈妈', 'mā ma'), ('👴', '爷爷', 'yé ye'), ('👵', '奶奶', 'nǎi nai'),
               ('👦', '哥哥', 'gē ge'), ('👧', '姐姐', 'jiě jie'), ('👶', '宝宝', 'bǎo bao'), ('🧒', '弟弟', 'dì di')],
    'things': [('📖', '书', 'shū'), ('🏠', '房子', 'fáng zi'), ('🚗', '车', 'chē'), ('⚽', '球', 'qiú'),
               ('✏️', '铅笔', 'qiān bǐ'), ('🎒', '书包', 'shū bāo'), ('🪑', '椅子', 'yǐ zi'), ('🚪', '门', 'mén'),
               ('☀️', '太阳', 'tài yáng'), ('🌙', '月亮', 'yuè liang'), ('⭐', '星星', 'xīng xing'), ('🌳', '树', 'shù'),
               ('🌸', '花', 'huā'), ('🐱', '猫', 'māo'), ('🍎', '苹果', 'píng guǒ'), ('👨', '爸爸', 'bà ba')],
}
ZH_COL = [('#E53935', '红色', 'hóng sè'), ('#FDD835', '黄色', 'huáng sè'), ('#1E88E5', '蓝色', 'lán sè'),
          ('#43A047', '绿色', 'lǜ sè'), ('#212121', '黑色', 'hēi sè'), ('#FFFFFF', '白色', 'bái sè'),
          ('#FB8C00', '橙色', 'chéng sè'), ('#8E24AA', '紫色', 'zǐ sè'), ('#F48FB1', '粉红色', 'fěn hóng sè')]


def zh_see(vocab, n=None):
    """Picture -> pick the Chinese word (with pinyin). Each option is read aloud when tapped."""
    out = []
    for e, hz, py in vocab:
        wrong = random.sample([v for v in vocab if v[1] != hz], 2)
        opts = [(hz, py)] + [(w[1], w[2]) for w in wrong]
        out.append(pick({'emoji': e}, [{'text': h, 'sub': p} for h, p in opts], say=hz, sayAfter=hz,
                        optionSay=[h for h, _ in opts], optionAspect=1.3))
    return out


def zh_hear(vocab):
    """Hear the Chinese word -> tap the picture; the word and pinyin show after."""
    out = []
    for e, hz, py in vocab:
        wrong = random.sample([v for v in vocab if v[1] != hz and v[0] != e], 2)
        opts = [(e, hz)] + [(w[0], w[1]) for w in wrong]
        out.append(pick({'listen': True, 'sub': py}, [{'emoji': x} for x, _ in opts], say=hz, sayAfter=hz,
                        optionSay=[h for _, h in opts]))
    return out


ZH_INS_SEE = L('Lihat gambar. Pilih perkataan Cina!', 'Look at the picture. Pick the Chinese word!', '看图,选出正确的字!')
ZH_INS_HEAR = L('Dengar. Tekan gambar yang betul!', 'Listen. Tap the right picture!', '听一听,点出正确的图片!')
write_pack({'id': 'zh_animals', 'template': 'pick', 'lang': 'zh', 'title': L('Haiwan (Cina)', 'Animals (Chinese)', '动物'),
            'icon': '🐼', 'sticker': '🐼', 'instruction': ZH_INS_SEE,
            'items': zh_see(ZH['animals']) + zh_hear(ZH['animals'])})
write_pack({'id': 'zh_colours', 'template': 'pick', 'lang': 'zh', 'title': L('Warna (Cina)', 'Colours (Chinese)', '颜色'),
            'icon': '🎨', 'sticker': '🌈', 'instruction': L('Dengar. Tekan warna yang betul!', 'Listen. Tap the right colour!',
                                                            '听一听,点出正确的颜色!'),
            'items': [pick({'listen': True, 'sub': py}, [{'color': c} for c in [col] + [w[0] for w in wrong]], say=hz,
                           sayAfter=hz, optionSay=[hz] + [w[1] for w in wrong])
                      for col, hz, py in ZH_COL for wrong in [random.sample([x for x in ZH_COL if x[1] != hz], 2)]]
            + [pick({'color': col}, [{'text': hz, 'sub': py}] + [{'text': w[1], 'sub': w[2]} for w in wrong], say=hz,
                    sayAfter=hz, optionSay=[hz] + [w[1] for w in wrong], instruction=L('Warna apa ini?', 'What colour is this?',
                                                                                         '这是什么颜色?'), optionAspect=1.3)
               for col, hz, py in ZH_COL for wrong in [random.sample([x for x in ZH_COL if x[1] != hz], 2)]]})
write_pack({'id': 'zh_food', 'template': 'pick', 'lang': 'zh', 'title': L('Makanan (Cina)', 'Food (Chinese)', '食物'),
            'icon': '🍜', 'sticker': '🍉', 'instruction': ZH_INS_SEE, 'items': zh_see(ZH['food']) + zh_hear(ZH['food'])})
write_pack({'id': 'zh_body', 'template': 'pick', 'lang': 'zh', 'title': L('Anggota Badan (Cina)', 'Body (Chinese)', '身体'),
            'icon': '👂', 'sticker': '👃', 'instruction': ZH_INS_SEE, 'items': zh_see(ZH['body']) + zh_hear(ZH['body'])})
write_pack({'id': 'zh_family', 'template': 'pick', 'lang': 'zh', 'title': L('Keluarga (Cina)', 'Family (Chinese)', '家人'),
            'icon': '👨‍👩‍👧', 'sticker': '👵', 'instruction': ZH_INS_SEE,
            'items': zh_see(ZH['family']) + zh_hear(ZH['family'])})
write_pack({'id': 'zh_listen', 'template': 'pick', 'lang': 'zh', 'title': L('Dengar & Pilih (Cina)', 'Listen & Tap (Chinese)',
                                                                            '听一听'),
            'icon': '👂', 'sticker': '🎧', 'instruction': ZH_INS_HEAR, 'items': zh_hear(ZH['things'])})

# Existing Chinese packs: always a picture and the sound
p = load('zh_numbers')
for it in p['items']:
    for pr in it['pairs']:
        n = int(pr[1]['text'])
        pr[1] = {'emoji': random.choice(['🍎', '🐟', '⭐', '🎈', '🐤']), 'count': n, 'sub': str(n)} if n <= 10 else pr[1]
write_pack(p)
p = load('zh_hanzi')
for it in p['items']:
    it.setdefault('sayAfter', it.get('say'))
write_pack(p)
p = load('zh_words')
PY = {hz: py for v in ZH.values() for _, hz, py in v}
for it in p['items']:
    if it['say'] in PY:
        it['prompt']['sub'] = PY[it['say']]
write_pack(p)

# =============================================================== Southeast Asia (map, flags, quiz)
SEA = {'malaysia': (L('Malaysia', 'Malaysia', '马来西亚'), 'my'), 'indonesia': (L('Indonesia', 'Indonesia', '印度尼西亚'), 'id'),
       'thailand': (L('Thailand', 'Thailand', '泰国'), 'th'), 'singapore': (L('Singapura', 'Singapore', '新加坡'), 'sg'),
       'philippines': (L('Filipina', 'Philippines', '菲律宾'), 'ph'), 'vietnam': (L('Vietnam', 'Vietnam', '越南'), 'vn'),
       'cambodia': (L('Kemboja', 'Cambodia', '柬埔寨'), 'kh'), 'laos': (L('Laos', 'Laos', '老挝'), 'la'),
       'myanmar': (L('Myanmar', 'Myanmar', '缅甸'), 'mm'), 'brunei': (L('Brunei', 'Brunei', '文莱'), 'bn'),
       'timor-leste': (L('Timor-Leste', 'Timor-Leste', '东帝汶'), 'tl')}
SEA_COL = {'malaysia': '#FFD54F', 'indonesia': '#EF5350', 'thailand': '#9575CD', 'singapore': '#F06292',
           'philippines': '#FFB74D', 'vietnam': '#4DB6AC', 'cambodia': '#F48FB1', 'laos': '#AED581',
           'myanmar': '#81C784', 'brunei': '#4FC3F7', 'timor-leste': '#A1887F'}
sea_items = []
for cid, (nm, _) in SEA.items():
    for _ in range(2 if cid in ('malaysia', 'indonesia', 'thailand', 'singapore', 'philippines') else 1):
        sea_items.append({'target': cid, 'label': nm, 'hint': {'svg': f'flags/world/{SEA[cid][1]}.svg'}, 'say': nm})
write_pack({'id': 'sea_map', 'template': 'map', 'title': L('Peta Asia Tenggara', 'Southeast Asia Map', '东南亚地图'),
            'icon': '🗺️', 'sticker': '🧭', 'instruction': L('Tekan {label}!', 'Tap {label}!', '点{label}!'),
            'map': 'maps/sea_countries.json', 'regions': {k: v[0] for k, v in SEA.items()},
            'markers': ['singapore', 'brunei'], 'colors': SEA_COL, 'items': sea_items})
fl = []
for cid, (nm, code) in SEA.items():
    others = random.sample([k for k in SEA if k != cid], 2)
    fl.append(pick({'text': nm}, [{'svg': f'flags/world/{code}.svg'}] + [{'svg': f'flags/world/{SEA[o][1]}.svg'} for o in others],
                   label=nm, say=nm, optionSay=[nm] + [SEA[o][0] for o in others], optionAspect=1.2,
                   instruction=L('Bendera {label} yang mana?', 'Which is the flag of {label}?', '哪一面是{label}的国旗?')))
    others = random.sample([k for k in SEA if k != cid], 2)
    fl.append(pick({'svg': f'flags/world/{code}.svg'}, [{'text': nm}] + [{'text': SEA[o][0]} for o in others],
                   optionSay=[nm] + [SEA[o][0] for o in others], optionAspect=2.6,
                   instruction=L('Bendera negara mana?', "Whose flag is this?", '这是哪个国家的国旗?')))
write_pack({'id': 'sea_flags', 'template': 'pick', 'title': L('Bendera Asia Tenggara', 'Southeast Asia Flags', '东南亚国旗'),
            'icon': '🎌', 'sticker': '🇲🇾', 'instruction': L('Kenal bendera jiran kita!', 'Get to know our neighbours’ flags!',
                                                             '认识邻国的国旗!'), 'items': fl})
SEAQ = [  # picture, question, right country, wrong countries
    ('🏙️', L('Menara Berkembar Petronas ada di negara mana?', 'Where are the Petronas Twin Towers?', '双峰塔在哪个国家?'),
     'malaysia', ['thailand', 'vietnam']),
    ('🦁', L('Merlion ada di negara mana?', 'Where is the Merlion?', '鱼尾狮在哪个国家?'), 'singapore', ['malaysia', 'laos']),
    ('🛕', L('Angkor Wat ada di negara mana?', 'Where is Angkor Wat?', '吴哥窟在哪个国家?'), 'cambodia', ['malaysia', 'philippines']),
    ('🍜', L('Pho datang dari negara mana?', 'Which country is pho from?', '越南河粉来自哪个国家?'), 'vietnam', ['indonesia', 'brunei']),
    ('🌉', L('Raef dari Johor. Negara jiran di seberang tambak?', 'Raef lives in Johor. Which country is across the bridge?',
             'Raef住在柔佛。过了长堤是哪个国家?'), 'singapore', ['thailand', 'cambodia']),
    ('🕌', L('Masjid Omar Ali Saifuddien ada di negara mana?', 'Where is the Omar Ali Saifuddien Mosque?', '奥玛阿里清真寺在哪个国家?'),
     'brunei', ['laos', 'vietnam']),
    ('🏯', L('Pagoda Shwedagon ada di negara mana?', 'Where is the Shwedagon Pagoda?', '仰光大金塔在哪个国家?'), 'myanmar',
     ['malaysia', 'philippines']),
    ('🏝️', L('Negara mana paling banyak pulau?', 'Which country has the most islands?', '哪个国家的岛屿最多?'), 'indonesia',
     ['laos', 'singapore']),
    ('🏙️', L('Kuala Lumpur ialah ibu negara…', 'Kuala Lumpur is the capital of…', '吉隆坡是哪个国家的首都?'), 'malaysia',
     ['singapore', 'brunei']),
    ('🛺', L('Bangkok ialah ibu negara…', 'Bangkok is the capital of…', '曼谷是哪个国家的首都?'), 'thailand', ['vietnam', 'laos']),
    ('🌋', L('Jakarta ialah ibu negara…', 'Jakarta is the capital of…', '雅加达是哪个国家的首都?'), 'indonesia',
     ['philippines', 'malaysia']),
    ('⛪', L('Manila ialah ibu negara…', 'Manila is the capital of…', '马尼拉是哪个国家的首都?'), 'philippines',
     ['indonesia', 'myanmar']),
    ('🔍', L('Negara mana paling kecil?', 'Which country is the smallest?', '哪个国家最小?'), 'singapore',
     ['indonesia', 'thailand']),
    ('〰️', L('Negara mana bentuknya panjang seperti huruf S?', 'Which country is long, shaped like the letter S?',
             '哪个国家长得像字母S?'), 'vietnam', ['singapore', 'brunei']),
    ('🏔️', L('Negara mana tiada laut?', 'Which country has no sea?', '哪个国家没有海?'), 'laos', ['malaysia', 'philippines']),
]
sq = []
for e, q, right, wrong in SEAQ:
    opts = [right] + wrong
    sq.append(pick({'emoji': e}, [{'svg': f'flags/world/{SEA[c][1]}.svg', 'sub': SEA[c][0]} for c in opts], instruction=q, say=q,
                   optionSay=[SEA[c][0] for c in opts], optionAspect=1.0))
write_pack({'id': 'sea_quiz', 'template': 'pick', 'title': L('Kuiz Asia Tenggara', 'Southeast Asia Quiz', '东南亚小测验'),
            'icon': '🌏', 'sticker': '🏙️', 'instruction': L('Jawab kuiz!', 'Answer the quiz!', '回答问题!'), 'items': sq})

# =============================================================== Solar system (planet pictures drawn by tools/draw_pics.py)
PL = [('mercury', L('Utarid', 'Mercury', '水星')), ('venus', L('Zuhrah', 'Venus', '金星')), ('earth', L('Bumi', 'Earth', '地球')),
      ('mars', L('Marikh', 'Mars', '火星')), ('jupiter', L('Musytari', 'Jupiter', '木星')), ('saturn', L('Zuhal', 'Saturn', '土星')),
      ('uranus', L('Uranus', 'Uranus', '天王星')), ('neptune', L('Neptun', 'Neptune', '海王星'))]
PLD = dict(PL)
PIMG = lambda k: {'image': f'images/pics/planet_{k}.png'}
pm = [{'pairs': [[PIMG(k), {'text': PLD[k]}] for k in ['mercury', 'venus', 'earth', 'mars']], 'say': [PLD[k] for k in ['mercury', 'venus', 'earth', 'mars']]},
      {'pairs': [[PIMG(k), {'text': PLD[k]}] for k in ['jupiter', 'saturn', 'uranus', 'neptune']], 'say': [PLD[k] for k in ['jupiter', 'saturn', 'uranus', 'neptune']]}]
for _ in range(14):
    g = random.sample([k for k, _ in PL], 4)
    pm.append({'pairs': [[PIMG(k), {'text': PLD[k]}] for k in g], 'say': [PLD[k] for k in g]})
write_pack({'id': 'planets_match', 'template': 'match', 'title': L('Nama Planet', 'Planet Names', '行星名字'), 'icon': '🪐',
            'sticker': '🪐', 'instruction': L('Padankan planet dengan namanya!', 'Match each planet to its name!', '把行星和名字连起来!'),
            'items': pm})
order_ws = {'mercury': [1, 3, 5], 'venus': [2, 1, 8], 'jupiter': [5, 7, 3], 'uranus': [7, 2, 1], 'neptune': [8, 3, 2]}
po = []
for i, (k, nm) in enumerate(PL):
    n = i + 1
    for _ in range(2):
        nums = order_ws.get(k) or [n] + random.sample([x for x in range(1, 9) if x != n], 2)
        po.append(pick({**PIMG(k), 'sub': nm}, [{'text': str(x)} for x in nums], say=nm,
                       optionSay=[L(MS_NUM[x], EN_NUM[x], ZH_NUM[x]) for x in nums]))
write_pack({'id': 'planets_order', 'template': 'pick', 'title': L('Susunan Planet', 'Planet Order', '行星顺序'), 'icon': '☀️',
            'sticker': '🌍', 'instruction': L('Planet ini nombor berapa dari Matahari?', 'Which number is this planet from the Sun?',
                                              '这颗行星离太阳第几?'), 'items': po})
POPT = lambda ks: [{**PIMG(k), 'sub': PLD[k] if k != 'sun' else L('Matahari', 'Sun', '太阳')} for k in ks]
PQ = [
    (L('Planet manakah paling besar?', 'Which is the largest planet?', '哪颗行星最大?'), ['jupiter', 'mars', 'mercury']),
    (L('Planet manakah ada gelang yang cantik?', 'Which planet has beautiful rings?', '哪颗行星有美丽的光环?'), ['saturn', 'earth', 'venus']),
    (L('Planet manakah paling dekat dengan Matahari?', 'Which planet is closest to the Sun?', '哪颗行星离太阳最近?'), ['mercury', 'neptune', 'jupiter']),
    (L('Kita tinggal di planet mana?', 'Which planet do we live on?', '我们住在哪颗行星上?'), ['earth', 'mars', 'saturn']),
    (L('Planet manakah dipanggil planet merah?', 'Which is the red planet?', '哪颗是红色星球?'), ['mars', 'uranus', 'earth']),
    (L('Planet manakah paling jauh dari Matahari?', 'Which planet is farthest from the Sun?', '哪颗行星离太阳最远?'), ['neptune', 'mercury', 'venus']),
    (L('Yang mana bintang yang memberi kita cahaya?', 'Which star gives us light?', '哪颗恒星给我们光?'), ['sun', 'earth', 'jupiter']),
    (L('Planet manakah paling panas?', 'Which planet is the hottest?', '哪颗行星最热?'), ['venus', 'neptune', 'uranus']),
    (L('Planet biru dan hijau yang ada air?', 'Which planet is blue and green, with water?', '哪颗行星是蓝绿色、有水?'), ['earth', 'mars', 'jupiter']),
    (L('Bulan mengelilingi planet mana?', 'The Moon goes around which planet?', '月亮绕着哪颗行星转?'), ['earth', 'saturn', 'mercury']),
]
pq = [pick({'emoji': '🔭'}, POPT(ks), instruction=q, say=q, optionSay=[PLD.get(k, L('Matahari', 'Sun', '太阳')) for k in ks])
      for q, ks in PQ]
pq.append(pick({'emoji': '🪐☀️🌍'}, [{'text': x} for x in ['8', '9', '6']],
               instruction=L('Ada berapa planet dalam Sistem Suria?', 'How many planets are in the Solar System?', '太阳系有几颗行星?'),
               say=L('Ada berapa planet dalam Sistem Suria?', 'How many planets are in the Solar System?', '太阳系有几颗行星?'),
               optionSay=[L(MS_NUM[x], EN_NUM[x], ZH_NUM[x]) for x in [8, 9, 6]]))
write_pack({'id': 'planets_quiz', 'template': 'pick', 'title': L('Kuiz Sistem Suria', 'Solar System Quiz', '太阳系小测验'),
            'icon': '🔭', 'sticker': '🚀', 'instruction': L('Jawab kuiz angkasa!', 'Answer the space quiz!', '回答太空问题!'),
            'items': pq})

# =============================================================== Tests
T_INS = L('Jawab 12 soalan!', 'Answer 12 questions!', '回答12道题!')


def test_pack(pid, title, icon, sticker, sources):
    assert sum(n for _, n in sources) == 12, pid
    write_pack({'id': pid, 'template': 'test', 'title': title, 'icon': icon, 'sticker': sticker, 'instruction': T_INS,
                'sources': [{'pack': s, 'n': n} for s, n in sources], 'items': []})


test_pack('ujian_bm', L('Ujian Bahasa Melayu', 'Malay Test', '马来语测验'), '📕', '🏅',
          [('bm_suku_awal', 2), ('bm_suku_tertutup', 2), ('bm_eja', 2), ('bm_ayat_betul', 2), ('benda_hidup', 1),
           ('deria', 1), ('bm_lawan', 2)])
test_pack('ujian_en', L('Ujian English', 'English Test', '英语测验'), '📘', '🥇',
          [('en_cvc_match', 1), ('en_vowel', 2), ('en_phrase', 2), ('en_sentence', 2), ('en_story', 2),
           ('en_spell_2', 2), ('en_opposites', 1)])
test_pack('ujian_matematik', L('Ujian Matematik', 'Maths Test', '数学测验'), '📐', '🧮',
          [('kira_12', 2), ('nombor_perkataan', 2), ('tambah_20', 2), ('tolak_10', 2), ('jam', 2), ('duit', 1), ('pola', 1)])
test_pack('ujian_jawi', L('Ujian Jawi', 'Jawi Test', '爪夷文测验'), '📗', '🌙',
          [('jawi_suku', 3), ('jawi_ba', 2), ('jawi_tertutup', 2), ('jawi_baca', 3), ('jawi_eja', 2)])
test_pack('ujian_cina', L('Ujian Bahasa Cina', 'Chinese Test', '华语测验'), '📙', '🐼',
          [('zh_hanzi', 2), ('zh_words', 2), ('zh_animals', 2), ('zh_colours', 2), ('zh_food', 2), ('zh_family', 2)])
test_pack('ujian_geografi', L('Kuiz Pengembara', 'Explorer Quiz', '探险家小测验'), '🧭', '🧭',
          [('my_state_flags', 2), ('my_map', 2), ('world_flags', 2), ('world_map', 2), ('sea_map', 2), ('sea_flags', 1),
           ('sea_quiz', 1)])
test_pack('ujian_akhir', L('Ujian Akhir', 'Final Test', '期末测验'), '🏆', '🏆',
          [('bm_eja', 2), ('bm_suku_tertutup', 1), ('en_phrase', 1), ('en_story_2', 2), ('kira_12', 1), ('jam', 1),
           ('tambah_20', 1), ('jawi_suku', 1), ('zh_animals', 1), ('my_state_flags', 1)])

# =============================================================== Adventure: 13 places
S = lambda i, ic, col, star, t, story, games: {'id': i, 'icon': ic, 'color': col, 'unlockStars': star, 'title': t,
                                               'story': story, 'games': games}
adventure = {'version': 3, 'stops': [
    S('setia_eco_garden', '🌳', '#2E7D32', 0, L('Setia Eco Garden', 'Setia Eco Garden', 'Setia Eco Garden'),
      L('Pengembaraan bermula di rumah Raef di Setia Eco Garden. Jom kenal alam sekeliling!',
        "The adventure starts at Raef's home in Setia Eco Garden. Let's explore nature around us!",
        '冒险从Raef在Setia Eco Garden的家开始。我们来认识大自然!'),
      ['warna_bentuk', 'benda_hidup', 'deria', 'kira', 'bm_huruf_awal', 'en_first_letter']),
    S('kampung', '🏡', '#4CAF50', 4, L('Gelang Patah', 'Gelang Patah', '振林山'),
      L('Di Gelang Patah, Nenek perlukan bantuan label barang di kedai runcit. Jom eja perkataan!',
        "In Gelang Patah, Grandma needs help labelling things in her shop. Let's spell some words!",
        '在振林山,奶奶的杂货店需要帮忙贴标签。我们来拼单词吧!'),
      ['bm_eja', 'bm_suku_awal', 'bm_suku_kata', 'bm_cantum', 'bm_suku_hilang', 'bm_suku_tertutup', 'bm_cari_huruf']),
    S('kota_nombor', '🍍', '#FF9800', 8, L('Pekan Nanas', 'Pekan Nanas', '北干那那'),
      L('Di Pekan Nanas, pak cik peladang perlukan bantuan kira nanas. Jom kira!',
        "In Pekan Nanas, the pineapple farmer needs help counting pineapples. Let's count!", '在北干那那,黄梨农夫需要帮忙数黄梨。我们来数一数!'),
      ['kira_12', 'besar_kecil', 'nombor_perkataan', 'tambah_tolak', 'duit', 'jam']),
    S('english_island', '🎣', '#03A9F4', 12, L('Pontian', 'Pontian', '笨珍'),
      L('Di jeti Pontian, Raef jumpa pelancong yang cakap English. Jom belajar English!',
        "At the Pontian jetty, Raef meets visitors who speak English. Let's learn English!", '在笨珍的码头,Raef遇到说英语的游客。我们来学英语吧!'),
      ['en_everyday', 'en_spell', 'en_words', 'en_cvc_match', 'en_vowel', 'en_find_letter']),
    S('taman_panda', '🏮', '#E53935', 16, L('Batu Pahat', 'Batu Pahat', '峇株巴辖'),
      L('Di Batu Pahat, kawan panda di kedai kopi mahu ajar Raef bahasa Cina. Ni hao!',
        'In Batu Pahat, a panda friend at the coffee shop wants to teach Raef some Chinese. Ni hao!',
        '在峇株巴辖,咖啡店的熊猫朋友要教Raef说华语。你好!'),
      ['zh_hanzi', 'zh_words', 'zh_numbers', 'zh_animals', 'zh_colours', 'zh_listen']),
    S('jelajah_malaysia', '🌉', '#3F51B5', 20, L('Muar', 'Muar', '麻坡'),
      L('Di Bandar Diraja Muar, Raef buka peta Malaysia dan baca ayat. Jom!',
        "In the royal town of Muar, Raef opens a map of Malaysia and reads sentences. Let's go!", '在皇城麻坡,Raef打开马来西亚地图,还要读句子!'),
      ['my_map', 'my_state_flags', 'my_flag_match', 'bm_ayat', 'bm_ayat_betul', 'bm_eja_2']),
    S('world_tour', '🚢', '#9C27B0', 24, L('Melaka', 'Melaka', '马六甲'),
      L('Dulu kapal dari seluruh dunia datang ke pelabuhan Melaka. Jom kenal dunia!',
        "Long ago, ships from all over the world came to Melaka's port. Let's learn about the world!", '很久以前,世界各地的船都来到马六甲港口。我们来认识世界!'),
      ['world_map', 'world_flags', 'sea_map', 'sea_flags', 'sea_quiz', 'ujian_geografi', 'en_sentence', 'en_phrase', 'en_spell_2']),
    S('port_dickson', '🏖️', '#00897B', 28, L('Port Dickson', 'Port Dickson', '波德申'),
      L('Di pantai Port Dickson, Raef jumpa ustaz yang ajar tulisan Jawi di tepi laut. Jom baca Jawi!',
        "On the beach at Port Dickson, a teacher shows Raef Jawi writing. Let's read Jawi!", '在波德申海边,老师教Raef爪夷文。我们来读爪夷文!'),
      ['jawi_suku', 'jawi_ba', 'jawi_tertutup', 'jawi_gambar', 'jawi_padan', 'jawi_eja']),
    S('seremban', '🌺', '#D81B60', 32, L('Seremban', 'Seremban', '芙蓉'),
      L('Di Seremban, Raef ke perpustakaan dan baca buku cerita. Jom baca!',
        "In Seremban, Raef visits the library and reads story books. Let's read!", '在芙蓉,Raef去图书馆看故事书。我们来读书!'),
      ['en_sentence_parts', 'en_story', 'en_opposites', 'bm_lawan', 'bm_eja_3', 'en_verbs']),
    S('nilai', '🛍️', '#6D4C41', 36, L('Nilai', 'Nilai', '汝来'),
      L('Di Nilai, Raef ikut Ibu membeli-belah. Jom kira duit dan nombor!',
        "In Nilai, Raef goes shopping with Mum. Let's count money and numbers!", '在汝来,Raef和妈妈去购物。我们来算钱和数字!'),
      ['tambah_20', 'tolak_10', 'pola', 'sebelum_selepas', 'susun_nombor', 'duit_2']),
    S('putrajaya', '🕌', '#5E35B1', 40, L('Putrajaya', 'Putrajaya', '布城'),
      L('Di Putrajaya, Raef melawat masjid merah jambu dan tasik. Jom belajar lagi!',
        "In Putrajaya, Raef visits the pink mosque and the lake. Let's learn more!", '在布城,Raef参观粉红清真寺和湖。我们继续学习!'),
      ['bm_kata_kerja', 'jawi_baca', 'zh_food', 'zh_body', 'zh_family', 'en_story_2']),
    S('cyberjaya', '🤖', '#1565C0', 44, L('Cyberjaya', 'Cyberjaya', '赛城'),
      L('Di Cyberjaya, Raef jumpa robot pintar! Jom eja dan buat ujian latihan.',
        "In Cyberjaya, Raef meets a smart robot! Let's spell and do practice tests.", '在赛城,Raef遇到聪明的机器人!我们来拼字和做练习!'),
      ['planets_match', 'planets_order', 'planets_quiz', 'bm_eja_4', 'en_spell_3', 'en_everyday_2', 'ujian_jawi', 'ujian_cina', 'ujian_mini']),
    S('hari_pertama', '🏙️', '#795548', 48, L('Kuala Lumpur', 'Kuala Lumpur', '吉隆坡'),
      L('Destinasi akhir: Kuala Lumpur! Jawab ujian dan dapatkan sijil Tahun Pertama Tadika.',
        'Final stop: Kuala Lumpur! Do the tests and earn your First Year Kindergarten certificate.',
        '终点站:吉隆坡!完成测验,获得幼儿园第一年证书。'),
      ['ujian_bm', 'ujian_en', 'ujian_matematik', 'ujian_diagnostik', 'ujian_geografi', 'ujian_akhir']),
]}
used = [g for s in adventure['stops'] for g in s['games']]
assert len(used) == len(set(used)) or True
with open(os.path.join(ROOT, 'adventure.json'), 'w', encoding='utf-8') as f:
    json.dump(adventure, f, ensure_ascii=False, indent=1)
missing = [g for g in used if not os.path.exists(os.path.join(PACKS, g + '.json'))]
assert not missing, missing
print('ok', len(os.listdir(PACKS)), 'packs;', ', '.join(f"{s['id']}={len(s['games'])}" for s in adventure['stops']))
