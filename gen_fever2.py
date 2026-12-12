# -*- coding: utf-8 -*-
# 발열 변형 24장 재생성: denoise 0.45, cfg 3.0, 자연스러운 가벼운 발열 프롬프트
import json, time, urllib.request, uuid, os, sys, shutil, glob

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_portraits_neutral import MALE, FEMALE

DENOISE = 0.45
CFG = 3.0

FEVER = ("noticeable mild fever symptoms, clearly visible warm blush on both cheeks, "
         "fine sweat droplets on forehead and temples, distinctly warmer reddish skin tone, "
         "slight tiredness around the eyes, looks like a person with elevated body temperature, calm expression")

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, painterly pixel art, "
         "bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway at night, muted colors, "
         "exact same face, exact same pose, exact same outfit, exact same background, ")
NEG = ("blurry, photograph, watermark, text, severely ill, high fever agony, heavily sweating, dripping sweat, "
       "painful expression, distorted face, bright red face, clown makeup, bloodshot eyes, changed hairstyle, "
       "changed outfit, changed pose, medical equipment, different person")

COMFY_IN = r"C:\Work\ComfyUI_windows_portable\ComfyUI\input"
OUT = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"

def wf_edit(img, text, seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "10": {"class_type": "LoadImage", "inputs": {"image": img}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["11", 0],
            "seed": seed, "steps": 6, "cfg": CFG, "sampler_name": "euler", "scheduler": "simple", "denoise": DENOISE}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

jobs = []
for gender, descs, gprefix in [("male", MALE, "m"), ("female", FEMALE, "f")]:
    for i, desc in enumerate(descs, start=1):
        inname = "base-%s%d.png" % (gprefix, i)
        if not os.path.exists(os.path.join(COMFY_IN, inname)):
            srcs = sorted(glob.glob(os.path.join(OUT, "nb-%s%d_*.png" % (gprefix, i))))
            if not srcs:
                print("MISSING BASE nb-%s%d" % (gprefix, i), flush=True)
                continue
            shutil.copy(srcs[-1], os.path.join(COMFY_IN, inname))
        jobs.append(("fv-%s%d" % (gprefix, i), inname, STYLE.format(desc=desc) + FEVER))

print("total jobs:", len(jobs), flush=True)
todo = [j for j in jobs if not glob.glob(os.path.join(OUT, j[0] + "_*.png"))]
print("remaining:", len(todo), flush=True)
cid = str(uuid.uuid4())
BATCH = 8
for off in range(0, len(todo), BATCH):
    batch = todo[off:off + BATCH]
    for prefix, img, text in batch:
        req = urllib.request.Request("http://localhost:8188/prompt",
            data=json.dumps({"prompt": wf_edit(img, text, hash(prefix) % 99999, prefix), "client_id": cid}).encode(),
            headers={"Content-Type": "application/json"})
        urllib.request.urlopen(req).read()
    deadline = time.time() + 900
    pending = set(p for p, _, _ in batch)
    while pending and time.time() < deadline:
        time.sleep(6)
        for prefix in list(pending):
            if glob.glob(os.path.join(OUT, prefix + "_*.png")):
                pending.discard(prefix)
    print("batch done, remaining:", sorted(pending), flush=True)
print("ALL DONE", flush=True)
