"""Verify generated WAV clips (RMS, peak, clipping, DC offset, duration) and render waveform sheet."""
import glob
import math
import os
import sys
import wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont


def analyze_wav(path: str) -> dict:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
        n_frames = wf.getnframes()
        raw = wf.readframes(n_frames)
    if sw != 2:
        raise ValueError(f"{path}: expected 16-bit PCM, got {sw*8}-bit")
    samples = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        samples = samples.reshape(-1, ch).mean(axis=1)
    dur = n_frames / float(sr)
    rms = float(np.sqrt(np.mean(samples ** 2))) if len(samples) else 0.0
    rms_db = 20.0 * math.log10(max(rms, 1e-9))
    peak = float(np.max(np.abs(samples))) if len(samples) else 0.0
    dc = float(np.mean(samples)) if len(samples) else 0.0
    clipped_pct = float(np.mean(np.abs(samples) >= 0.999) * 100.0) if len(samples) else 0.0
    ok = (dur >= 0.05) and (rms_db > -45.0) and (peak <= 0.999) and (clipped_pct < 0.5) and (abs(dc) < 0.02)
    return {
        "name": os.path.basename(path),
        "dur": dur,
        "rms_db": rms_db,
        "peak": peak,
        "dc": dc,
        "clipped_pct": clipped_pct,
        "samples": samples,
        "ok": ok,
    }


def draw_waveforms(results: list, out_path: str) -> None:
    cols = 3
    rows = math.ceil(len(results) / cols)
    cell_w, cell_h, pad = 400, 130, 10
    img = Image.new("RGB", (cols * cell_w + (cols + 1) * pad, rows * cell_h + (rows + 1) * pad), (14, 16, 20))
    draw = ImageDraw.Draw(img)
    font = ImageFont.load_default()
    for i, r in enumerate(results):
        x0 = pad + (i % cols) * (cell_w + pad)
        y0 = pad + (i // cols) * (cell_h + pad)
        draw.rectangle([x0, y0, x0 + cell_w, y0 + cell_h], fill=(24, 28, 34), outline=(55, 65, 80))
        color = (90, 220, 130) if r["ok"] else (240, 80, 80)
        draw.text((x0 + 8, y0 + 6), f"{r['name']} | {r['dur']:.2f}s | {r['rms_db']:.1f}dB | pk:{r['peak']:.2f}", fill=color, font=font)
        s = r["samples"]
        mid_y = y0 + 78
        if len(s) > 0:
            bins = cell_w - 16
            step = max(1, len(s) // bins)
            for bx in range(bins):
                chunk = s[bx * step:(bx + 1) * step]
                if len(chunk) == 0:
                    break
                lo = int(mid_y - float(np.max(chunk)) * 42)
                hi = int(mid_y - float(np.min(chunk)) * 42)
                draw.line([(x0 + 8 + bx, lo), (x0 + 8 + bx, hi)], fill=(120, 195, 255))
    img.save(out_path)
    print(f"WAVEFORMS_SAVED: {out_path}")


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: verify_audio.py <audio_dir>")
        return 1
    wavs = sorted(glob.glob(os.path.join(sys.argv[1], "*.wav")))
    if not wavs:
        print("ERROR: no .wav files found!")
        return 1
    results = [analyze_wav(w) for w in wavs]
    all_ok = all(r["ok"] for r in results)
    for r in results:
        status = "OK" if r["ok"] else "FAIL"
        print(f"[{status}] {r['name']}: dur={r['dur']:.2f}s rms={r['rms_db']:.1f}dBFS peak={r['peak']:.3f} dc={r['dc']:.4f} clip={r['clipped_pct']:.2f}%")
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    qa_dir = os.path.join(repo_root, "qa_artifacts")
    os.makedirs(qa_dir, exist_ok=True)
    out_img = os.path.join(qa_dir, "audio_waveforms.png")
    draw_waveforms(results, out_img)
    if all_ok and len(results) >= 14:
        print(f"AUDIO_ALL_PASS ({len(results)} clips)")
        return 0
    print(f"AUDIO_FAIL (count={len(results)}, all_ok={all_ok})")
    return 1


if __name__ == "__main__":
    sys.exit(main())
