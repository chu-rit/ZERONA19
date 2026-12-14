# 경비실 스프라이트 추출: bg에서 크롭 + 폴리곤 마스크 (배경 동일 픽셀 위에 올라가므로 마스크는 하이라이트 범위용)
import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from PIL import Image, ImageDraw, ImageFilter

im = Image.open('godot/assets/base/base-bg-empty.png').convert('RGBA')
crop_box = (0, 560, 420, 941)
c = im.crop(crop_box)

# 건물 + 슬래브 실루엣 폴리곤 (크롭 좌표)
poly = [
    (150, 56),   # 지붕 뒤 꼭짓점
    (297, 128),  # 지붕 오른쪽
    (297, 240),  # 오른쪽 벽 아래
    (330, 258),  # 슬래브 오른쪽 끝
    (255, 300),  # 슬래브 앞-오른쪽
    (90, 348),   # 슬래브 앞 꼭짓점
    (0, 300),    # 슬래브 앞-왼쪽
    (5, 250),    # 왼쪽 벽 아래
    (8, 148),    # 지붕 왼쪽
]
mask = Image.new('L', c.size, 0)
d = ImageDraw.Draw(mask)
d.polygon(poly, fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(2))
import numpy as np
a = np.asarray(c).astype(np.float32)
a[..., :3] *= 0.88  # 기지 뷰 딤(12%)과 일치시켜 배경과 무근단
c = Image.fromarray(a.astype('uint8'), 'RGBA')
c.putalpha(mask)
c.save('godot/assets/base/keyed/checkpoint.png')

# 검증: 원본 bg 위에 30% 밝게 합성
test = im.copy()
bright = c.copy()
px = bright.load()
from PIL import ImageEnhance
b2 = ImageEnhance.Brightness(bright.convert('RGB')).enhance(1.35)
b2.putalpha(mask)
test.alpha_composite(b2, (crop_box[0], crop_box[1]))
test.crop((0, 500, 500, 941)).save('tmp_checkpoint_test.png')
print('ok')
