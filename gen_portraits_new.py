# -*- coding: utf-8 -*-
# 신규 베이스 초상화 20장 (남 13~22, 여 13~22) — 기존 12종과 겹치지 않는 외모
import json, urllib.request, time, uuid, os, random, io, sys
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, anime-inspired face, expressive eyes, "
         "delicate facial features, detailed layered hair, soft cinematic lighting, rich shading, subtle pixel texture, "
         "painterly pixel art, bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway "
         "at night, muted colors, healthy normal skin, {pose}")
NEG = ("blurry, photograph, watermark, text, logo, chibi, face paint, markings, scars, name tag, badge, patch, "
       "insignia, letters, emblem, id photo, passport photo, sweat, sweatdrops, sweating, pale skin, sick, ill, "
       "feverish, flushed face, rash, spots, nosebleed, blood, trembling")

NEUTRAL_POSES = [
    "calm neutral expression, looking straight ahead",
    "relaxed face, composed steady gaze",
    "quiet neutral expression, shoulders relaxed",
    "attentive neutral look, head slightly tilted",
    "composed neutral gaze, three-quarter view",
    "calm attentive face, natural relaxed posture",
]

# (인덱스, 설명, 나이대) — 기존 12종과 겹치지 않게 설계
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

def wf(text, seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["6", 0],
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

random.seed()
jobs = []
for idx, desc, _age in MALE:
    pose = NEUTRAL_POSES[idx % len(NEUTRAL_POSES)]
    jobs.append((f"nb2-m{idx}", STYLE.format(desc=desc, pose=pose), random.randint(1, 99999)))
for idx, desc, _age in FEMALE:
    pose = NEUTRAL_POSES[idx % len(NEUTRAL_POSES)]
    jobs.append((f"nb2-f{idx}", STYLE.format(desc=desc, pose=pose), random.randint(1, 99999)))

cid = str(uuid.uuid4())
fails = 0
for prefix, text, sd in jobs:
    try:
        req = urllib.request.Request("http://localhost:8188/prompt",
            data=json.dumps({"prompt": wf(text, sd, prefix), "client_id": cid}).encode(),
            headers={"Content-Type": "application/json"})
        urllib.request.urlopen(req).read()
    except Exception as e:
        fails += 1
        print("queue fail:", prefix, e, flush=True)
print(f"queued {len(jobs) - fails}/{len(jobs)} jobs", flush=True)

outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
done = set()
deadline = time.time() + 2400
while len(done) < len(jobs) - fails and time.time() < deadline:
    time.sleep(10)
    for prefix, _, _ in jobs:
        if prefix in done: continue
        if any(f.startswith(prefix + "_") for f in os.listdir(outdir)):
            done.add(prefix)
            print(f"done {len(done)}/{len(jobs) - fails}: {prefix}", flush=True)
print("ALL DONE" if len(done) == len(jobs) - fails else f"TIMEOUT missing: {sorted(set(p for p,_,_ in jobs) - done)}", flush=True)
