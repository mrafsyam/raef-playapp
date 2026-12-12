"""Record tools/voice/lines.json with Mesolitica Malaysian-TTS (speaker idayu).

Runs on a PC (CPU is fine, a GPU is much faster). Resumable: clips already in
OUT are skipped. Lines are batched by length so the CPU does several at once.

  python voice_gen.py lines.json out_dir [batch]
Needs: torch, transformers, soundfile, huggingface_hub, distilcodec
(pip install git+https://github.com/mesolitica/DistilCodec; on a CPU-only PC
patch distil_codec.py to use torch.device('cpu') instead of cuda).
"""
import json
import os
import re
import sys
import time

import soundfile as sf
import torch
from distilcodec import DistilCodec
from huggingface_hub import hf_hub_download
from transformers import AutoModelForCausalLM, AutoTokenizer

SPEAKER = 'idayu'
lines_path, out = sys.argv[1], sys.argv[2]
B = int(sys.argv[3]) if len(sys.argv) > 3 else 6
os.makedirs(out, exist_ok=True)
torch.set_num_threads(os.cpu_count())
dev = 'cuda' if torch.cuda.is_available() else 'cpu'

codec = DistilCodec.from_pretrained(
    config_path=hf_hub_download('IDEA-Emdoor/DistilCodec-v1.0', 'model_config.json'),
    model_path=hf_hub_download('IDEA-Emdoor/DistilCodec-v1.0', 'g_00204000'),
    use_generator=True,
    is_debug=False,
).eval()
name = 'mesolitica/Malaysian-TTS-1.7B-v1'
tok = AutoTokenizer.from_pretrained(name)
tok.padding_side = 'left'
if tok.pad_token is None:
    tok.pad_token = '<|endoftext|>'
model = AutoModelForCausalLM.from_pretrained(name, dtype=torch.float32 if dev == 'cpu' else torch.bfloat16).to(dev).eval()

todo = [o for o in json.load(open(lines_path, encoding='utf-8')) if not os.path.exists(os.path.join(out, o['id'] + '.wav'))]
todo.sort(key=lambda o: len(o['say']))
print(len(todo), 'to record', flush=True)
done = 0
t_start = time.time()
for i in range(0, len(todo), B):
    batch = todo[i:i + B]
    prompts = [f"<|im_start|>{SPEAKER}: {o['say']}<|speech_start|>" for o in batch]
    longest = max(len(o['say']) for o in batch)
    inp = tok(prompts, return_tensors='pt', add_special_tokens=False, padding=True).to(dev)
    t0 = time.time()
    with torch.no_grad():
        gen = model.generate(
            **inp,
            max_new_tokens=min(1100, 140 + 14 * longest),
            temperature=0.7,
            do_sample=True,
            repetition_penalty=1.1,
            pad_token_id=tok.pad_token_id,
        )
    for o, g in zip(batch, gen):
        sp = tok.decode(g[inp['input_ids'].shape[1]:])
        sp = sp.split('<|endoftext|>')[0].split('<|im_end|>')[0]
        ids = list(map(int, re.findall(r'speech_(\d+)', sp)))
        if not ids:
            print('EMPTY', o['id'], o['say'], flush=True)
            continue
        y = codec.decode_from_codes(ids, minus_token_offset=False)
        sf.write(os.path.join(out, o['id'] + '.wav'), y[0, 0].cpu().numpy(), 24000)
        done += 1
    el = time.time() - t_start
    print(f'{done}/{len(todo)} batch {round(time.time() - t0)}s, avg {el / done:.1f}s/clip', flush=True)
print('DONE', flush=True)
