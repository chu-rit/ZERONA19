# -*- coding: utf-8 -*-
# 신규 초상화 13~22 발열/땀 변형 — 원본 gen_fever2.py 레시피 그대로 (denoise 0.45, cfg 3.0, 안티-좀비 negative)
import json, time, urllib.request, uuid, os, sys, io, glob

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
from gen_comfy import upload_image, queue, wait_done
MALE = [
    (13, "Korean man in his 20s, curly brown hair, freckles, green parka", [18, 28]),
    (14, "Korean man in his 60s, white stubble beard, flat cap, wool coat", [58, 68]),
    (15, "Korean man in his 30s, shaved head, gray zip-up hoodie", [28, 38]),
    (16, "Korean man in his 40s, black-rimmed glasses, short beard, quilted jacket", [38, 48]),
    (17, "young Korean man in his 20s, dyed light brown hair, black leather jacket", [18, 28]),
    (18, "Korean man in his 50s, thinning gray hair combed back, navy blazer, tired face", [45, 58]),
    (19, "Korean man in his 30s, athletic short hair, red track jacket", [28, 38]),
    (20, "Korean man in his 20s, round soft face, permed hair, beige duffle coat", [18, 28]),
    (21, "Korean man in his 40s, graying buzz cut, black padded jacket", [38, 48]),
    (22, "elderly Korean man in his 60s, full white hair, thick eyebrows, dark vest over shirt", [58, 68]),
]
FEMALE = [
    (13, "young Korean woman in her 20s, twin braids, denim overalls over striped shirt", [18, 28]),
    (14, "Korean woman in her 50s, elegant gray-streaked bob, dark blouse", [45, 58]),
    (15, "Korean woman in her 30s, curly shoulder-length hair, red knit sweater", [28, 38]),
    (16, "Korean woman in her 20s, very short cropped hair, black leather jacket", [18, 28]),
    (17, "Korean woman in her 40s, long wavy hair, cream cardigan over blouse", [38, 48]),
    (18, "elderly Korean woman in her late 60s, short white hair, thick quilted coat", [58, 68]),
    (19, "Korean woman in her 30s, straight bangs long hair, cream knit sweater", [28, 38]),
    (20, "young Korean woman in her 20s, messy short wolf cut, oversized gray hoodie", [18, 28]),
    (21, "Korean woman in her 50s, low pinned bun, navy work uniform shirt", [45, 58]),
    (22, "Korean woman in her 30s, thin glasses, low ponytail, light blue shirt", [28, 38]),
]

DENOISE = 0.45
CFG = 3.0
OUT = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
SRC = r"C:\Work\ZERONA19\godot\assets\portraits"

FEVER = ("noticeable mild fever symptoms, clearly visible warm blush on both cheeks, "
         "fine sweat droplets on forehead and temples, distinctly warmer reddish skin tone, "
         "slight tiredness around the eyes, looks like a person with elevated body temperature, calm expression")

SWEAT = ("visible fine sweat droplets on forehead temples and cheeks, damp skin sheen, "
         "slightly damp hair strands at the hairline, looks like a person sweating from heat or anxiety, calm expression")

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, painterly pixel art, "
         "bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway at night, muted colors, "
         "exact same face, exact same pose, exact same outfit, exact same background, ")
NEG = ("blurry, photograph, watermark, text, severely ill, high fever agony, heavily sweating, dripping sweat, "
       "painful expression, distorted face, bright red face, clown makeup, bloodshot eyes, changed hairstyle, "
       "changed outfit, changed pose, medical equipment, different person")

def wf_edit(ui, text, seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "10": {"class_type": "LoadImage", "inputs": {"image": ui}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["11", 0],
            "seed": seed, "steps": 6, "cfg": CFG, "sampler_name": "euler", "scheduler": "simple", "denoise": DENOISE}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

jobs = []
for gender, descs, gp in [("male", MALE, "m"), ("female", FEMALE, "f")]:
    for idx, desc, _age in descs:
        base = os.path.join(SRC, "portrait-%s-%d.png" % (gender, idx))
        if not os.path.exists(base):
            print("MISSING", base, flush=True)
            continue
        for vp, vtext in [("fv", FEVER), ("sw", SWEAT)]:
            prefix = "%s2-%s%d" % (vp, gp, idx)
            jobs.append((prefix, base, STYLE.format(desc=desc) + vtext))

print("total jobs:", len(jobs), flush=True)
todo = [j for j in jobs if not glob.glob(os.path.join(OUT, j[0] + "_*.png"))]
print("remaining:", len(todo), flush=True)

BATCH = 8
done_n = 0
for off in range(0, len(todo), BATCH):
    batch = todo[off:off + BATCH]
    for prefix, base, text in batch:
        ui = upload_image(base)
        queue(wf_edit(ui, text, hash(prefix) % 99999, prefix))
    deadline = time.time() + 900
    pending = set(p for p, _, _ in batch)
    while pending and time.time() < deadline:
        time.sleep(6)
        for prefix in list(pending):
            if glob.glob(os.path.join(OUT, prefix + "_*.png")):
                pending.discard(prefix)
    done_n += len(batch) - len(pending)
    print("progress: %d/%d, stuck: %s" % (done_n, len(todo), sorted(pending)), flush=True)

# 결과 복사
import shutil
copied = 0
for prefix, base, text in jobs:
    gender = 'male' if '-m' in prefix else 'female'
    idx = int(prefix.split('-')[1][1:])
    vname = 'fever' if prefix.startswith('fv') else 'sweat'
    srcs = sorted(glob.glob(os.path.join(OUT, prefix + "_*.png")))
    if srcs:
        dst = os.path.join(SRC, "portrait-%s-%d-%s.png" % (gender, idx, vname))
        shutil.copy(srcs[-1], dst)
        copied += 1
print("copied:", copied, flush=True)
print("ALL DONE", flush=True)
