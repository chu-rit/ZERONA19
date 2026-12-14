# -*- coding: utf-8 -*-
# ComfyUI flux-2-klein img2img 헬퍼 — 임포트 부작용 없음
import json, time, urllib.request, uuid, os

NEG_DEFAULT = "different person, distorted face, exaggerated expression, zombie, horror, extra limbs, text, watermark, photo, 3d render, changed hairstyle, changed clothing"

def upload_image(path):
    boundary = uuid.uuid4().hex
    with open(path, 'rb') as f:
        data = f.read()
    name = os.path.basename(path)
    body = (
        '--%s\r\nContent-Disposition: form-data; name="image"; filename="%s"\r\n'
        'Content-Type: image/png\r\n\r\n' % (boundary, name)
    ).encode() + data + ('\r\n--%s--\r\n' % boundary).encode()
    req = urllib.request.Request("http://127.0.0.1:8188/upload/image", data=body,
        headers={"Content-Type": "multipart/form-data; boundary=%s" % boundary})
    return json.loads(urllib.request.urlopen(req).read())["name"]

def build(img_name, prompt, seed, prefix, denoise):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "10": {"class_type": "LoadImage", "inputs": {"image": img_name}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": "pixel art portrait, 16-bit retro game style, " + prompt, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG_DEFAULT, "clip": ["2", 0]}},
        "7": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": denoise,
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["11", 0]}},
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
