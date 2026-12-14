"""Background music for the app: the original music-box loop plus 5 more tracks.

All tracks are synthesised here from scratch (no samples, no copyrighted music),
so they are free to ship. Each file plays its tune twice and then rings out, and
the app moves on to another track when one ends (lib/core/audio.dart).

    python tools/music.py assets/sounds

Writes music.ogg, music2.ogg .. music6.ogg (Opus, mono, small enough for the APK).
Needs numpy and ffmpeg.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/sounds'
rng = np.random.default_rng(11)


def N(m):
    return 440 * 2 ** ((m - 69) / 12)


def adsr(n, a=0.005, r=0.3, hold=None):
    t = np.arange(n) / SR
    e = np.minimum(1, t / a) * np.exp(-t / r)
    if hold is not None:  # sustained note: release after `hold` seconds
        e = np.minimum(1, t / a) * np.where(t < hold, 1, np.exp(-(t - hold) / r))
    return e


# ---------- instruments ----------
def musicbox(f, d):
    n = int(SR * 1.2); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) + .15*np.sin(4*np.pi*f*t) + .05*np.sin(6*np.pi*f*t)
    return s * adsr(n, r=.5) * .35


def softbass(f, d):
    n = int(SR * 1.6); t = np.arange(n) / SR
    return (np.sin(2*np.pi*f*t) + .3*np.sin(4*np.pi*f*t)) * adsr(n, r=.8) * .25


def marimba(f, d):
    n = int(SR * .9); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) + .35*np.sin(2*np.pi*f*4*t)*np.exp(-t/.03)
    return s * adsr(n, .002, .28) * .45


def pluck(f, d, bright=.5, decay=.996):
    """Karplus-Strong string (ukulele / pizzicato)."""
    n = int(SR * max(d, .2) + SR * .6)
    p = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p)
    buf = np.convolve(buf, np.ones(3) / 3, 'same') * bright + buf * (1 - bright)
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = decay * .5 * (v + buf[(i + 1) % p])
    return out * adsr(n, .002, 1.5) * .35


def whistle(f, d):
    n = int(SR * (d + .25)); t = np.arange(n) / SR
    vib = 1 + .006*np.sin(2*np.pi*5.2*t) * np.minimum(1, t/.3)
    ph = 2*np.pi*np.cumsum(f*vib)/SR
    s = np.sin(ph) + .12*np.sin(2*ph)
    return s * adsr(n, .06, .12, hold=d*.9) * .22


def flute(f, d):  # short, breathy, staccato
    n = int(SR * (d + .15)); t = np.arange(n) / SR
    vib = 1 + .004*np.sin(2*np.pi*5.5*t)
    ph = 2*np.pi*np.cumsum(f*vib)/SR
    s = np.sin(ph) + .25*np.sin(2*ph) + .08*np.sin(3*ph)
    br = rng.standard_normal(n) * .04 * np.exp(-t/.05)
    return (s + br) * adsr(n, .025, .07, hold=d*.6) * .28


def celesta(f, d):
    n = int(SR * 2.0); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) + .3*np.sin(2*np.pi*f*2.01*t)*np.exp(-t/.4) + .1*np.sin(2*np.pi*f*3.98*t)*np.exp(-t/.15)
    return s * adsr(n, .003, .7) * .3


def pad(freqs, d):
    n = int(SR * (d + .8)); t = np.arange(n) / SR
    s = sum(np.sin(2*np.pi*f*k*t) for f in freqs for k in (0.997, 1.003)) / (2*len(freqs))
    e = np.minimum(1, t/.5) * np.where(t < d, 1, np.exp(-(t-d)/.4))
    return s * e * .18


def metal(f, d, r=.9):  # saron / bonang: slightly inharmonic, gently beating
    n = int(SR * 2.2); t = np.arange(n) / SR
    s = (np.sin(2*np.pi*f*t) + .5*np.sin(2*np.pi*f*1.004*t) + .35*np.sin(2*np.pi*f*2.76*t)*np.exp(-t/.25)
         + .12*np.sin(2*np.pi*f*5.4*t)*np.exp(-t/.08))
    return s * adsr(n, .002, r) * .25


def gong(f, d):
    n = int(SR * 4); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) + .8*np.sin(2*np.pi*f*1.012*t) + .3*np.sin(2*np.pi*f*2.0*t)*np.exp(-t/.6)
    return s * adsr(n, .01, 1.8) * .35


def drum(f, d):  # soft kendang-like thump
    n = int(SR * .35); t = np.arange(n) / SR
    fr = f * (1 + .6*np.exp(-t/.03))
    return np.sin(2*np.pi*np.cumsum(fr)/SR) * adsr(n, .002, .09) * .45


def shaker(f, d):
    n = int(SR * .08); t = np.arange(n) / SR
    s = np.diff(rng.standard_normal(n + 1))
    return s * np.minimum(1, t/.01) * np.exp(-t/.025) * .05


def wood(f, d):
    n = int(SR * .1); t = np.arange(n) / SR
    return (np.sin(2*np.pi*f*t) + .5*np.sin(2*np.pi*f*2.3*t)) * np.exp(-t/.018) * .12


# ---------- rendering ----------
def seq(notes, beat, inst, start=0.0):
    """notes: [(midi or None, beats)], returns [(time, signal)]."""
    parts, t = [], start
    for m, b in notes:
        if m is not None:
            parts.append((t, inst(N(m), b * beat)))
        t += b * beat
    return parts


def mix(parts, total):
    buf = np.zeros(int(SR * total))
    for start, sig in parts:
        i = int(SR * start)
        if i >= len(buf):
            continue
        k = min(len(sig), len(buf) - i)
        buf[i:i + k] += sig[:k]
    return buf


def reverb(x, wet=.18, length=1.6):
    n = int(SR * length); t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / (length / 5))
    ir = np.convolve(ir, np.ones(8) / 8, 'same')  # darker tail
    ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
    return x + wet * y


def render(make, length_beats, beat, reps=2, end=None):
    """Play the tune `reps` times, then an optional closing hit, then ring out."""
    loop = length_beats * beat
    parts = []
    for r in range(reps):
        parts += [(t + r * loop, s) for t, s in make()]
    if end:
        parts += [(t + reps * loop, s) for t, s in end()]
    total = reps * loop + 3.5
    buf = reverb(mix(parts, total))
    fade = int(SR * 1.5)
    buf[-fade:] *= np.linspace(1, 0, fade) ** 2
    return buf


def save(name, buf, ref_rms):
    buf = buf * (ref_rms / np.sqrt(np.mean(buf ** 2)))
    buf = np.tanh(buf * 1.1) / 1.1  # gentle limiter so loud notes never clip
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, 'x.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((buf * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libopus', '-b:a', '32k',
                        '-application', 'audio', os.path.join(OUT, name)], check=True)
    print(name, f'{len(buf)/SR:.0f}s', os.path.getsize(os.path.join(OUT, name)) // 1024, 'KB')


def bars(chords, per_bar, beat, fn):
    out = []
    for i, c in enumerate(chords):
        out += fn(i * per_bar * beat, c)
    return out


# ---------- 1. the original music-box loop (unchanged tune) ----------
def track_musicbox():
    beat = .6
    mel = [72,76,79,76,74,77,81,79,72,76,79,84,83,79,76,74, 72,76,79,76,77,81,79,77,76,74,72,74,76,72,67,72]
    bass = [48,48,53,53,48,48,55,55, 48,48,53,53,55,55,48,48]
    def make():
        return seq([(m, 1) for m in mel], beat, musicbox) + seq([(m, 2) for m in bass], beat, softbass)
    end = lambda: seq([(72, 2)], beat, musicbox) + seq([(48, 2)], beat, softbass)
    return render(make, len(mel), beat, reps=3, end=end)


# ---------- 2. "Pagi di Taman": bouncy marimba, C major ----------
def track_marimba():
    beat = 60 / 112
    C, Am, F, G, Em = (48, 52, 55), (45, 52, 57), (41, 48, 53), (43, 50, 55), (40, 47, 52)
    prog = [C, Am, F, G, C, Am, F, G, F, G, Em, Am, F, G, C, C]
    mel = [76,1,79,1,76,1,72,1, 81,1,79,1,76,2, 77,1,81,1,84,1,81,1, 79,2,74,1,71,1,
           76,1,79,1,76,1,72,1, 81,1,84,1,81,1,76,1, 77,1,76,1,74,1,72,1, 71,1,74,1,79,2,
           72,1,77,1,81,1,77,1, 74,1,79,1,83,1,79,1, 76,1,79,1,83,1,79,1, 81,3,79,1,
           77,1,81,1,84,1,81,1, 79,1,77,1,76,1,74,1, 72,1,76,1,79,1,84,1, 79,1,76,1,72,2]
    mel = list(zip(mel[::2], mel[1::2]))
    def chordfn(t0, c):
        r, th, fi = c
        p = [(t0, softbass(N(r), 1)), (t0 + 2*beat, softbass(N(fi), 1))]
        for b in (1, 3):  # off-beat chord "tok" on 2 and 4
            for m in (r + 24, th + 24, fi + 24):
                p.append((t0 + b*beat, marimba(N(m), .5) * .35))
        p += [(t0 + k*beat/2, shaker(0, 0)) for k in range(8)]
        return p
    make = lambda: seq(mel, beat, marimba) + bars(prog, 4, beat, chordfn)
    end = lambda: seq([(72, 2)], beat, marimba) + [(0, softbass(N(36), 2))]
    return render(make, 64, beat, end=end)


# ---------- 3. "Jalan-jalan": ukulele strum + whistle, G major ----------
def track_ukulele():
    beat = 60 / 92
    chords = {'G': (62, 67, 71, 74), 'D': (62, 66, 69, 74), 'Em': (64, 67, 71, 76), 'C': (64, 67, 72, 76)}
    prog = ['G', 'D', 'Em', 'C'] * 4
    mel = [74,2,71,1,74,1, 78,2,76,1,74,1, 71,3,67,1, 69,2,71,1,72,1,
           74,2,79,1,78,1, 76,2,74,1,69,1, 71,1,74,1,76,1,71,1, 72,1,71,1,69,2,
           79,3,78,1, 76,2,74,2, 76,1,79,1,78,1,76,1, 74,4,
           71,1,74,1,79,1,74,1, 78,1,76,1,74,2, 71,1,69,1,67,1,71,1, 72,2,69,2]
    mel = list(zip(mel[::2], mel[1::2]))
    pattern = [(0, 1, 1), (1, 1, .8), (1.5, -1, .5), (2.5, -1, .5), (3, 1, .8), (3.5, -1, .5)]  # D D U U D U
    def chordfn(t0, name):
        notes = chords[name]; p = []
        for b, direction, vol in pattern:
            order = notes if direction > 0 else notes[::-1]
            for k, m in enumerate(order):
                p.append((t0 + b*beat + k*.012, pluck(N(m), .5, bright=.6, decay=.994) * vol * .5))
        root = {'G': 43, 'D': 38, 'Em': 40, 'C': 36}[name]
        p.append((t0, softbass(N(root), 2) * .8)); p.append((t0 + 2*beat, softbass(N(root + 7), 2) * .6))
        return p
    make = lambda: seq(mel, beat, whistle) + bars(prog, 4, beat, chordfn)
    end = lambda: chordfn(0, 'G')[:4] + [(0, whistle(N(79), 1.5 * beat))]
    return render(make, 64, beat, end=end)


# ---------- 4. "Bintang Kecil Malam": gentle celesta waltz, F major ----------
def track_lullaby():
    beat = 60 / 76
    F, Cc, Dm, Bb = (53, 57, 60), (48, 55, 64), (50, 57, 62), (46, 53, 62)
    prog = [F, Cc, Dm, Bb, F, Cc, Bb, Cc, Dm, Bb, F, Cc, Bb, Cc, F, F]
    mel = [77,2,81,1, 79,2,76,1, 77,2,74,1, 74,3,
           77,1,81,1,84,1, 84,2,79,1, 82,1,81,1,79,1, 79,3,
           81,1,79,1,77,1, 74,2,77,1, 81,1,84,1,81,1, 79,3,
           77,1,74,1,77,1, 79,1,76,1,79,1, 77,3, 72,1,74,1,76,1]
    mel = list(zip(mel[::2], mel[1::2]))
    def chordfn(t0, c):
        p = [(t0, softbass(N(c[0] - 12), 3))]
        p.append((t0, pad([N(m + 12) for m in c], 3 * beat)))
        p += [(t0 + b*beat, celesta(N(m + 24), 1) * .25) for b, m in ((1, c[1]), (2, c[2]))]
        return p
    make = lambda: seq(mel, beat, celesta) + bars(prog, 3, beat, chordfn)
    end = lambda: [(0, celesta(N(77), 3))] + chordfn(0, F)[:2]
    return render(make, 48, beat, end=end)


# ---------- 5. "Kembara": playful flute + pizzicato, D major ----------
def track_flute():
    beat = 60 / 124
    D, G, A, Bm = 38, 43, 45, 47
    prog = [D, G, A, D, D, G, A, D, Bm, G, A, A, Bm, G, A, D]
    mel = [74,.5,78,.5,81,1,78,.5,74,.5,81,1,  83,.5,81,.5,79,1,78,.5,76,.5,74,1,
           76,.5,78,.5,79,.5,81,.5,85,1,81,1,  86,1.5,81,.5,74,2,
           74,.5,78,.5,81,1,78,.5,74,.5,81,1,  83,1,86,1,83,.5,81,.5,79,1,
           81,.5,79,.5,78,.5,76,.5,73,1,76,1,  74,2,None,2,
           78,1,83,1,86,1,83,1,  81,.5,83,.5,79,1,74,2,
           76,1,79,1,81,1,85,1,  88,2,85,1,81,1,
           83,.5,81,.5,78,1,83,.5,81,.5,78,1,  79,.5,81,.5,83,1,86,2,
           85,.5,83,.5,81,.5,79,.5,76,1,73,1,  74,2,None,2]
    mel = list(zip(mel[::2], mel[1::2]))
    minor = {Bm}
    def chordfn(t0, r):
        third = 3 if r in minor else 4
        walk = [r, r + 7, r + 12, r + 7] if r != A else [r, r + third, r + 7, r + 4 + 7]
        p = [(t0 + k*beat, pluck(N(m), .3, bright=.8, decay=.99) * .9) for k, m in enumerate(walk)]
        p += [(t0 + k*beat + beat/2, wood(1400 if k % 2 else 1000, 0)) for k in range(4)]
        return p
    make = lambda: seq(mel, beat, flute) + bars(prog, 4, beat, chordfn)
    end = lambda: [(0, flute(N(86), 1.5 * beat)), (0, pluck(N(38), .5, .8, .99))]
    return render(make, 64, beat, end=end)


# ---------- 6. "Gamelan Kecil": calm Malay gamelan feel, pentatonic ----------
def track_gamelan():
    beat = 60 / 84
    A = [76,74,72,74, 76,79,76,74, 72,69,67,69, 72,74,72,69]
    B = [79,81,79,76, 74,76,74,72, 69,72,74,76, 74,72,69,72]
    bal = A + B + A + B
    def make():
        p = seq([(m - 12, 1) for m in bal], beat, metal)               # saron: main tune
        for i, m in enumerate(bal):                                     # peking: doubles in eighths
            p += [(i*beat, metal(N(m + 12), .5) * .35), (i*beat + beat/2, metal(N(m + 12), .5) * .25)]
        for i in range(0, len(bal), 4):                                 # kenong every 4 beats
            p.append(((i + 3) * beat, metal(N(bal[i + 3] - 24), 1, r=1.4) * .9))
        for i in range(0, len(bal), 16):                                # gong at the end of each cycle
            p.append(((i + 15) * beat, gong(N(36), 0)))
        for i in range(len(bal)):                                       # soft kendang
            if i % 2 == 0:
                p.append((i*beat, drum(110, 0) * .6))
            if i % 4 == 3:
                p += [(i*beat + beat/2, drum(160, 0) * .4)]
        return p
    end = lambda: [(0, gong(N(36), 0)), (0, metal(N(60), 1, r=1.5))]
    return render(make, len(bal), beat, reps=2, end=end)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    ref = .19  # loudness (RMS) of every track, same as the old music.wav (0.20)
    tracks = [('music.ogg', track_musicbox), ('music2.ogg', track_marimba), ('music3.ogg', track_ukulele),
              ('music4.ogg', track_lullaby), ('music5.ogg', track_flute), ('music6.ogg', track_gamelan)]
    only = sys.argv[2:]
    for name, fn in tracks:
        if not only or name in only:
            save(name, fn(), ref)
