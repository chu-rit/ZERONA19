from PIL import Image
from pathlib import Path

# Door-open transition frames, assembled from the painting's own door panels.
# Opening rect measured on title-base-clean.png: x 633-779, y 336-425, seam x 706.
# Each door step sits on the matching rain frame so rain/lamp keep animating.
assets = Path(r'C:\Work\ZERONA19\assets\title')

ox, oy, ox2, oy2 = 633, 336, 779, 425
seam = 706
oh = oy2 - oy
leaf_w = seam - ox

# ease-out sliding: slow unlock, then parting, accelerating slightly at the end
offsets = [1, 3, 8, 16, 28, 43, 59, 76]

for i, o in enumerate(offsets, 1):
    base = Image.open(assets / f'title-frame-{i}.webp').convert('RGB')
    left_leaf = base.crop((ox, oy, seam, oy2))
    right_leaf = base.crop((seam, oy, ox2, oy2))
    frame = base.copy()
    frame.paste((0, 0, 0), (ox, oy, ox2, oy2))
    if leaf_w - o > 0:
        frame.paste(left_leaf.crop((o, 0, leaf_w, oh)), (ox, oy))
        frame.paste(right_leaf.crop((0, 0, leaf_w - o, oh)), (seam + o, oy))
    frame.save(assets / f'door-frame-{i}.webp', 'WEBP', lossless=True, quality=100, method=4)

print('door frames baked on advancing rain frames')
