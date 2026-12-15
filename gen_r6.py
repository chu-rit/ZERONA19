import sys; sys.path.insert(0, r'C:\Work\ZERONA19')
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
import gen_music as gm
BASE = (
    "Dark synthwave, minor key, evolving musical structure with rich full arrangement. "
    "Long flowing melodic phrases that develop and vary through distinct sections, deep heavy sub-bass and dark bass synth "
    "carrying the atmosphere, retro drum machine beat with driving mid-tempo energy. "
    "Layered synth textures filling the space — warm pads, subtle arpeggiated undertow, harmonic depth with no empty gaps. "
    "Melodies wander and transform rather than loop, each section introducing variation and movement. "
    "Moody low-frequency pads, melancholic but energetic, dystopian night mood, catchy memorable theme at the section level. "
    "No vocals, low frequencies dominate the mix. Seamless loopable game background music, professional OST quality."
)
for seed, tag in [(55505, 'g'), (66606, 'h')]:
    try:
        path, secs = gm.generate(BASE, r'C:\Work\ZERONA19\music\bgm-r5-%s.wav' % tag, ckpt='medium', dur=120.0, seed=seed, fade_sec=8.0)
        print('done:', path, flush=True)
    except Exception as e:
        print('fail', tag, e, flush=True)
print('DONE', flush=True)
