# -*- coding: utf-8 -*-
# 설정창 디자인 후보 3종
import json, time, urllib.request, uuid

STYLES = {
    "crt": "small retro CRT monitor, front view, dark green-black curved screen completely empty and unpowered, chunky beige-grey plastic frame, small power LED, pixel art game asset, 16-bit, perfectly flat orthogonal front view, symmetrical, solid pure black background, crisp pixels",
    "plate": "slim flat dark metal control panel plate, minimalist military industrial design, thin rectangular frame, empty dark center area, subtle green phosphor edge glow on frame, small corner screws, pixel art game UI window, 16-bit, perfectly flat front view, symmetrical, solid pure black background, crisp pixels",
    "terminal": "retro military terminal screen unit, dark empty screen with very subtle scanlines, rugged metal housing with handles, warning stripe accents on corners, pixel art game UI window, 16-bit, perfectly flat front view, symmetrical, solid pure black background, crisp pixels",
}
NEG = "text, letters, words, numbers, screen content, perspective, angle, tilt, 3d render, bright background, white background, people, hands, keyboard, buttons on screen"

def build(prompt, seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 640, "height": 448, "batch_size": 1}},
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
for i, (name, prompt) in enumerate(STYLES.items()):
    ids.append((name, queue(build(prompt, 100 + i * 7, "setpanel-" + name))))
for name, pid in ids:
    wait_done(pid)
    print(name, "done")
