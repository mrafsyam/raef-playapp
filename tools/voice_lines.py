"""Collect every Malay and English line the app speaks.

Writes tools/voice/lines.json: [{id, lang, text, say}]
  text = the exact string the app speaks (after Sound._clean), used as the key
  say  = what the voice model reads (numbers written out as words)
and assets/voice/manifest.json is built later by tools/voice_pack.py from the
clips that exist. Run from the repo root: python3 tools/voice_lines.py
"""
import glob
import hashlib
import json
import os
import re

LANGS = ('ms', 'en')
lines = {l: set() for l in LANGS}


def clean(t):
    # Same as Sound._clean in lib/core/audio.dart.
    return re.sub(r'[_?]+', ' ', t).replace('=', ' ').strip()


def add(v, lang=None):
    """lang None = plain string spoken in the UI language (both)."""
    if v is None:
        return
    if isinstance(v, dict):
        if 'text' in v and not any(k in v for k in LANGS + ('zh',)):
            return add(v['text'], lang)
        for l in LANGS:
            if isinstance(v.get(l), str):
                t = clean(v[l])
                if t:
                    lines[l].add(t)
        return
    if isinstance(v, (int, float)):
        v = str(v)
    if not isinstance(v, str):
        return
    t = clean(v)
    if not t:
        return
    for l in ([lang] if lang in LANGS else ([] if lang else LANGS)):
        lines[l].add(t)


def text_of(v, l):
    if isinstance(v, dict):
        if 'text' in v and not any(k in v for k in LANGS + ('zh',)):
            return text_of(v['text'], l)
        return v.get(l) or ''
    return v if isinstance(v, str) else ''


# ---- game packs (mirrors lib/games/*) ----
for f in sorted(glob.glob('assets/content/packs/*.json')):
    p = json.load(open(f))
    cl = p.get('lang')
    for r in (p.get('regions') or {}).values():
        add(r, cl)
    for it in p.get('items', []):
        c = it.get('lang', cl)
        for k in ('say', 'readAloud', 'sayAfter'):
            add(it.get(k), c)
        for s in it.get('optionSay') or []:
            add(s, c)
        for o in it.get('options') or []:
            if isinstance(o, dict) and not (o.get('emoji') and o.get('text') is None):
                add(o.get('text'), c)
        for pair in it.get('pairs') or []:
            for o in pair:
                if isinstance(o, dict):
                    add(o.get('text'), c)
        for s in it.get('parts') or []:
            add(s.lower(), c)
        # instruction with {label}, spoken in the UI language
        ins = it.get('instruction', p.get('instruction'))
        lab = it.get('label')
        for l in LANGS:
            t = text_of(ins, l)
            if t:
                lines[l].add(clean(t.replace('{label}', text_of(lab, l))))

# ---- places, gifts ----
adv = json.load(open('assets/content/adventure.json'))
for s in adv['stops']:
    add(s.get('story'))
    add(s.get('title'))
for g in json.load(open('assets/content/gifts.json')).get('gifts', []):
    add(g.get('name'))
    add(g.get('info'))
    for l in LANGS:
        n = text_of(g.get('name'), l)
        if n:
            lines[l].add(clean(('Wah! ' if l == 'ms' else 'Wow! ') + n + '!'))
# Splash titles ("Jom Eja!"), said by Raef when a splash opens.
for sp in json.load(open('assets/content/splashes.json'))['splashes'].values():
    add(sp.get('title'))

# ---- UI strings (lib/core/strings.dart) and literals in screens ----
src = open('lib/core/strings.dart').read()
for m in re.finditer(r"'ms':\s*'((?:[^'\\]|\\.)*)'\s*,\s*'en':\s*(['\"])((?:(?!\2).)*)\2", src):
    for l, t in (('ms', m.group(1)), ('en', m.group(3))):
        t = t.replace("\\'", "'")
        if '{' not in t:
            lines[l].add(clean(t))
for f in glob.glob('lib/**/*.dart', recursive=True):
    for m in re.finditer(r"_t\(\s*lang,\s*'((?:[^'\\]|\\.)*)',\s*(['\"])((?:(?!\2).)*)\2", open(f).read()):
        for l, t in (('ms', m.group(1)), ('en', m.group(3))):
            if '$' not in t:
                lines[l].add(clean(t))

# ---- puzzles: Brain Teaser + Jom Tulis (mirrors lib/apps/brain_teaser, jom_tulis) ----
for f in sorted(glob.glob('assets/content/puzzles/*.json')):
    d = json.load(open(f))
    for lv in d.get('levels') or []:
        add(lv.get('name'))
    for k in ('puzzles', 'mazes'):
        for z in d.get(k) or []:
            add(z.get('title'))
            add(z.get('name'))
            add(z.get('say'))
            for it in z.get('items') or []:
                add({l: it.get(l) for l in LANGS})
            for w in z.get('words') or []:
                add(w.get('say'), z.get('lang'))
    for it in d.get('items') or []:
        add(it.get('say'), it.get('lang'))
        add(it.get('sayWord'), it.get('lang'))

# ---- Baca Buku books: titles, page text (read with an estimated word highlight), questions ----
for f in sorted(glob.glob('assets/content/books/*.json')):
    if f.endswith('index.json'):
        continue
    b = json.load(open(f))
    add(b.get('title'))
    for pg in b.get('pages') or []:
        # Pages cut into phrases are read phrase by phrase (below), so the whole
        # sentence needs no clip of its own (keeps the APK under 100 MiB).
        for l in LANGS:
            if not (pg.get('chunks') or {}).get(l):
                add(text_of(pg.get('text'), l), l)
    for q in b.get('questions') or []:
        add(q.get('instruction'))
        for o in q.get('optionSay') or []:
            add(o)
        for o in q.get('options') or []:
            if isinstance(o, dict):
                add(o.get('sub'))

# ---- praise words, templated UI lines with every value they can take, book word taps ----
pm = re.search(r"const praise = \{(.*?)\n\};", src, re.S).group(1)
for l in LANGS:
    m = re.search(r"'%s':\s*\[(.*?)\]" % l, pm)
    for t in re.findall(r"'((?:[^'\\]|\\.)*)'", m.group(1)):
        lines[l].add(clean(t))
TPL = {}
for m in re.finditer(r"'(\w+)':\s*\{\s*'ms':\s*'((?:[^'\\]|\\.)*)'\s*,\s*'en':\s*(['\"])((?:(?!\3).)*)\3", src):
    TPL[m.group(1)] = {'ms': m.group(2).replace("\\'", "'"), 'en': m.group(4).replace("\\'", "'")}
pack_titles = {l: set() for l in LANGS}
for f in glob.glob('assets/content/packs/*.json'):
    t = json.load(open(f)).get('title')
    for l in LANGS:
        if text_of(t, l):
            pack_titles[l].add(text_of(t, l))
for k, v in TPL.items():
    for l in LANGS:
        t = v[l]
        if '{' not in t:
            continue
        if '{game}' in t:
            vals = [{'game': g} for g in pack_titles[l]]
        elif '{n}' in t and '{m}' in t:
            vals = [{'n': str(n), 'm': str(m)} for n in range(1, 3) for m in range(1, 13)]
        elif k == 'locked':
            vals = [{'n': str(n)} for n in range(1, 41)]
        elif '{n}' in t:
            vals = [{'n': str(n)} for n in range(1, 13)]
        else:
            continue
        for a in vals:
            u = t
            for kk, vv in a.items():
                u = u.replace('{%s}' % kk, vv)
            lines[l].add(clean(u))
for st in adv['stops']:
    for l in LANGS:
        if text_of(st.get('title'), l):
            lines[l].add(clean(TPL['newPlace'][l] + ' ' + text_of(st.get('title'), l)))
for f in sorted(glob.glob('assets/content/books/*.json')):
    if f.endswith('index.json'):
        continue
    for pg in json.load(open(f)).get('pages') or []:
        for l in LANGS:
            for w in text_of(pg.get('text'), l).split():
                w = re.sub(r"[^\w'-]", '', w)
                if w and not w.isdigit():
                    lines[l].add(w)

# ---- numbers as words, for the voice only ----
MS_U = ['kosong', 'satu', 'dua', 'tiga', 'empat', 'lima', 'enam', 'tujuh', 'lapan', 'sembilan']
EN_U = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve',
        'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen']
EN_T = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety']


def ms_num(n):
    if n < 10:
        return MS_U[n]
    if n == 10:
        return 'sepuluh'
    if n == 11:
        return 'sebelas'
    if n < 20:
        return MS_U[n - 10] + ' belas'
    if n < 100:
        t, u = divmod(n, 10)
        return MS_U[t] + ' puluh' + (' ' + MS_U[u] if u else '')
    if n < 1000:
        h, r = divmod(n, 100)
        return ('seratus' if h == 1 else MS_U[h] + ' ratus') + (' ' + ms_num(r) if r else '')
    if n < 1000000:
        k, r = divmod(n, 1000)
        return ('seribu' if k == 1 else ms_num(k) + ' ribu') + (' ' + ms_num(r) if r else '')
    return str(n)


def en_num(n):
    if n < 20:
        return EN_U[n]
    if n < 100:
        t, u = divmod(n, 10)
        return EN_T[t] + ('-' + EN_U[u] if u else '')
    if n < 1000:
        h, r = divmod(n, 100)
        return EN_U[h] + ' hundred' + (' and ' + en_num(r) if r else '')
    if n < 1000000:
        k, r = divmod(n, 1000)
        return en_num(k) + ' thousand' + (' ' + en_num(r) if r else '')
    return str(n)


def speakable(t, l):
    t = re.sub(r'\bRaef\b', 'Ra-iif', t)  # Raf picked this spelling: "ra-eef", not "ra-f"
    # The app's name is said "Learn and play!", and every "&" is read out
    # (idayu skipped it: "Learn Play").
    t = re.sub(r'Learn\s*&\s*Play', 'Learn and play', t)  # English name in both languages
    t = re.sub(r'\s*&\s*', ' dan ' if l == 'ms' else ' and ', t)
    num = ms_num if l == 'ms' else en_num
    t = re.sub(r'RM\s?(\d+)', lambda m: num(int(m.group(1))) + ' ringgit', t)
    t = re.sub(r'\d+', lambda m: num(int(m.group(0))), t)
    t = t.replace('+', ' tambah ' if l == 'ms' else ' plus ').replace(' - ', ' tolak ' if l == 'ms' else ' minus ')
    return re.sub(r'\s+', ' ', t).strip()


def clip_id(l, t):
    return l + '_' + hashlib.sha1(f'{l}|{t}'.encode()).hexdigest()[:12]


# ---- Baca Buku phrase chunks: read slower (58%) with a pause between (tools/book_chunks.py) ----
chunk_lines = {l: set() for l in LANGS}
for f in sorted(glob.glob('assets/content/books/*.json')):
    if f.endswith('index.json'):
        continue
    for pg in json.load(open(f)).get('pages') or []:
        for l in LANGS:
            cs = (pg.get('chunks') or {}).get(l) or []
            for i, c in enumerate(cs):
                chunk_lines[l].add((c, i == len(cs) - 1))


def chunk_say(c, last, l):
    t = re.sub(r'["“”]', '', c).strip()
    # A phrase in the middle of a sentence ends with a comma so idayu keeps the
    # voice up instead of ending it like a full sentence.
    if not last and not re.search(r'[,.!?;:]$', t):
        t += ','
    return speakable(t, l)


out = []
for l in LANGS:
    for t in sorted(lines[l]):
        if not re.search(r'[A-Za-z0-9]', t):  # Jawi/Chinese-only text: leave to the phone voice
            continue
        out.append({'id': clip_id(l, t), 'lang': l, 'text': t, 'say': speakable(t, l)})
seen = set()
for l in LANGS:
    for c, last in sorted(chunk_lines[l]):
        say = chunk_say(c, last, l)
        key = (l, c, say)
        if key in seen:
            continue
        seen.add(key)
        h = hashlib.sha1(f'chunk|{l}|{c}|{say}'.encode()).hexdigest()[:12]
        out.append({'id': f'{l}c_{h}', 'lang': l, 'text': c, 'say': say, 'kind': 'chunk'})
os.makedirs('tools/voice', exist_ok=True)
json.dump(out, open('tools/voice/lines.json', 'w'), ensure_ascii=False, indent=0)
print({l: sum(1 for o in out if o['lang'] == l) for l in LANGS}, 'chunks', sum(1 for o in out if o.get('kind') == 'chunk'), 'chars', sum(len(o['say']) for o in out))
