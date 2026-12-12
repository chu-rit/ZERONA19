import json, urllib.request, time, uuid, os, sys, random

STYLE = ("high-detail semi-pixel art, 16-bit RPG character illustration, anime-inspired face, expressive eyes, "
         "delicate facial features, detailed layered hair, soft cinematic lighting, rich shading, subtle pixel texture, "
         "painterly pixel art, bust portrait of a {desc}, post-apocalyptic survivor standing in a dark concrete doorway "
         "at night, muted colors, {pose}")
NEG = ("blurry, photograph, watermark, text, logo, chibi, face paint, markings, scars, name tag, badge, patch, "
       "insignia, letters, emblem, id photo, passport photo")

MALE = [
    ("man in his 20s, messy black hair, dark hoodie, nervous student look", "shoulders hunched, anxious eyes glancing sideways"),
    ("man in his 50s, gray-streaked short hair, thick mustache, blue work shirt", "chin up, hard stern stare, squared shoulders"),
    ("elderly man in his 60s, balding gray hair, brown cardigan, kind face", "head bowed slightly, gentle tired smile"),
    ("man in his 30s, buzz cut, military green jacket", "jaw clenched, suspicious squint, three-quarter view"),
    ("man in his 40s, round glasses, disheveled dress shirt, anxious office worker", "forced awkward smile, darting eyes"),
    ("young man in his 20s, baseball cap backwards, denim jacket", "chin raised, defiant smirk"),
    ("man in his 30s, long hair tied back, stubble beard, hooded winter coat", "hollow tired eyes, gaze lowered, gloomy"),
    ("heavyset man in his 50s, red flannel shirt", "craning neck forward, sweaty nervous grin"),
    ("handsome young Korean man in his 20s, sharp jawline, styled black hair, dark casual jacket", "relaxed confident slight smile"),
    ("handsome Korean man in his early 30s, clean-cut neat hair, black turtleneck sweater", "calm composed gentle look"),
    ("Korean man in his 30s, short black hair, gray work jacket, quiet stoic face", "blank stoic stare, three-quarter view"),
    ("Korean man in his 40s, rough stubble, worn brown jacket, exhausted laborer", "shoulders drooping, weary sigh expression, head tilted"),
]
FEMALE = [
    ("woman in her 20s, short black bob hair, bomber jacket", "guarded sideways glance, wary eyes"),
    ("woman in her 40s, tied-back hair, kitchen apron over shirt, motherly face", "soft weary smile, head tilted slightly"),
    ("woman in her 30s, long black hair, yellow raincoat", "chin up, determined resolute stare"),
    ("elderly woman in her 60s, gray hair bun, knitted shawl", "narrowed suspicious eyes, three-quarter view"),
    ("woman in her 20s, high ponytail, sports track jacket", "cocky half-smile, confident tilt"),
    ("woman in her 30s, round glasses, messy bun, beige cardigan", "worried eyes, shoulders raised tense"),
    ("woman in her 50s, short permed hair, padded vest", "flat unimpressed blunt stare"),
    ("Korean woman in her 30s, short pixie cut, plain olive mechanic jumpsuit", "slight frown, blunt stare"),
    ("beautiful young Korean woman in her 20s, long straight black hair, plain dark jacket", "head slightly tilted, weary faint smile, relaxed natural posture"),
    ("beautiful Korean woman in her late 20s, stylish short bob hair, plain gray coat", "faint weary smile, calm eyes"),
    ("Korean woman in her 40s, shoulder-length hair, beige trench coat, composed face", "measured calculating look, slight knowing smile"),
    ("young Korean woman in her 20s, beanie and scarf, fearful eyes", "shrunken posture, wide frightened eyes glancing up"),
]

def wf(text, seed, prefix):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "6": {"class_type": "EmptyLatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["6", 0],
            "seed": seed, "steps": 6, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": prefix}},
    }

random.seed()
jobs = []
for i, (desc, pose) in enumerate(MALE, start=1):
    jobs.append((f"nm{i}", STYLE.format(desc="Korean " + desc if not desc.startswith(("handsome", "Korean")) else desc, pose=pose), random.randint(1, 99999)))
for i, (desc, pose) in enumerate(FEMALE, start=1):
    jobs.append((f"nf{i}", STYLE.format(desc="Korean " + desc if not desc.startswith(("beautiful", "Korean")) else desc, pose=pose), random.randint(1, 99999)))

cid = str(uuid.uuid4())
for prefix, text, sd in jobs:
    req = urllib.request.Request("http://localhost:8188/prompt",
        data=json.dumps({"prompt": wf(text, sd, prefix), "client_id": cid}).encode(),
        headers={"Content-Type": "application/json"})
    urllib.request.urlopen(req).read()
print(f"queued {len(jobs)} jobs", flush=True)

outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
done = set()
deadline = time.time() + 2400
while len(done) < len(jobs) and time.time() < deadline:
    time.sleep(10)
    for prefix, _, _ in jobs:
        if prefix in done: continue
        if any(f.startswith(prefix + "_") for f in os.listdir(outdir)):
            done.add(prefix)
            print(f"done {len(done)}/{len(jobs)}: {prefix}", flush=True)
print("ALL DONE" if len(done) == len(jobs) else f"TIMEOUT missing: {sorted(set(p for p,_,_ in jobs) - done)}", flush=True)
