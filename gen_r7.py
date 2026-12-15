import sys; sys.path.insert(0, r'C:\Work\ZERONA19')
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
import gen_music as gm
# b의 원본 프롬프트 유지 + 밀도만 살짝씩 다르게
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
    'i': BASE.replace("spacious arrangement with breathing room between phrases",
                      "spacious arrangement with gentle harmonic fills between phrases"),
    'j': BASE.replace("Moody low-frequency pads", "Moody low-frequency pads with a soft melodic counterline"),
    'k': BASE.replace("evolving musical structure", "evolving musical structure with a subtle rhythmic pulse underneath"),
}
for tag in ['i', 'j', 'k']:
    try:
        path, secs = gm.generate(VARIANTS[tag], r'C:\Work\ZERONA19\music\bgm-r5-%s.wav' % tag, ckpt='medium', dur=120.0, seed=78787, fade_sec=8.0)
        print('done:', path, flush=True)
    except Exception as e:
        print('fail', tag, e, flush=True)
print('DONE', flush=True)
