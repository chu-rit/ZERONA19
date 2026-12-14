# -*- coding: utf-8 -*-
# pale 변형 하이브리드 파이프라인
# 1단계: AI 인페인팅 — 얼굴 구조(볼 볼륨, 광대/턱선)만 보정. 피부색은 건드리지 않음
# 2단계: 결정론적 피부색 보정 — HSV 변환으로 채도 감소+창백 아이보리화. 명암 구조 보존
import sys, io, os, glob, colorsys
if not getattr(sys.stdout, '_utf8_wrapped', False):
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
    sys.stdout._utf8_wrapped = True
sys.path.insert(0, '.')
from gen_comfy import upload_image, queue, wait_done
from PIL import Image, ImageDraw, ImageFilter

# ===== 파라미터 (조절은 여기만) =====
# 1단계 AI 구조 보정
INPAINT_DENOISE = 0.45
INPAINT_CFG = 2.5
INPAINT_SEED_BASE = 43000
# 2단계 피부색 보정
SAT_SCALE = 0.45       # 채도 배율 — 낮을수록 혈색 빠짐
VAL_COMPRESS = 0.82    # 명도 압축(1에 가까울수록 원본 명암 그대로, 낮을수록 밝아짐)
VAL_LIFT = 0.10        # 명도 바닥 리프트 — 창백함의 밝기
GRAY_MIX = 0.12        # 회색빛 혼합 강도 (0~1)
SKIN_HUE_MIN, SKIN_HUE_MAX = 0.03, 0.14   # 피부 판별 hue 범위
SKIN_SAT_MIN, SKIN_SAT_MAX = 0.12, 0.70
SKIN_VAL_MIN = 0.35

STRUCT_PROMPT = """pixel art portrait, 16-bit retro game style, Preserve the character's exact original facial expression and identity. Make only subtle structural changes: Reduce the fullness of the cheeks slightly. Make the cheekbones and jawline subtly more defined with soft natural shading. STRICTLY preserve: original eyebrows eyes nose mouth and facial expression, original skin tone and colors, original hairstyle and clothing. Do NOT change the skin color. This is a subtle structural adjustment only."""
STRUCT_NEG = "different person, distorted face, exaggerated expression, spots, marks, wrinkles, lines, creases, zombie, horror, bald, sad expression, worried expression, black dots, noise, pale skin, white patches, color change, text, watermark"

def make_face_mask(size):
    """구조 보정용 마스크 — 볼/턱/목 중심, 눈·눈썹·코·입 제외"""
    w, h = size
    m = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([w*0.31, h*0.13, w*0.69, h*0.56], fill=255)
    d.rectangle([w*0.41, h*0.48, w*0.59, h*0.62], fill=255)
    d.ellipse([w*0.30, h*0.24, w*0.49, h*0.42], fill=0)   # 왼쪽 눈+눈썹
    d.ellipse([w*0.51, h*0.24, w*0.70, h*0.42], fill=0)   # 오른쪽 눈+눈썹
    d.ellipse([w*0.44, h*0.32, w*0.56, h*0.48], fill=0)   # 코
    d.ellipse([w*0.42, h*0.46, w*0.58, h*0.56], fill=0)   # 입
    return m

def make_skin_region_mask(size):
    """피부색 보정용 마스크 — 얼굴 전체+목 (기능 보존은 피부색 판별이 담당)"""
    w, h = size
    m = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([w*0.28, h*0.05, w*0.72, h*0.58], fill=255)
    d.rectangle([w*0.40, h*0.45, w*0.60, h*0.62], fill=255)
    return m

def build_inpaint(ui, um, seed):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "10": {"class_type": "LoadImage", "inputs": {"image": ui}},
        "12": {"class_type": "LoadImage", "inputs": {"image": um}},
        "13": {"class_type": "ImageToMask", "inputs": {"image": ["12", 0], "channel": "red"}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "14": {"class_type": "SetLatentNoiseMask", "inputs": {"samples": ["11", 0], "mask": ["13", 0]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": STRUCT_PROMPT, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": STRUCT_NEG, "clip": ["2", 0]}},
        "7": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": 8, "cfg": INPAINT_CFG, "sampler_name": "euler", "scheduler": "simple", "denoise": INPAINT_DENOISE,
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["14", 0]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "palestruct"}},
    }

def is_skin(r, g, b):
    hh, ss, vv = colorsys.rgb_to_hsv(r/255.0, g/255.0, b/255.0)
    return SKIN_HUE_MIN < hh < SKIN_HUE_MAX and SKIN_SAT_MIN < ss < SKIN_SAT_MAX and vv > SKIN_VAL_MIN

def skin_tone_transform(im, region_mask):
    """피부 픽셀만 HSV 변환 — 명암 관계 보존, 단색 덮어쓰기 없음"""
    src = im.convert('RGB')
    out = src.copy()
    spx = src.load(); opx = out.load(); mpx = region_mask.load()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            if mpx[x, y] < 40:  # 마스크 바깥은 건드리지 않음
                continue
            r, g, b = spx[x, y]
            if not is_skin(r, g, b):
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r/255.0, g/255.0, b/255.0)
            # 채도 감소 + 회색빛 혼합(채도를 더 깎는 대신 hue를 중성으로)
            s2 = ss * SAT_SCALE * (1.0 - GRAY_MIX)
            # 명도: 압축+리프트 — 명암 비율 보존하면서 밝게
            v2 = vv * VAL_COMPRESS + VAL_LIFT
            v2 = min(1.0, v2)
            # hue는 유지하되 채도가 낮으니 자연히 아이보리로 읽힘
            r2, g2, b2 = colorsys.hsv_to_rgb(hh, s2, v2)
            # 마스크 경계 페더 — 마스크 강도 비율로 블렌드
            a = mpx[x, y] / 255.0
            opx[x, y] = (int(r + (r2*255 - r) * a),
                         int(g + (g2*255 - g) * a),
                         int(b + (b2*255 - b) * a))
    return out

if __name__ == "__main__":
    base_path = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/portraits/portrait-female-1.png"
    base = Image.open(base_path).convert('RGB')
    w, h = base.size

    # 1단계 — 구조 인페인팅
    fm = make_face_mask((w, h))
    fm.save('mask_struct.png')
    ui = upload_image(base_path)
    um = upload_image('mask_struct.png')
    pid = queue(build_inpaint(ui, um, INPAINT_SEED_BASE))
    ok = wait_done(pid)
    print("struct inpaint:", "done" if ok else "TIMEOUT/err", flush=True)
    if not ok:
        sys.exit(1)
    gen_path = sorted(glob.glob(r'C:\Work\ComfyUI_windows_portable\ComfyUI\output\palestruct*.png'))[-1]
    struct = Image.open(gen_path).convert('RGB').resize((w, h))

    # 2단계 — 결정론적 피부색 보정
    region = make_skin_region_mask((w, h)).filter(ImageFilter.GaussianBlur(2))
    final = skin_tone_transform(struct, region)

    # 비교 출력
    sheet = Image.new('RGB', (256*3, 256), (20,20,20))
    sheet.paste(base.resize((256,256), Image.NEAREST), (0,0))
    sheet.paste(struct.resize((256,256), Image.NEAREST), (256,0))
    sheet.paste(final.resize((256,256), Image.NEAREST), (512,0))
    sheet.save('d-hybrid-full.png')
    # 얼굴 확대
    cw0, ch0, cw1, ch1 = int(w*0.28), int(h*0.04), int(w*0.75), int(h*0.58)
    pw, ph = int((cw1-cw0)*2.6), int((ch1-ch0)*2.6)
    z = Image.new('RGB', (pw*3, ph), (20,20,20))
    for i, img in enumerate([base, struct, final]):
        z.paste(img.crop((cw0,ch0,cw1,ch1)).resize((pw,ph), Image.NEAREST), (pw*i, 0))
    z.save('d-hybrid-zoom.png')
    final.save('pale-final-test.png')
    print('saved: 원본/구조만/구조+톤')
