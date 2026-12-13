# -*- coding: utf-8 -*-
# 음량 아이콘 2종 생성: 소리 켜짐 / 음소거 — UI 녹색 톤 픽셀 아이콘
import json, time, urllib.request, uuid

ICONS = {
    "sound-on": "classic loudspeaker symbol, speaker cone shape pointing right with three curved sound waves, bold simple shape, glowing pale green",
    "sound-off": "classic loudspeaker symbol, speaker cone shape with a bold X mark on its right side, muted volume symbol, bold simple shape, dim dark green",
}

NEG = "text, letters, multiple objects, busy background, bright background, white background, photo, 3d render, hands, people, red color, orange"

def build(item_prompt, seed, prefix):
    text = (
        "pixel art game ui icon, 16-bit retro game interface icon, "
        + item_prompt +
        ", single object centered, solid pure black background, crisp pixels, "
        "monochrome green phosphor color, flat iconic silhouette, thick bold pixels, no frame, no border"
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
for i, (key, prompt) in enumerate(ICONS.items()):
    ids.append((key, queue(build(prompt, 42000 + i * 7, "ui-" + key))))
for key, pid in ids:
    wait_done(pid)
    print("done", key, flush=True)
print("all generated")
