# -*- coding: utf-8 -*-
# Stable Audio 3 음악 생성 + 루프 이음새 크로스페이드 후처리
# 사용: python gen_music.py [ckpt:small|medium] [duration] [seed] [outname]
import json, time, urllib.request, uuid, sys

CKPTS = {
    "medium": "stable_audio_3_medium.safetensors",
}

def build(seed, text, dur, ckpt, prefix="sa3"):
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CKPTS[ckpt]}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "t5gemma_b_b_ul2.safetensors", "type": "stable_audio", "device": "default"}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["2", 0]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": "", "clip": ["2", 0]}},
        "5": {"class_type": "EmptyLatentAudio", "inputs": {"seconds": dur, "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "lcm", "scheduler": "simple",
            "denoise": 1.0, "model": ["1", 0], "positive": ["3", 0], "negative": ["4", 0], "latent_image": ["5", 0]}},
        "7": {"class_type": "VAEDecodeAudio", "inputs": {"samples": ["6", 0], "vae": ["1", 2]}},
        "8": {"class_type": "SaveAudio", "inputs": {"filename_prefix": prefix, "audio": ["7", 0]}},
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

def generate(text, out_wav, ckpt="medium", dur=120.0, seed=42000, fade_sec=8.0):
    """생성 → 크로스페이드 루프 처리 → out_wav 저장"""
    pid = queue(build(seed, text, dur, ckpt))
    res = wait_done(pid)
    if not res:
        raise RuntimeError("generation timeout")
    fname = None
    for nid, out in res.get("outputs", {}).items():
        for a in out.get("audio", []):
            fname = a.get("filename")
    if not fname:
        raise RuntimeError("no audio output")
    import av
    import numpy as np
    src = "C:/Work/ComfyUI_windows_portable/ComfyUI/output/" + fname
    container = av.open(src)
    stream = container.streams.audio[0]
    sr = stream.sample_rate
    frames = []
    for frame in container.decode(stream):
        frames.append(frame.to_ndarray())
    container.close()
    wav = np.concatenate(frames, axis=-1).astype(np.float32) / 32768.0
    if wav.shape[0] == 1:
        # packed s16 interleaved (L R L R ...) → planar로 디인터리브
        inter = wav[0]
        n = inter.shape[0] // 2 * 2
        wav = np.stack([inter[0:n:2], inter[1:n:2]])
    # 크로스페이드 루프: 곡 전체를 살리고, 꼬리에 처음 구간을 점점 섞어 끝→처음 복귀를 매끄럽게
    f = int(fade_sec * sr)
    body = wav.copy()
    n = body.shape[1]
    ramp_in = np.linspace(0, 1, f, dtype=np.float32)[np.newaxis, :]
    ramp_out = 1 - ramp_in
    tail = body[:, n - f:].copy()
    head = wav[:, :f]
    body[:, n - f:] = tail * ramp_out + head * ramp_in
    peak = np.abs(body).max()
    if peak > 0:
        body = body / peak * 0.89
    import wave as wavemod
    pcm = (body * 32767).astype(np.int16)
    if pcm.shape[0] == 1:
        pcm = np.concatenate([pcm, pcm], axis=0)
    interleaved = np.stack([pcm[0], pcm[1]], axis=1).flatten()
    with wavemod.open(out_wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(interleaved.tobytes())
    return out_wav, (n - f) / sr

if __name__ == "__main__":
    ckpt = sys.argv[1] if len(sys.argv) > 1 else "medium"
    dur = float(sys.argv[2]) if len(sys.argv) > 2 else 120.0
    seed = int(sys.argv[3]) if len(sys.argv) > 3 else 42000
    out = sys.argv[4] if len(sys.argv) > 4 else r"C:\Work\ZERONA19\music\test-medium.wav"
    text = (
        "Dark cinematic ambient with deep sub-bass drones, detuned piano notes echoing in a concrete bunker, "
        "distant metallic clangs, cold analog synth pads, sparse deep percussion hits and subtle tape hiss "
        "creating slow-building dread and claustrophobic tension. BPM: 60. Length: 120 seconds"
    )
    path, secs = generate(text, out, ckpt=ckpt, dur=dur, seed=seed)
    print("loop saved:", path, round(secs, 1), "sec")
