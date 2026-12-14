# -*- coding: utf-8 -*-
# UI 텍스처 생성: 버튼 플레이트 + 패널 플레이트 (9-patch용, 풀프레임 텍스처)
import json, time, urllib.request, uuid, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

NEG = "text, letters, words, objects on background, floating object, border frame around image, white background, photo, 3d render, people, scene, landscape"

def build(prompt_text, seed, prefix, w, h):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt_text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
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

BTN = (
    "pixel art game UI texture, dark military console button surface filling entire frame edge to edge, "
    "16-bit retro game interface, dark green-black brushed metal plate, subtle scanlines, "
    "thin glowing pale green phosphor rim light along the outer edges, slightly raised bevel, "
    "flat frontal view, uniform dark center area, muted colors, no text"
)
PANEL = (
    "pixel art game UI texture, dark military console panel surface filling entire frame edge to edge, "
    "16-bit retro game interface, very dark green-black metal plate, subtle scanlines and faint noise texture, "
    "thin pale green phosphor frame line along the outer edges, small rivets in the four corners, "
    "flat frontal view, large uniform dark center area, muted colors, no text"
)

jobs = []
for i, seed in enumerate([11, 22, 33]):
    jobs.append((build(BTN, seed, "uibtn%d" % i, 384, 128), "uibtn%d" % i))
for i, seed in enumerate([44, 55]):
    jobs.append((build(PANEL, seed, "uipanel%d" % i, 384, 384), "uipanel%d" % i))

for wf, name in jobs:
    pid = queue(wf)
    print(name, "queued", wait_done(pid) and "done" or "TIMEOUT")
print("all done")
