# -*- coding: utf-8 -*-
# 진단도구 3종 + 자원 4종 아이콘 생성
import json, time, urllib.request, uuid

ITEMS = {
    "tool-thermometer": "digital medical thermometer, handheld device",
    "tool-bp": "blood pressure monitor with arm cuff, sphygmomanometer",
    "tool-spo2": "fingertip pulse oximeter, small clip device",
    "res-food": "bowl of cooked rice and simple meal, food ration",
    "res-ingredient": "raw vegetables and grain sack, raw food ingredients",
    "res-medsupply": "medical supplies, syringe bandage and medicine vials",
    "res-cure": "laboratory flask with glowing blue liquid, cure research vial",
}

NEG = "text, letters, multiple objects, busy background, bright background, gradient background, photo, 3d render, hands, people, black background, dark background"

def build(item_prompt, seed, prefix):
    text = (
        "pixel art game item icon, 16-bit retro game inventory icon, "
        + item_prompt +
        ", single object centered, solid magenta background, uniform flat background color #FF00FF, crisp pixels, "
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
    ids.append((key, queue(build(prompt, 44000 + i * 29, key))))
for key, pid in ids:
    wait_done(pid)
    print("done", key, flush=True)
print("all generated")
