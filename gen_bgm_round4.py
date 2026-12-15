# -*- coding: utf-8 -*-
# BGM 4라운드 — 다크 신스웨이브, 미드템포 드라이브 + 저음 중심
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
import gen_music

PROMPT = (
    "Dark synthwave with driving mid-tempo energy, minor key. Deep heavy low-end: thick pulsing sub-bass and dark bass synth "
    "carrying the atmosphere, hypnotic analog arpeggio riff that sticks in your head, punchy retro drum machine beat "
    "with momentum. Moody low-frequency pads, sparse high-end used only for accent, melancholic but energetic. "
    "Dystopian night drive mood, isolated and tense, catchy addictive groove, memorable bassline. "
    "No vocals, no aggressive drops, no sudden loud sounds, low frequencies dominate the mix. "
    "Seamless loopable game background music, professional OST quality."
)

for seed in [12121, 23232, 34343]:
    out = r"C:\Work\ZERONA19\music\bgm-r4-%d.wav" % seed
    try:
        path, secs = gen_music.generate(PROMPT, out, ckpt="medium", dur=120.0, seed=seed, fade_sec=8.0)
        print("done: %s" % path, flush=True)
    except Exception as e:
        print("fail %d: %s" % (seed, e), flush=True)
print("ROUND4 DONE", flush=True)
