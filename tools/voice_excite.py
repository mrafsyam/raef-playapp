"""Give idayu's clips more expression (Raf found the voice monotone, 2026-12-15).

Short titles ("Learn and play!", "Jom Main!") climb and ring out at the end
("Learn and playyy!"); other lines get a livelier pitch swing, questions and
exclamations rise at the end, book phrases in the middle of a sentence lift
a little so the reading flows.

  python3 tools/voice_excite.py in.wav out.wav "the say text" [chunk]

Uses the WORLD vocoder (pip install pyworld soundfile): the voice and its
timbre stay idayu's, only the pitch curve and the last word's length change.
style_for() picks the settings from the text; voice_pack.py calls it for
every clip before slowing it to 75%.
"""
import sys

import numpy as np
import pyworld as pw
import soundfile as sf

FP = 5.0  # ms per WORLD frame
# Bump when the settings below change: voice_pack.py then re-encodes every clip.
FX_VERSION = '1'


def excite(x, sr, lift=4.0, spread=1.35, up=1.0, stretch=1.3, tail=0.35):
    x = x.astype(np.float64)
    if x.ndim > 1:
        x = x.mean(axis=1)
    f0, t = pw.harvest(x, sr, frame_period=FP)
    sp = pw.cheaptrick(x, f0, t, sr)
    ap = pw.d4c(x, f0, t, sr)
    vi = np.where(f0 > 0)[0]
    if len(vi) < 10:
        return x
    first, last = vi[0], vi[-1]
    st = np.zeros_like(f0)
    st[vi] = 12 * np.log2(f0[vi] / np.median(f0[vi]))
    # 1) more swing around the voice's own middle, a bit brighter overall
    st = st * spread + up
    # 2) the last part climbs instead of falling: ease-in ramp to +lift
    n = len(f0)
    start = int(first + (1 - tail) * (last - first))
    ramp = np.zeros(n)
    k = np.arange(start, n)
    p = np.clip((k - start) / max(1, last - start), 0, 1)
    ramp[start:] = lift * p ** 1.6
    # a falling end in the original (statement voice) is flattened first
    end_med = np.median(st[vi[vi >= start]]) if np.any(vi >= start) else 0
    if end_med < 0 and lift > 0:
        ramp[start:] += -end_med * np.clip(p * 2, 0, 1)
    st = np.clip(st + ramp, -10, 9)  # no squeaky peaks
    med = np.median(f0[vi])
    nf0 = np.where(f0 > 0, med * 2 ** (st / 12), 0)
    # 3) stretch the last word so it rings out ("playyy")
    if stretch > 1:
        head = np.arange(0, start, dtype=float)
        tailn = int((n - start) * stretch)
        tailidx = start + np.arange(tailn) / stretch
        idx = np.concatenate([head, tailidx])
        i0 = np.floor(idx).astype(int).clip(0, n - 1)
        i1 = (i0 + 1).clip(0, n - 1)
        w = (idx - i0)[:, None]
        sp = sp[i0] * (1 - w) + sp[i1] * w
        ap = ap[i0] * (1 - w) + ap[i1] * w
        a, b = nf0[i0], nf0[i1]
        nf0 = np.where((a > 0) & (b > 0), a * (1 - w[:, 0]) + b * w[:, 0], np.where(w[:, 0] < 0.5, a, b))
    y = pw.synthesize(np.ascontiguousarray(nf0), np.ascontiguousarray(sp), np.ascontiguousarray(ap), sr, FP)
    peak = np.abs(y).max()
    return y / peak * min(0.95, np.abs(x).max() * 1.05) if peak > 0 else y


def style_for(say, chunk=False):
    """excite() settings for a line, from its punctuation and length."""
    t = say.strip().strip('"\u201c\u201d')
    words = len(t.split())
    end = t[-1:] if t else ''
    if chunk:
        if end == ',':  # mid-sentence phrase: keep the voice up, the story goes on
            return dict(spread=1.3, up=0.5, lift=1.5, stretch=1.0, tail=0.4)
        if end == '?':
            return dict(spread=1.35, up=0.5, lift=3.5, stretch=1.1, tail=0.4)
        if end == '!':
            return dict(spread=1.4, up=1.0, lift=3.0, stretch=1.15, tail=0.4)
        return dict(spread=1.3, up=0.5, lift=0, stretch=1.0, tail=0.3)
    if end == '?':
        return dict(spread=1.35, up=0.5, lift=3.5, stretch=1.1, tail=0.3)
    if end == '!' and words <= 4:  # titles and cheers: "Learn and playyy!"
        return dict(spread=1.4, up=1.0, lift=4.5, stretch=1.3, tail=0.35)
    if end == '!':
        return dict(spread=1.35, up=0.8, lift=3.0, stretch=1.1, tail=0.25)
    if words == 1:
        return dict(spread=1.2, up=0.5, lift=1.0, stretch=1.0, tail=0.4)
    return dict(spread=1.3, up=0.5, lift=0, stretch=1.0, tail=0.3)


if __name__ == '__main__':
    x, sr = sf.read(sys.argv[1])
    st = style_for(sys.argv[3], len(sys.argv) > 4 and sys.argv[4] == 'chunk')
    sf.write(sys.argv[2], excite(x, sr, **st), sr)
