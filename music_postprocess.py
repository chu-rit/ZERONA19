# -*- coding: utf-8 -*-
# ComfyUI 출력 flac → 루프 크로스페이드 + 정규화 → wav (gen_music.generate의 후처리부 재사용)
import sys, io, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
sys.path.insert(0, r'C:\Work\ZERONA19')
import av
import numpy as np
import wave as wavemod

def postprocess(src_flac, out_wav, fade_sec=8.0):
    container = av.open(src_flac)
    stream = container.streams.audio[0]
    sr = stream.sample_rate
    frames = [f.to_ndarray() for f in container.decode(stream)]
    container.close()
    wav = np.concatenate(frames, axis=-1).astype(np.float32) / 32768.0
    if wav.shape[0] == 1:
        inter = wav[0]
        n = inter.shape[0] // 2 * 2
        wav = np.stack([inter[0:n:2], inter[1:n:2]])
    f = int(fade_sec * sr)
    body = wav.copy()
    n = body.shape[1]
    ramp_in = np.linspace(0, 1, f, dtype=np.float32)[np.newaxis, :]
    ramp_out = 1 - ramp_in
    tail = body[:, n - f:].copy()
    head = wav[:, :f]
    body[:, n - f:] = tail * ramp_out + head * ramp_in
    peak = np.abs(body).max()
    if peak > 0:
        body = body / peak * 0.89
    pcm = (body * 32767).astype(np.int16)
    if pcm.shape[0] == 1:
        pcm = np.concatenate([pcm, pcm], axis=0)
    interleaved = np.stack([pcm[0], pcm[1]], axis=1).flatten()
    with wavemod.open(out_wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(interleaved.tobytes())
    return out_wav, (n - f) / sr

if __name__ == "__main__":
    # 완료된 sa3 flac을 시간순으로 후보와 매칭
    outdir = r"C:\Work\ComfyUI_windows_portable\ComfyUI\output"
    flacs = sorted((f for f in os.listdir(outdir) if f.endswith(".flac")), key=lambda f: os.path.getmtime(os.path.join(outdir, f)))
    today = [f for f in flacs if os.path.getmtime(os.path.join(outdir, f)) > os.path.getmtime(outdir) - 86400]
    for i, f in enumerate(today[-3:] if len(today) >= 3 else today, 1):
        out = r"C:\Work\ZERONA19\music\bgm-cand-%d.wav" % i
        path, secs = postprocess(os.path.join(outdir, f), out)
        print("done: %s <- %s (loop %.0fs)" % (path, f, secs))
    print("postprocess complete")
