# -*- coding: utf-8 -*-
# 중립 베이스 초상화 24장 — 증상이 구워지지 않은 깨끗한 얼굴
import json, urllib.request, time, uuid, os, random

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

MALE = [
    "man in his 20s, messy black hair, dark hoodie, student look",
    "man in his 50s, gray-streaked short hair, thick mustache, blue work shirt",
    "elderly man in his 60s, balding gray hair, brown cardigan, kind face",
    "man in his 30s, buzz cut, military green jacket",
    "man in his 40s, round glasses, disheveled dress shirt, office worker",
    "young man in his 20s, baseball cap backwards, denim jacket",
    "man in his 30s, long hair tied back, stubble beard, hooded winter coat",
    "heavyset man in his 50s, red flannel shirt",
    "handsome young Korean man in his 20s, sharp jawline, styled black hair, dark casual jacket",
    "handsome Korean man in his early 30s, clean-cut neat hair, black turtleneck sweater",
    "Korean man in his 30s, short black hair, gray work jacket, quiet stoic face",
    "Korean man in his 40s, rough stubble, worn brown jacket, laborer",
]
FEMALE = [
    "woman in her 20s, short black bob hair, bomber jacket",
    "woman in her 40s, tied-back hair, kitchen apron over shirt, motherly face",
    "woman in her 30s, long black hair, yellow raincoat",
    "elderly woman in her 60s, gray hair bun, knitted shawl",
    "woman in her 20s, high ponytail, sports track jacket",
    "woman in her 30s, round glasses, messy bun, beige cardigan",
    "woman in her 50s, short permed hair, padded vest",
    "Korean woman in her 30s, short pixie cut, plain olive mechanic jumpsuit",
    "beautiful young Korean woman in her 20s, long straight black hair, plain dark jacket",
    "beautiful Korean woman in her late 20s, stylish short bob hair, plain gray coat",
    "Korean woman in her 40s, shoulder-length hair, beige trench coat, composed face",
    "young Korean woman in her 20s, beanie and scarf",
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
for i, desc in enumerate(MALE, start=1):
    pose = NEUTRAL_POSES[(i - 1) % len(NEUTRAL_POSES)]
    jobs.append((f"nb-m{i}", STYLE.format(desc=desc if desc.startswith(("handsome", "Korean")) else "Korean " + desc, pose=pose), random.randint(1, 99999)))
for i, desc in enumerate(FEMALE, start=1):
    pose = NEUTRAL_POSES[(i - 1) % len(NEUTRAL_POSES)]
    jobs.append((f"nb-f{i}", STYLE.format(desc=desc if desc.startswith(("beautiful", "Korean")) else "Korean " + desc, pose=pose), random.randint(1, 99999)))

cid = str(uuid.uuid4())
for prefix, text, sd in jobs:
    req = urllib.request.Request("http://localhost:8188/prompt",
        data=json.dumps({"prompt": wf(text, sd, prefix), "client_id": cid}).encode(),
        headers={"Content-Type": "application/json"})
    urllib.request.urlopen(req).read()
print(f"queued {len(jobs)} jobs", flush=True)

outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
done = set()
deadline = time.time() + 2400
while len(done) < len(jobs) and time.time() < deadline:
    time.sleep(10)
    for prefix, _, _ in jobs:
        if prefix in done: continue
        if any(f.startswith(prefix + "_") for f in os.listdir(outdir)):
            done.add(prefix)
            print(f"done {len(done)}/{len(jobs)}: {prefix}", flush=True)
print("ALL DONE" if len(done) == len(jobs) else f"TIMEOUT missing: {sorted(set(p for p,_,_ in jobs) - done)}", flush=True)
