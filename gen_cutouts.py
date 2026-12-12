import json, urllib.request, time, uuid, os, shutil

EDIT_PROMPT = ("remove the background completely and replace it with a pure solid magenta background, "
               "flat uniform magenta color #FF00FF, keep the person exactly identical, same pose, same face, "
               "same clothing, pixel art style preserved")
NEG = "blurry, text"

def wf(seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": EDIT_PROMPT, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "10": {"class_type": "LoadImage", "inputs": {"image": prefix + "_src.png"}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "12": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["4", 0], "latent": ["11", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["12", 0], "negative": ["5", 0], "latent_image": ["6", 0],
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "cut_" + prefix}},
    }

indir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\input"
outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
srcdir = r"C:\Work\ZERONA19\assets\portraits"

jobs = []
for gender in ("male", "female"):
    for i in range(1, 13):
        prefix = "%s%d" % (gender[0], i)
        src = os.path.join(srcdir, "portrait-%s-%d.png" % (gender, i))
        shutil.copy(src, os.path.join(indir, prefix + "_src.png"))
        jobs.append((prefix, 4000 + i + (0 if gender == "male" else 100)))

cid = str(uuid.uuid4())
queued = 0
for prefix, seed in jobs:
    if any(f.startswith("cut_" + prefix + "_") for f in os.listdir(outdir)):
        continue
    req = urllib.request.Request("http://localhost:8188/prompt",
        data=json.dumps({"prompt": wf(seed, prefix), "client_id": cid}).encode(),
        headers={"Content-Type": "application/json"})
    urllib.request.urlopen(req).read()
    queued += 1
print("queued", queued, flush=True)

done = set()
need = set(p for p, _ in jobs)
deadline = time.time() + 2400
while len(done) < len(need) and time.time() < deadline:
    time.sleep(10)
    for prefix in need:
        if prefix in done:
            continue
        if any(f.startswith("cut_" + prefix + "_") for f in os.listdir(outdir)):
            done.add(prefix)
            print("done %d/%d: %s" % (len(done), len(need), prefix), flush=True)
print("ALL DONE" if len(done) == len(need) else "TIMEOUT missing: %s" % sorted(need - done), flush=True)
