# -*- coding: utf-8 -*-
# BGM 2라운드 — 잔잔함 + 중독성 있는 반복 모티프
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
import gen_music

PROMPT = (
    "Dark cinematic ambient with a memorable haunting melody that sticks in your head. "
    "Recurring melancholic piano motif, hypnotic repetitive theme, deep pulsing sub-bass like a slow heartbeat, "
    "subtle electronic arpeggio slowly building, restrained percussion with a quiet obsessive groove. "
    "Isolated underground atmosphere, metallic concrete reverb, faint rain mood. "
    "Catchy but restrained, simple memorable loop melody, melancholic and addictive, "
    "no vocals, no sudden loud sounds, no horror stingers, not typical horror film score. "
    "Seamless loopable game background music, professional game OST mixing quality."
)

for seed in [44004, 55005, 66006]:
    out = r"C:\Work\ZERONA19\music\bgm-r2-%d.wav" % seed
    try:
        path, secs = gen_music.generate(PROMPT, out, ckpt="medium", dur=120.0, seed=seed, fade_sec=8.0)
        print("done: %s" % path, flush=True)
    except Exception as e:
        print("fail %d: %s" % (seed, e), flush=True)
print("ROUND2 DONE", flush=True)
