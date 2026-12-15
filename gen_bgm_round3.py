# -*- coding: utf-8 -*-
# BGM 3라운드 — 다크 신스웨이브
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
import gen_music

PROMPT = (
    "Dark synthwave, slow and brooding, minor key. Hypnotic analog synth arpeggio repeating an addictive melodic riff, "
    "deep pulsing bassline, warm analog pads with melancholic haunting lead synth melody. "
    "Retro drum machine with restrained minimal beat, tape saturation, subtle noise texture. "
    "Dystopian isolated atmosphere, night city rain mood, lonely and tense but catchy and memorable. "
    "Gesaffelstein and Perturbator influence but slower and more restrained, no vocals, no aggressive drops, "
    "no sudden loud sounds. Seamless loopable game background music, professional OST quality."
)

for seed in [77007, 88008, 99009]:
    out = r"C:\Work\ZERONA19\music\bgm-r3-%d.wav" % seed
    try:
        path, secs = gen_music.generate(PROMPT, out, ckpt="medium", dur=120.0, seed=seed, fade_sec=8.0)
        print("done: %s" % path, flush=True)
    except Exception as e:
        print("fail %d: %s" % (seed, e), flush=True)
print("ROUND3 DONE", flush=True)
