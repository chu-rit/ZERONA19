from PIL import Image, ImageDraw
from pathlib import Path
import numpy as np, random, math

# Unified baker for all ZERONA-19 title frames.
# variants: 1-12 normal, 13-24 mid flash, 25-36 strong flash, 37-48 bolt A, 49-60 bolt B

assets = Path(r'C:\Work\ZERONA19\assets\title')
base_img = Image.open(assets / 'title-base-clean.png').convert('RGB')
w, h = base_img.size
base_np = np.asarray(base_img).astype(np.float32)
frame_count = 12
rng = random.Random(1907)

yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
r_ch, g_ch, b_ch = base_np[..., 0], base_np[..., 1], base_np[..., 2]
warmth = np.clip((r_ch - b_ch) / 110.0, 0, 1)
brightness = np.clip(base_np.mean(axis=2) / 140.0, 0, 1)

def ellipse_mask(cx, cy, rx, ry):
    return np.clip(1.0 - ((xx - cx) / rx) ** 2 - ((yy - cy) / ry) ** 2, 0, 1)

# lamp repaint mask
glow_zone = np.maximum.reduce([
    ellipse_mask(696, 283, 105, 48),
    ellipse_mask(700, 360, 88, 95) * 0.55,
    ellipse_mask(700, 492, 118, 52),
])
lamp_strength = np.clip(glow_zone * (0.35 + 0.65 * np.maximum(warmth, brightness * warmth + warmth)), 0, 1)
lamp_strength += ellipse_mask(697, 281, 30, 10) * 0.9
lamp_strength = np.clip(lamp_strength, 0, 1.2)

# red LEDs: repaint the small baked red lights themselves, no overlay blob
redness = np.clip((r_ch - np.maximum(g_ch, b_ch)) / 70.0, 0, 1)
panel_led = np.clip(ellipse_mask(837, 366, 7, 7) * (0.2 + redness), 0, 1.3)
tower_led = np.clip(ellipse_mask(896, 40, 9, 9) * (0.2 + redness), 0, 1.3)

# lightning weight
skyfall = np.clip(1.0 - (yy / h - 0.12) / 0.75, 0, 1)
cloudboost = np.clip(base_np.mean(axis=2) / 85.0, 0, 1)
groundlift = np.clip((yy / h - 0.7) / 0.3, 0, 1) * 0.4
flash_weight = np.clip((0.3 + 0.7 * skyfall) * (0.45 + 0.85 * cloudboost) + groundlift, 0, 1.6)

def make_drops(count, span, len_range, alpha_range):
    drops = []
    for _ in range(count):
        drops.append({
            'x': rng.randrange(-100, w + 100),
            'y': rng.randrange(span),
            'length': rng.randrange(*len_range),
            'alpha': rng.randrange(*alpha_range) / 100.0,
        })
    return drops, span / frame_count

far, far_step = make_drops(215, h + 90, (14, 28), (15, 28))
mid, mid_step = make_drops(60, h + 120, (28, 46), (26, 40))
near, near_step = make_drops(18, h + 160, (44, 68), (40, 56))

splashes = []
for _ in range(34):
    splashes.append({
        'x': rng.randrange(80, w - 80),
        'y': rng.randrange(448, 556),
        'start': rng.randrange(frame_count),
        'bright': rng.randrange(35, 62) / 100.0,
    })

lamp_level = [.95, 1.06, .78, 1.0, 1.1, .88, 1.02, .62, .96, 1.08, .84, .99]

def stamp_drop(alpha_img, x, y, dx, length, alpha):
    d = ImageDraw.Draw(alpha_img)
    val = int(alpha * 255)
    steps = max(2, int(length))
    prev = (round(x), round(y))
    for t in range(1, steps + 1):
        cx = x + dx * (t / steps)
        cy = y + length * (t / steps)
        cur = (round(cx), round(cy))
        if cur != prev:
            d.line((prev[0], prev[1], cur[0], cur[1]), fill=val, width=1)
            prev = cur

def paint_frame(frame, flash_level, bolt_seed=None, bolt_x=None):
    f = lamp_level[frame]
    panel_pulse = .35 + .65 * (math.sin((frame / frame_count) * math.tau + .8) * .5 + .5)
    tower_pulse = .2 + .8 * (math.sin((frame / frame_count) * math.tau) * .5 + .5)

    # repaint baked lights: lamp warm glow + small red LEDs
    scale_map = 1.0 + lamp_strength * (f - 1.0)
    scale_map = scale_map + panel_led * ((0.35 + 1.5 * panel_pulse) - 1.0)
    scale_map = scale_map + tower_led * ((0.3 + 1.6 * tower_pulse) - 1.0)
    lit = base_np * scale_map[..., None]

    if flash_level > 0:
        scale = 1.0 + flash_level * flash_weight
        lit = lit * scale[..., None]
        tint = np.array([0.92, 0.97, 1.12], dtype=np.float32)
        lit = lit * tint[None, None, :]

    alpha_img = Image.new('L', (w, h), 0)
    for drop in far:
        progress = (drop['y'] + frame * far_step) % (h + 90)
        stamp_drop(alpha_img, drop['x'] - frame * 8, progress - 45, -drop['length'] * .30, drop['length'], drop['alpha'])
    for drop in mid:
        progress = (drop['y'] + frame * mid_step) % (h + 120)
        stamp_drop(alpha_img, drop['x'] - frame * 12, progress - 60, -drop['length'] * .30, drop['length'], drop['alpha'])
    for drop in near:
        progress = (drop['y'] + frame * near_step) % (h + 160)
        stamp_drop(alpha_img, drop['x'] - frame * 16, progress - 80, -drop['length'] * .30, drop['length'], drop['alpha'])

    splash_alpha = np.zeros((h, w), dtype=np.float32)
    for sp in splashes:
        age = (frame - sp['start']) % frame_count
        sx, sy = sp['x'], sp['y']
        if age == 0:
            pts = [(sx, sy), (sx, sy - 1), (sx - 1, sy), (sx + 1, sy)]
        elif age == 1:
            pts = [(sx - 2, sy), (sx - 1, sy), (sx + 1, sy), (sx + 2, sy), (sx, sy - 1)]
        else:
            pts = []
        for px, py in pts:
            if 0 <= px < w and 0 <= py < h:
                splash_alpha[py, px] = max(splash_alpha[py, px], sp['bright'])

    A = np.asarray(alpha_img).astype(np.float32) / 255.0
    A = np.maximum(A, splash_alpha)
    rain_color = np.array([168, 186, 212], dtype=np.float32) * (1.0 + flash_level * 0.9)
    out = lit * (1 - A[..., None]) + np.minimum(rain_color, 255)[None, None, :] * A[..., None]
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')

    return img.convert('RGB')

# 1-12: normal rain loop. 13: mid flash, 14: strong flash, 15/16: strong flash + bolt A/B.
# During a lightning flash the screen is too bright to see rain move, so flash
# variants only need one shared rain state instead of all twelve.
import sys
if '--singles-only' not in sys.argv:
    for frame in range(frame_count):
        paint_frame(frame, 0.0).save(assets / f'title-frame-{frame + 1}.webp', 'WEBP', lossless=True, quality=100, method=4)

previews = {}
singles = [
    (13, 0.7, None, None),
    (14, 1.5, None, None),
]
for number, flash_level, seed, bolt_x in singles:
    img = paint_frame(2, flash_level, bolt_seed=seed, bolt_x=bolt_x)
    img.save(assets / f'title-frame-{number}.webp', 'WEBP', lossless=True, quality=100, method=4)
    previews[number] = img

print('14 frames baked')
