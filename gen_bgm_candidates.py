# -*- coding: utf-8 -*-
# 본게임 BGM 후보 3종 — 사용자 명세: 어둡고 차분한 시네마틱 앰비언트
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
import gen_music

PROMPT = (
    "Dark cinematic ambient, calm and sparse, slow-building tension, loneliness of an isolated underground space. "
    "Soft felt piano notes with long reverb tail, deep low synth drone, subtle microscopic electronic textures, "
    "restrained minimal percussion like a distant slow pulse. Metallic concrete room resonance, faint rain-on-metal atmosphere. "
    "Simple sparse melody, unobtrusive background music, no vocals, no sudden loud sounds, no horror stingers, "
    "not typical zombie game music, not horror film score. "
    "Seamless loopable game background music, professional game OST mixing quality, balanced instruments."
)

for seed in [11001, 22002, 33003]:
    out = r"C:\Work\ZERONA19\music\bgm-cand-%d.wav" % seed
    try:
        path, secs = gen_music.generate(PROMPT, out, ckpt="medium", dur=120.0, seed=seed, fade_sec=8.0)
        print("done: %s (loop %.0fs)" % (path, secs), flush=True)
    except Exception as e:
        print("fail seed %d: %s" % (seed, e), flush=True)
print("ALL CANDIDATES DONE", flush=True)
