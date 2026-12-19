# -*- coding: utf-8 -*-
# 벙커 관리실 배경 txt2img — gen_comfy.py의 flux-2-klein 스택 재사용
import json, time, urllib.request, uuid, sys

def build(prompt, seed, w=1600, h=896, prefix="ctrlroom"):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": "text, watermark, photo, 3d render, people, characters, bright daylight", "clip": ["2", 0]}},
        "10": {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0,
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["10", 0]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

def queue(wf):
    req = urllib.request.Request("http://127.0.0.1:8188/prompt",
        data=json.dumps({"prompt": wf, "client_id": str(uuid.uuid4())}).encode(),
        headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())["prompt_id"]

def wait_done(prompt_id, timeout=300):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            h = json.loads(urllib.request.urlopen("http://127.0.0.1:8188/history/%s" % prompt_id).read())
            if prompt_id in h:
                return True
        except Exception:
            pass
        time.sleep(3)
    return False

PROMPT = "dark underground bunker control room interior, concrete walls with exposed pipes and cables, wall-mounted monitors glowing teal with facility status displays, desk with scattered papers, supply crates stacked in corner, dim emergency lighting, post-apocalyptic atmosphere, detailed 2d game background art, painterly dark style, wide interior shot, no people"

for seed in [7701, 7702, 7703]:
    pid = queue(build(PROMPT, seed, prefix="ctrlroom%d" % seed))
    ok = wait_done(pid)
    print(seed, "done" if ok else "TIMEOUT", flush=True)
print("all done")
