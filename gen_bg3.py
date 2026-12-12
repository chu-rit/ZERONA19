# -*- coding: utf-8 -*-
# 검문소 배경 v3: 중앙 대형 CRT + 좌우 벽걸이 모니터
import json, time, urllib.request, uuid, sys

prompt_text = (
    "high-detail semi-pixel art, 16-bit RPG game background, painterly pixel art, interior of a quarantine checkpoint control room, flat frontal composition facing the main wall straight-on, no perspective distortion, one very large CRT monitor dominating the center of the wall, its screen dark and empty, one smaller wall-mounted monitor on the left, screen dark and empty, one smaller wall-mounted monitor on the right, screen dark and empty, all three screens flat empty dark rectangles facing forward, walls densely covered with details: pinned documents, warning signs, quarantine posters, hanging cables, blinking indicator lights, industrial pipes along a low ceiling, small metal shelf with equipment, a control console desk with keyboard and buttons at the bottom, grimy concrete walls, dim fluorescent light, apocalyptic bunker atmosphere, muted gray-green palette, no people, no readable text, dense detailed composition"
)
negative = "people, characters, readable text, letters, words, perspective angle, fisheye, bright colors, photo, 3d render, empty walls"

def build(seed):
    return {
        "3": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple",
            "denoise": 1.0, "model": ["4", 0], "positive": ["6", 0], "negative": ["7", 0], "latent_image": ["5", 0]}},
        "4": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": 1344, "height": 768, "batch_size": 1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt_text, "clip": ["10", 0]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": negative, "clip": ["10", 0]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["9", 0]}},
        "9": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "10": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "11": {"class_type": "SaveImage", "inputs": {"filename_prefix": "checkpointbg3", "images": ["8", 0]}},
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

n = int(sys.argv[1]) if len(sys.argv) > 1 else 2
seed0 = int(sys.argv[2]) if len(sys.argv) > 2 else 91000
ids = []
for i in range(n):
    ids.append(queue(build(seed0 + i)))
for pid in ids:
    wait_done(pid)
print("generated", len(ids))
