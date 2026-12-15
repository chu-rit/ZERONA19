import sys; sys.path.insert(0, r'C:\Work\ZERONA19')
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
import gen_music as gm
BASE = (
    "Dark synthwave, minor key, evolving musical structure. "
    "Long flowing melodic phrases that develop and vary through distinct sections, deep heavy sub-bass and dark bass synth "
    "carrying the atmosphere, retro drum machine beat. "
    "Melodies wander and transform rather than loop, each section introducing variation and movement, "
    "spacious arrangement with breathing room between phrases. Moody low-frequency pads, melancholic but energetic, "
    "dystopian night mood, catchy memorable theme at the section level. "
    "No vocals, low frequencies dominate the mix. Seamless loopable game background music, professional OST quality."
)
VARIANTS = {
    'l': (BASE.replace("spacious arrangement with breathing room between phrases",
                       "spacious arrangement with breathing room between phrases, occasional bright synth stabs adding tension"), 78787),
    'm': (BASE.replace("Moody low-frequency pads", "Moody low-frequency pads with deep pulsing bass movement"), 78787),
    'n': (BASE, 91919),  # 원본 프롬프트 그대로 새 시드 — 대박은 시드 운
}
for tag in ['l', 'm', 'n']:
    prompt, seed = VARIANTS[tag]
    try:
        path, secs = gm.generate(prompt, r'C:\Work\ZERONA19\music\bgm-r5-%s.wav' % tag, ckpt='medium', dur=120.0, seed=seed, fade_sec=8.0)
        print('done:', path, flush=True)
    except Exception as e:
        print('fail', tag, e, flush=True)
print('DONE', flush=True)
