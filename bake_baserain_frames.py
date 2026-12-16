from PIL import Image, ImageDraw
from pathlib import Path
import numpy as np, random, math

# Bunker-view rain frames — same recipe as bake_frames.py (title).
# Rain + splashes stamped onto base-bg-empty; scene itself stays identical so only the rain moves.

assets = Path(r'C:\Work\ZERONA19\godot\assets\base\rain')
assets.mkdir(parents=True, exist_ok=True)
base_img = Image.open(r'C:\Work\ZERONA19\godot\assets\base\base-bg-empty.png').convert('RGB')
w, h = base_img.size
base_np = np.asarray(base_img).astype(np.float32)
frame_count = 12
rng = random.Random(1908)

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

# splashes on open ground areas (yard between buildings, roads)
splashes = []
for _ in range(30):
    splashes.append({
        'x': rng.randrange(80, w - 80),
        'y': rng.randrange(620, 870),
        'start': rng.randrange(frame_count),
        'bright': rng.randrange(35, 62) / 100.0,
    })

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

def paint_frame(frame):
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
    rain_color = np.array([168, 186, 212], dtype=np.float32)
    out = base_np * (1 - A[..., None]) + rain_color[None, None, :] * A[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB')

for frame in range(frame_count):
    paint_frame(frame).save(assets / f'base-rainfx-{frame + 1}.webp', 'WEBP', lossless=True, quality=100, method=4)
    print('saved', frame + 1)
