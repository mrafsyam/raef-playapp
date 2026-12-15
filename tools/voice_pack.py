"""Turn recorded wav clips into app assets.

  python3 tools/voice_pack.py <wav_dir>

For every line in tools/voice/lines.json whose <id>.wav exists in wav_dir:
slow to 75% (Raf's choice, pitch kept), trim silence at the ends, even out
loudness, encode Opus 20 kbps mono (keeps the APK under GitHub's 100 MB) -> assets/voice/<id>.ogg.
Then writes assets/voice/manifest.json ("lang|text" -> file) for every clip
present, so the app plays it instead of the phone voice.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

SPEED = 0.75
# Book phrase chunks (kind "chunk") are read slower: Raf's own reading for
# Raef (4) was about 55-60% of idayu's speed, with pauses between phrases.
CHUNK_SPEED = 0.58
src = sys.argv[1]
dst = 'assets/voice'
os.makedirs(dst, exist_ok=True)
lines = json.load(open('tools/voice/lines.json'))

def FILTER(speed, pad):
    return (
        'silenceremove=start_periods=1:start_threshold=-45dB,areverse,'
        'silenceremove=start_periods=1:start_threshold=-45dB,areverse,'
        f'atempo={speed},loudnorm=I=-16:TP=-1.5,apad=pad_dur={pad}'
    )


def encode(o):
    w = os.path.join(src, o['id'] + '.wav')
    out = os.path.join(dst, o['id'] + '.ogg')
    if not os.path.exists(w):
        return None
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(w):
        subprocess.run(
            ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', w, '-af',
             FILTER(CHUNK_SPEED, 0.05) if o.get('kind') == 'chunk' else FILTER(SPEED, 0.12),
             '-ar', '48000', '-ac', '1', '-c:a', 'libopus', '-application', 'voip', '-b:a', '20k', out],
            check=True,
        )
    return o


with ThreadPoolExecutor(8) as ex:
    done = [o for o in ex.map(encode, lines) if o]

# Clips of lines the app no longer speaks would only make the APK bigger.
keep = {o['id'] + '.ogg' for o in lines}
gone = [f for f in os.listdir(dst) if f.endswith('.ogg') and f not in keep]
for f in gone:
    os.remove(os.path.join(dst, f))
if gone:
    print(f'removed {len(gone)} clips no longer used')

manifest, chunks = {}, {}
for o in lines:
    f = o['id'] + '.ogg'
    if os.path.exists(os.path.join(dst, f)):
        (chunks if o.get('kind') == 'chunk' else manifest)[f"{o['lang']}|{o['text']}"] = f
json.dump(manifest, open(os.path.join(dst, 'manifest.json'), 'w'), ensure_ascii=False, indent=0, sort_keys=True)
# Book phrases, kept apart: the same word can be a whole line at 75% too.
json.dump(chunks, open(os.path.join(dst, 'chunks.json'), 'w'), ensure_ascii=False, indent=0, sort_keys=True)
size = sum(os.path.getsize(os.path.join(dst, f)) for f in list(manifest.values()) + list(chunks.values()))
print(f'{len(manifest) + len(chunks)}/{len(lines)} lines have clips ({len(chunks)} book phrases), {size / 1e6:.1f} MB')
