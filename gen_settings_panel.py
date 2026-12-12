# -*- coding: utf-8 -*-
# 설정창 벙커 철판 터미널 베젤 생성 (760x550, CRT 화면은 비워 둔다)
# godot/assets/ui/settings-panel.png 로 저장한다.
from PIL import Image, ImageDraw
import os

W, H = 760, 550
C_OUTLINE = (14, 17, 15)
C_BASE = (32, 37, 34)
C_BEVEL = (54, 60, 55)
C_BEVEL_EDGE = (78, 86, 78)
C_FRAME = (24, 28, 25)
C_CRT = (10, 16, 14)
C_CRT_EDGE = (36, 48, 42)
C_SCAN = (6, 10, 8)
C_LED = (185, 42, 38)
C_LED_DARK = (15, 17, 16)


def bevel_rect(d, x0, y0, x1, y1, fill, edge, ew):
    # 바깥 1px, 안쪽 채움, 그 위에 테두리 ew px
    d.rectangle((x0, y0, x1, y1), fill=fill)
    for i in range(ew):
        d.rectangle((x0 + i, y0 + i, x1 - i, y1 - i), outline=edge, width=1)


def rivet(d, x, y):
    d.rectangle((x, y, x + 6, y + 6), fill=C_LED_DARK)
    d.rectangle((x + 1, y + 1, x + 5, y + 5), fill=C_LED)


def led_bar(d, x, y):
    # 3구 표시등: 10x9 셀(1px 테두리 + 8x7 발광), 6px 간격
    for i in range(3):
        cx = x + i * 16
        d.rectangle((cx, y, cx + 9, y + 8), fill=C_LED_DARK)
        d.rectangle((cx + 1, y + 1, cx + 8, y + 7), fill=C_LED)


def build(path):
    img = Image.new("RGB", (W, H), C_BASE)
    d = ImageDraw.Draw(img)

    # 바깥 4px 외곽선
    d.rectangle((0, 0, W - 1, H - 1), outline=C_OUTLINE, width=4)
    # 2px 베이스 여백(이미 배경색), 이너 베벨 2px 외곽 + 10px 판
    bevel_rect(d, 6, 6, W - 7, H - 7, C_BEVEL, C_BEVEL_EDGE, 2)
    # 이너 프레임: 3px 외곽선 + 채움
    bevel_rect(d, 18, 18, W - 19, H - 19, C_FRAME, C_OUTLINE, 3)

    # CRT 화면 (30,30)-(730,520): 2px 테두리 + 어두운 녹색 화면
    d.rectangle((30, 30, W - 31, H - 31), fill=C_CRT_EDGE)
    d.rectangle((32, 32, W - 33, H - 33), fill=C_CRT)
    # 4px 주사선
    for y in range(32, H - 32):
        if y % 4 == 0:
            d.line((32, y, W - 33, y), fill=C_SCAN)

    # 모서리 리벳 + 적색 표시등
    rivet(d, 10, 11)
    rivet(d, W - 17, 11)
    rivet(d, 10, H - 17)
    rivet(d, W - 17, H - 17)
    # 상단 중앙 3구 표시등
    led_bar(d, W // 2 - 21, 7)

    img.save(path)
    return img


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "godot/assets/ui/settings-panel.png")
    build(out)
    print("saved", out, Image.open(out).size)
