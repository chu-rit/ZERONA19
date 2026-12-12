# -*- coding: utf-8 -*-
# 베이스 초상화 24장 x 증상 4종 = 96장 img2img 변형 생성
# 사용: python gen_variants.py <denoise>  (기본 0.6)
import json, time, urllib.request, uuid, os, sys, shutil

sys.path.insert(0, '.')
from gen_portraits_neutral import MALE, FEMALE

DENOISE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.6

SYMPTOMS = {
    "fever": "face flushed bright red all over, burning with high fever, red hot cheeks and forehead, feverish sick expression",
    "sweat": "large visible sweat drops dripping down face, wet shiny skin covered in cold sweat, damp hair strands sticking to forehead",
    "pale": "deathly pale white bloodless skin, gray sickly complexion, sunken dark eyes, severely weakened exhausted face",
    "tremor": "wide-eyed terrified strained expression, clenched jaw trembling, face tense with fear, shaking",
}

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, painterly pixel art, "
         "bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway at night, muted colors, ")
NEG = "blurry, photograph, watermark, text, deformed face, different person, changed identity"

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
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": DENOISE}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

def queue(wf):
    req = urllib.request.Request("http://127.0.0.1:8188/prompt",
        data=json.dumps({"prompt": wf, "client_id": str(uuid.uuid4())}).encode(),
        headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())["prompt_id"]

# 베이스를 input으로 복사하고 작업 목록 작성
jobs = []
import glob
for gender, descs, gprefix in [("male", MALE, "m"), ("female", FEMALE, "f")]:
    for i, desc in enumerate(descs, start=1):
        srcs = sorted(glob.glob(os.path.join(OUT, "nb-%s%d_*.png" % (gprefix, i))))
        if not srcs:
            print("MISSING BASE nb-%s%d" % (gprefix, i), flush=True)
            continue
        inname = "base-%s%d.png" % (gprefix, i)
        shutil.copy(srcs[-1], os.path.join(COMFY_IN, inname))
        for sym, sprompt in SYMPTOMS.items():
            full = STYLE.format(desc=desc) + sprompt
            jobs.append(("v-%s%d-%s" % (gprefix, i, sym), inname, full))

print("total jobs:", len(jobs), flush=True)
# 이미 생성된 것은 건너뜀
todo = [j for j in jobs if not glob.glob(os.path.join(OUT, j[0] + "_*.png"))]
print("remaining:", len(todo), flush=True)
cid = str(uuid.uuid4())
BATCH = 8
done_count = 0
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
                done_count += 1
                print("done %d/%d: %s" % (done_count, len(todo), prefix), flush=True)
print("ALL DONE" if done_count == len(todo) else "INCOMPLETE", flush=True)
