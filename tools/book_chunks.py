"""Split a book sentence into the short phrases idayu reads with a pause between.

Raf read the sample sentences himself (2026-12-15): about one content word per
breath, with little words joined to the word after them ("di sini", "the
jungle") and "ini"/"itu" joined to the word before ("Malam ini"). Each chunk is
recorded on its own and the reader plays them with a short gap, so the voice
never gets cut mid-word.

chunks(text, lang) -> list of exact substrings of text, in order.
"""
import re

# Joined to the NEXT word.
LEAD = {
    'ms': {'di', 'ke', 'dari', 'dan', 'si', 'sang', 'yang', 'pada', 'untuk', 'dengan', 'para'},
    'en': {'a', 'an', 'the', 'to', 'of', 'in', 'on', 'at', 'by', 'and', 'for', 'with', 'my', 'his', 'her',
           'its', 'our', 'their', 'your'},
}
# Two-word names and compounds that are one thing ("air terjun" = waterfall).
COMPOUND = {
    'ms': {('air', 'terjun'), ('pasar', 'malam'), ('pasar', 'raya'), ('pasar', 'basah'), ('kereta', 'api'),
           ('kapal', 'terbang'), ('kereta', 'kabel'), ('ais', 'krim'), ('kolam', 'renang'), ('rumah', 'api'),
           ('taman', 'permainan'), ('buah', 'tangan'), ('kereta', 'sorong'), ('jalan', 'raya'), ('air', 'batu'),
           ('roti', 'canai'), ('nasi', 'lemak'), ('teh', 'tarik'), ('kuih', 'muih'), ('topi', 'keledar')},
    'en': {('ice', 'cream'), ('fire', 'truck'), ('night', 'market'), ('cable', 'car'), ('swimming', 'pool'),
           ('traffic', 'light'), ('teddy', 'bear')},
}
# Joined to the PREVIOUS word.
TAIL = {'ms': {'ini', 'itu', 'lah', 'pun'}, 'en': set()}


def _bare(w):
    return re.sub(r"[^\w'-]", '', w).lower()


def chunks(text, lang):
    words = [(m.start(), m.end()) for m in re.finditer(r'\S+', text)]
    groups = []  # list of [start, end] word index ranges
    pending = None  # start index of leading little words waiting for a host
    for i, (s, e) in enumerate(words):
        w = _bare(text[s:e])
        ends_clause = bool(re.search(r'[,.!?;:"”]$', text[s:e]))
        prev = _bare(text[words[i - 1][0]:words[i - 1][1]]) if i else ''
        prev_open = i and not re.search(r'[,.!?;:"”]$', text[words[i - 1][0]:words[i - 1][1]])
        cap = i > 1 and text[s:e][:1].isupper() and text[words[i - 1][0]:words[i - 1][1]][:1].isupper()
        if groups and pending is None and prev_open and groups[-1][1] == i - 1 and (
                (prev, w) in COMPOUND[lang] or (cap and w not in ('papa', 'mama'))):
            groups[-1][1] = i
            continue
        if w in TAIL[lang] and groups and pending is None:
            groups[-1][1] = i
            continue
        if w in LEAD[lang] and not ends_clause and i < len(words) - 1:
            if pending is None:
                pending = i
            continue
        groups.append([pending if pending is not None else i, i])
        pending = None
    if pending is not None:
        groups.append([pending, len(words) - 1])
    return [text[words[a][0]:words[b][1]] for a, b in groups]


if __name__ == '__main__':
    for t, l in [('Ada air terjun di sini.', 'ms'), ('Airnya sejuk dan jernih!', 'ms'), ('Jalannya bengkang-bengkok.', 'ms'),
                 ('Malam ini ada pasar malam!', 'ms'), ('Dia peluk Papa erat-erat.', 'ms'),
                 ("Let's go into the jungle!", 'en'), ("Now it is Raef's turn!", 'en'), ('Papa lights a campfire.', 'en'),
                 ('It glides above the trees.', 'en'), ('A light rain falls.', 'en'), ('"Bye-bye, jumpa lagi!"', 'ms'),
                 ('"Jom naik, Raef!" kata Papa.', 'ms')]:
        print(' | '.join(chunks(t, l)))
