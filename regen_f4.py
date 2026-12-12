# -*- coding: utf-8 -*-
# 여자4번(60대 의심 많은 할머니) 재생성: 생성 -> 마젠타 편집 -> 키잉 -> 합성
import json, urllib.request, time, uuid, os, shutil, sys

OUT = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
IN = r"C:\Work\ComfyUI_windows_portable\ComfyUI\input"

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, anime-inspired face, expressive eyes, "
         "delicate facial features, detailed layered hair, soft cinematic lighting, rich shading, subtle pixel texture, "
         "painterly pixel art, bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway "
         "at night, muted colors, {pose}")
NEG = ("blurry, photograph, watermark, text, logo, chibi, face paint, markings, scars, name tag, badge, patch, "
       "insignia, letters, emblem, id photo, passport photo")
DESC = "elderly woman in her 60s, gray hair bun, knitted shawl"
POSE = "narrowed suspicious eyes, three-quarter view"

def base_nodes():
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
    }

def gen_wf(seed):
    wf = base_nodes()
    wf.update({
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": STYLE.format(desc=DESC, pose=POSE), "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["6", 0],
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "f4new"}},
    })
    return wf

def edit_wf(seed):
    wf = base_nodes()
    wf.update({
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text":
            "remove the background completely and replace it with a pure solid magenta background, "
            "flat uniform magenta color #FF00FF, keep the person exactly identical, same pose, same face, "
            "same clothing, pixel art style preserved", "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": "blurry, text", "clip": ["2", 0]}},
        "10": {"class_type": "LoadImage", "inputs": {"image": "f4new_src.png"}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "12": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["4", 0], "latent": ["11", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["12", 0], "negative": ["5", 0], "latent_image": ["6", 0],
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "f4cut"}},
    })
    return wf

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

def latest(prefix):
    matches = sorted(f for f in os.listdir(OUT) if f.startswith(prefix + "_"))
    return os.path.join(OUT, matches[-1]) if matches else None

# 1) 생성
pid = queue(gen_wf(7100))
assert wait_done(pid), "gen timeout"
src = latest("f4new")
print("generated", src)
shutil.copy(src, os.path.join(IN, "f4new_src.png"))

# 2) 마젠타 편집
pid = queue(edit_wf(7200))
assert wait_done(pid), "edit timeout"
cut = latest("f4cut")
print("edited", cut)

# 3) 키잉 + 합성
from PIL import Image
bg = Image.open(os.path.join(OUT, "doorbg_00001_.png")).convert("RGBA")
img = Image.open(cut).convert("RGB")
px = img.load()
w, h = img.size
out = Image.new("RGBA", img.size)
op = out.load()
for y in range(h):
    for x in range(w):
        r, g, b = px[x, y]
        if r > 150 and b > 150 and g < 90:
            op[x, y] = (0, 0, 0, 0)
        elif (r + b) / 2 - g > 70 and g < 120 and r > 100 and b > 100:
            op[x, y] = (0, 0, 0, 0)
        else:
            op[x, y] = (r, g, b, 255)
canvas = bg.copy()
canvas.alpha_composite(out)
for dest in [r"C:\Work\ZERONA19\assets\portraits\portrait-female-4.png",
             r"C:\Work\ZERONA19\godot\assets\portraits\portrait-female-4.png"]:
    canvas.convert("RGB").save(dest)
print("composited")
