# -*- coding: utf-8 -*-
# gen_music.py의 torchaudio IO를 PyAV+wave로 교체 (torchcodec 불필요)
import io

p = "gen_music.py"
src = io.open(p, encoding="utf-8").read()

start = src.index("    import torchaudio")
end = src.index("    return out_wav, (n - f) / sr") + len("    return out_wav, (n - f) / sr")

new_block = '''    import av
    import numpy as np
    src = r"C:\\Work\\ComfyUI_windows_portable\\ComfyUI\\output\\" + fname
    container = av.open(src)
    stream = container.streams.audio[0]
    sr = stream.sample_rate
    frames = []
    for frame in container.decode(stream):
        frames.append(frame.to_ndarray())
    container.close()
    wav = np.concatenate(frames, axis=-1).astype(np.float32)
    if wav.ndim == 1:
        wav = wav[np.newaxis, :]
    if np.abs(wav).max() > 2.0:  # int16 스케일 디코딩 시 정규화
        wav = wav / 32768.0
    if wav.shape[0] > 2:
        wav = wav[:2]
    # 크로스페이드 루프: 앞부분 fade_sec을 버리고, 그 구간을 꼬리에 섞어 이음새를 없앰
    f = int(fade_sec * sr)
    body = wav[:, f:].copy()  # intro 제외
    n = body.shape[1]
    ramp_in = np.linspace(0, 1, f, dtype=np.float32)[np.newaxis, :]
    ramp_out = 1 - ramp_in
    tail = body[:, n - f:].copy()
    head = wav[:, :f]
    body[:, n - f:] = tail * ramp_out + head * ramp_in
    peak = np.abs(body).max()
    if peak > 0:
        body = body / peak * 0.89
    import wave as wavemod
    pcm = (body * 32767).astype(np.int16)
    if pcm.shape[0] == 1:
        pcm = np.concatenate([pcm, pcm], axis=0)
    interleaved = np.stack([pcm[0], pcm[1]], axis=1).flatten()
    with wavemod.open(out_wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(interleaved.tobytes())
    return out_wav, (n - f) / sr'''

src = src[:start] + new_block + src[end:]
io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("patched")
