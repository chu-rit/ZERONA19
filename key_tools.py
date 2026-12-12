# -*- coding: utf-8 -*-
# 배경 투명화: 모서리 색을 샘플링해 그 색과 가까운 픽셀을 가장자리부터 제거
import os
from PIL import Image
from collections import deque

def keyout(src, dst):
    img = Image.open(src).convert("RGBA")
    w, h = img.size
    px = img.load()
    # 모서리 4점의 평균을 배경색으로
    corners = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    bg = [sum(c[i] for c in corners) // 4 for i in range(3)]
    def is_bg(p):
        return (abs(p[0] - bg[0]) + abs(p[1] - bg[1]) + abs(p[2] - bg[2])) < 130
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h:
            continue
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if not is_bg(px[x, y]):
            continue
        px[x, y] = (0, 0, 0, 0)
        q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    img.save(dst)
    print("keyed", os.path.basename(dst), "bg", bg, flush=True)

src_dir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
dst_dir = r"C:\Work\ZERONA19\godot\assets\icons"
for key in ["tool-thermometer", "tool-bp", "tool-spo2", "res-food", "res-ingredient", "res-medsupply", "res-cure"]:
    cands = sorted(f for f in os.listdir(src_dir) if f.startswith(key + "_") and f.endswith(".png"))
    if not cands:
        print("missing", key, flush=True)
        continue
    keyout(os.path.join(src_dir, cands[-1]), os.path.join(dst_dir, key + ".png"))
print("all keyed")
