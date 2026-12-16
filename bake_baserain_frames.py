from PIL import Image, ImageDraw
from pathlib import Path
import numpy as np, random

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
for _ in range(52):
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

yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

def ellipse_mask(cx, cy, rx, ry):
    return np.clip(1.0 - ((xx - cx) / rx) ** 2 - ((yy - cy) / ry) ** 2, 0, 1)

# 물웅덩이 — 열린 지면 몇 군데, 프레임별 밝기 맥동
puddles = [ellipse_mask(500, 790, 90, 14), ellipse_mask(920, 745, 70, 12),
           ellipse_mask(1180, 830, 100, 15), ellipse_mask(680, 690, 60, 10),
           ellipse_mask(300, 855, 80, 12)]
puddle_level = None

def paint_frame(frame):
    alpha_img = Image.new('L', (w, h), 0)
    # far/mid — 배경에 베이크 (건물 뒤로 감)
    for drop in far:
        progress = (drop['y'] + frame * far_step) % (h + 90)
        stamp_drop(alpha_img, drop['x'] - frame * 8, progress - 45, -drop['length'] * .30, drop['length'], drop['alpha'])
    for drop in mid:
        progress = (drop['y'] + frame * mid_step) % (h + 120)
        stamp_drop(alpha_img, drop['x'] - frame * 12, progress - 60, -drop['length'] * .30, drop['length'], drop['alpha'])
    # near — 투명 오버레이 (건물 앞으로 옴)
    over = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    over_alpha = Image.new('L', (w, h), 0)
    for drop in near:
        progress = (drop['y'] + frame * near_step) % (h + 160)
        stamp_drop(over_alpha, drop['x'] - frame * 16, progress - 80, -drop['length'] * .30, drop['length'], drop['alpha'])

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
    # 물웅덩이 — 젖은 땅 패치, 고정 밝기
    pud = sum(puddles) * 0.025
    out = out * (1.0 + pud)[..., None]
    # 지면 안개 — 아래쪽 옅은 푸른 안개 밴드, 고정 농도
    mist = np.clip((yy - 640.0) / 260.0, 0, 1) * 0.05
    out = out * (1 - mist[..., None]) + np.array([96, 116, 142], dtype=np.float32)[None, None, :] * mist[..., None]
    # 자글거리는 그레인 — 프레임마다 다른 시드, 지면에서 강하게 (비가 땅을 때리는 느낌)
    frng = np.random.default_rng(9000 + frame)
    grain = frng.standard_normal((h, w, 1)) * 6.0              # 전체 균일, 중간 강도
    out = out + grain
    # 오버레이 프레임: near 빗줄기 + 산발적 그레인 점 (건물 위로 표시)
    OA = np.asarray(over_alpha).astype(np.float32) / 255.0
    noise = frng.integers(0, 100, (h, w))
    noise_px = np.clip((noise - 90) / 12.0, 0, 0.13)             # 전체 균일
    OA = np.maximum(OA, noise_px)
    over_np = np.zeros((h, w, 4), dtype=np.uint8)
    over_np[..., 0], over_np[..., 1], over_np[..., 2] = 168, 186, 212
    over_np[..., 3] = np.clip(OA * 255, 0, 255).astype(np.uint8)
    over_img = Image.fromarray(over_np, 'RGBA')
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB'), over_img

for frame in range(frame_count):
    bg, over = paint_frame(frame)
    bg.save(assets / f'base-rainfx-{frame + 1}.webp', 'WEBP', lossless=True, quality=100, method=4)
    over.save(assets / f'base-rainfxo-{frame + 1}.webp', 'WEBP', lossless=True, quality=100, method=4)
    print('saved', frame + 1)
