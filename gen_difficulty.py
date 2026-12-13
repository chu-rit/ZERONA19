# -*- coding: utf-8 -*-
# 난이도 선택 카드 이미지 5장 생성 (512x704 세로형)
import json, time, urllib.request, uuid, os, glob

STYLE = "high-detail semi-pixel art, 16-bit RPG game illustration, painterly pixel art, "
NEG = "people, characters, faces, readable text, letters, words, photo, 3d render, bright cheerful colors"

SCENES = {
    1: "interior of a safe underground bunker shelter, warm dim lamp light, organized supply shelves with canned food and medicine, a small clean bed, orderly and calm atmosphere, muted green-gray palette with warm accents, sense of safety, no people",
    2: "rainy quarantine checkpoint gate at night, sandbags and a guard booth, searchlight beam cutting through rain, chain-link fence, tense but controlled military atmosphere, muted blue-gray palette, no people",
    3: "dark quarantine corridor inside a facility, flickering fluorescent lights, biohazard warning signs and quarantine posters on grimy walls, wet floor reflections, ominous unsettling atmosphere, desaturated green palette, no people",
    4: "emergency decontamination zone, red rotating emergency lights, plastic isolation curtains stained and torn, scattered medical equipment and overturned stretcher, chaos and desperation, deep red and black palette, no people",
    5: "apocalyptic ruined cityscape under a blood-red sky, collapsed buildings, fires burning in the distance, ash falling like snow, total despair and extinction, dark crimson and black palette, no people",
}

def build(prompt_text, seed, prefix):
    return {
        "3": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple",
            "denoise": 1.0, "model": ["4", 0], "positive": ["6", 0], "negative": ["7", 0], "latent_image": ["5", 0]}},
        "4": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 704, "batch_size": 1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt_text, "clip": ["10", 0]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["10", 0]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["9", 0]}},
        "9": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "10": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "11": {"class_type": "SaveImage", "inputs": {"filename_prefix": prefix, "images": ["8", 0]}},
    }

def queue(wf):
    req = urllib.request.Request("http://127.0.0.1:8188/prompt",
        data=json.dumps({"prompt": wf, "client_id": str(uuid.uuid4())}).encode(),
        headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())["prompt_id"]

OUT = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
ids = {}
for lv, scene in SCENES.items():
    prefix = "diff-%d" % lv
    ids[lv] = (prefix, queue(build(STYLE + scene, 42000 + lv * 77, prefix)))
print("queued 5", flush=True)
deadline = time.time() + 900
done = set()
while len(done) < 5 and time.time() < deadline:
    time.sleep(6)
    for lv, (prefix, _) in ids.items():
        if lv not in done and glob.glob(os.path.join(OUT, prefix + "_*.png")):
            done.add(lv)
print("ALL DONE" if len(done) == 5 else "TIMEOUT " + str(done), flush=True)
