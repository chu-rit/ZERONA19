# -*- coding: utf-8 -*-
# Stable Audio 3 효과음 생성 — gen_music.py 구조 재사용, 단발 효과음용
import json, time, urllib.request, uuid, sys, os

def build(seed, text, dur):
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "stable_audio_3_medium.safetensors"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "t5gemma_b_b_ul2.safetensors", "type": "stable_audio", "device": "default"}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": "", "clip": ["2", 0]}},
        "5": {"class_type": "EmptyLatentAudio", "inputs": {"seconds": dur, "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "lcm", "scheduler": "simple",
            "denoise": 1.0, "model": ["1", 0], "positive": ["3", 0], "negative": ["4", 0], "latent_image": ["5", 0]}},
        "7": {"class_type": "VAEDecodeAudio", "inputs": {"samples": ["6", 0], "vae": ["1", 2]}},
        "8": {"class_type": "SaveAudio", "inputs": {"filename_prefix": "sfx", "audio": ["7", 0]}},
    }

def queue(wf):
    req = urllib.request.Request("http://127.0.0.1:8188/prompt",
        data=json.dumps({"prompt": wf, "client_id": str(uuid.uuid4())}).encode(),
        headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())["prompt_id"]

def wait_done(prompt_id, timeout=600):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            h = json.loads(urllib.request.urlopen(f"http://127.0.0.1:8188/history/{prompt_id}").read())
            if prompt_id in h:
                return h[prompt_id]
        except Exception:
            pass
        time.sleep(2)
    return None

SFX = [
    ("alert-beep", "soft electronic warning beep repeating three times, sci-fi control room monitor alert tone, gentle, clean, no music", 4.0, 110),
    ("knock-metal", "fist knocking on heavy metal bunker door three times, slow, desperate, echoing in rain, no music", 5.0, 111),
    ("generator-hum", "low diesel generator hum running steadily in underground bunker, deep mechanical drone, ventilation fan noise, ambient loop, no music", 30.0, 112),
    ("metal-slam", "heavy metal laboratory door slamming shut violently, echoing impact, dramatic, no music", 3.0, 113),
    ("alarm-klaxon", "laboratory emergency alarm klaxon, red alert siren looping urgently, echoing in facility corridor, no music", 8.0, 114),
    ("cough", "man coughing dryly two times, suppressed small cough, close microphone, no music", 3.0, 115),
]

outdir = "C:/Work/ZERONA19/godot/assets/audio"
for name, text, dur, seed in SFX:
    out = os.path.join(outdir, name + ".mp3")
    if os.path.exists(out):
        print(name, "exists, skip"); continue
    pid = queue(build(seed, text, dur))
    res = wait_done(pid)
    if not res:
        print(name, "TIMEOUT"); continue
    fname = None
    for nid, o in res.get("outputs", {}).items():
        for a in o.get("audio", []):
            fname = a.get("filename")
    if not fname:
        print(name, "no output"); continue
    import av
    src = "C:/Work/ComfyUI_windows_portable/ComfyUI/output/" + fname
    inp = av.open(src)
    outp = av.open(out, "w")
    istream = inp.streams.audio[0]
    ostream = outp.add_stream("mp3", rate=44100)
    for frame in inp.decode(istream):
        for packet in ostream.encode(frame):
            outp.mux(packet)
    for packet in ostream.encode():
        outp.mux(packet)
    inp.close(); outp.close()
    print(name, "done")
print("all done")
