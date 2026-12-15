# -*- coding: utf-8 -*-
# 신규 초상화 13~22 발열/땀 변형 — img2img (동일인물 유지 + 증상 부여)
import sys, io, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
from gen_comfy import upload_image, queue, wait_done

DENOISE = 0.45
CFG = 2.5
STEPS = 8

BASE_DESC = "high-detail semi-pixel art, 16-bit RPG character illustration, anime-inspired face, painterly pixel art, bust portrait of the same person, post-apocalyptic survivor in a dark concrete doorway at night, muted colors"
NEG = "different person, distorted face, blurry, photograph, watermark, text, logo, chibi, extra limbs"

VARIANTS = {
    'fever': "flushed red feverish face, hot sick fever, reddened cheeks and forehead, slightly glossy tired eyes, same hairstyle same clothing same identity",
    'sweat': "sweating heavily, visible sweatdrops on forehead temples and cheeks, nervous sweaty face, damp hair strands, same hairstyle same clothing same identity",
}

def wf(ui, prompt, seed):
    return {
        "1": {"class_type": "UnetLoaderGGUF", "inputs": {"unet_name": "flux-2-klein-4b-Q4_K_M.gguf"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b_fp4_flux2.safetensors", "type": "flux2"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "10": {"class_type": "LoadImage", "inputs": {"image": ui}},
        "11": {"class_type": "VAEEncode", "inputs": {"pixels": ["10", 0], "vae": ["3", 0]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["2", 0]}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": NEG, "clip": ["2", 0]}},
        "7": {"class_type": "KSampler", "inputs": {
            "seed": seed, "steps": STEPS, "cfg": CFG, "sampler_name": "euler", "scheduler": "simple", "denoise": DENOISE,
            "model": ["1", 0], "positive": ["4", 0], "negative": ["5", 0], "latent_image": ["11", 0]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["3", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "variant"}},
    }

def main():
    src_dir = r'C:\Work\ZERONA19\godot\assets\portraits'
    jobs = []
    for gender in ['male', 'female']:
        for idx in range(13, 23):
            base = os.path.join(src_dir, 'portrait-%s-%d.png' % (gender, idx))
            if not os.path.exists(base):
                print('missing:', base, flush=True)
                continue
            for vname, vdesc in VARIANTS.items():
                out = os.path.join(src_dir, 'portrait-%s-%d-%s.png' % (gender, idx, vname))
                if os.path.exists(out):
                    continue
                jobs.append((base, out, vname, vdesc, gender, idx))
    print('jobs:', len(jobs), flush=True)
    done = 0
    for base, out, vname, vdesc, gender, idx in jobs:
        try:
            ui = upload_image(base)
            seed = 50000 + idx * 100 + (0 if vname == 'fever' else 1) + (0 if gender == 'male' else 5000)
            prompt = BASE_DESC + ', ' + vdesc
            pid = queue(wf(ui, prompt, seed))
            ok = wait_done(pid)
            if not ok: raise Exception('timeout')
            # SaveImage 결과를 찾아 이동 — wait_done이 바이너리를 돌려준다고 가정하지 않고 output에서 최신 파일 사용
            import glob, shutil
            outs = sorted(glob.glob(r'C:\Work\ComfyUI_windows_portable\ComfyUI\output\variant*.png'), key=os.path.getmtime)
            shutil.copy(outs[-1], out)
            done += 1
            print('[%d/%d] %s' % (done, len(jobs), os.path.basename(out)), flush=True)
        except Exception as e:
            print('fail', out, e, flush=True)
    print('VARIANTS DONE', flush=True)

main()
