# -*- coding: utf-8 -*-
# 소지품 아이콘 12종 생성: 검정 배경 도트 아이콘
import json, time, urllib.request, uuid, sys, os

ITEMS = {
    "backpack": "worn old canvas backpack, weathered",
    "flashlight": "small metal flashlight, handheld",
    "can": "dented food tin can, canned food",
    "photo": "old family photograph in folded paper frame, worn edges",
    "bottle": "empty plastic water bottle, crumpled",
    "medkit": "small medicine box with cross symbol, first aid kit",
    "blanket": "folded worn wool blanket",
    "watch": "old wristwatch with leather strap",
    "map": "torn piece of paper map, folded fragment",
    "lighter": "small metal flip lighter",
    "radio": "small portable radio with antenna",
    "bread": "small piece of bread, half loaf chunk",
}

NEG = "text, letters, multiple objects, busy background, bright background, white background, photo, 3d render, hands, people"

def build(item_prompt, seed, prefix):
    text = (
        "pixel art game item icon, 16-bit retro game inventory icon, "
        + item_prompt +
        ", single object centered, solid pure black background, crisp pixels, "
        "dramatic lighting from above, muted colors, no frame, no border"
    )
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 384, "height": 384, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0,
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["6", 0]}},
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
            h = json.loads(urllib.request.urlopen(f"http://127.0.0.1:8188/history/{prompt_id}").read())
            if prompt_id in h:
                return True
        except Exception:
            pass
        time.sleep(3)
    return False

ids = []
for i, (key, prompt) in enumerate(ITEMS.items()):
    ids.append((key, queue(build(prompt, 70000 + i * 13, "item-" + key))))
for key, pid in ids:
    wait_done(pid)
    print("done", key, flush=True)
print("all generated")
