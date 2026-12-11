"""Extract, downsample (22050Hz 16-bit mono), warm-filter, and normalize real horror WAVs from SpellTech packages."""
import os
import subprocess
import sys
import tarfile
import tempfile
import wave
from pathlib import Path
import numpy as np

CACHE_DIR = Path(r"D:\_SpellTechPipeline\cache")
OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"
SAMPLE_RATE = 22050

# Map output WAV filename -> (unitypackage substring, internal asset path substring, max_dur_sec, target_peak, crossfade_loop)
SOURCES = {
    # Core replacement foley WAVs (replaces synthetic waves in AudioSynth.clips)
    "footstep.wav": ("FPS Engine", "wood_Footstep01.wav", 0.42, 0.82, False),
    "wet_footstep.wav": ("FPS Engine", "mud_Footstep01.wav", 0.50, 0.86, False),
    "iron_door_creak.wav": ("FPS Engine", "doorOpeningSFX.wav", 1.25, 0.85, False),
    "switch_click.wav": ("FPS Engine", "FlashLightTurnOn.wav", 0.28, 0.84, False),
    "lighter_flick.wav": ("FPS Engine", "FlashLightTurnOff.wav", 0.30, 0.82, False),
    "match_strike.wav": ("RPG Magic Sound", "RPG3_FireMagic_LightImpact01.wav", 0.75, 0.84, False),
    "breaker_clunk.wav": ("RPG Magic Sound", "RPG3_ElectricMagic_SparkImpact03.wav", 0.85, 0.88, False),
    "tube_flicker.wav": ("RPG Magic Sound", "RPG3_ElectricMagic_SparkProjectile01.wav", 0.55, 0.80, False),
    "water_pour.wav": ("RPG Magic Sound", "RPG3_WaterMagicBubble_Impact01.wav", 1.35, 0.84, False),
    "jumpscare_burst.wav": ("RPG Magic Sound", "RPG3_DarkMagic_VoiceImpact02v2.wav", 1.65, 0.92, False),
    "neg_coord_screech.wav": ("RPG Magic Sound", "RPG3_DarkMagic3_EvilSpiritCast01v3_VoicesOnly.wav", 1.60, 0.88, False),

    # Dedicated Multi-Layer Horror & Ambient Bank (AudioSynth.horror_bank)
    "ambient_pipes.wav": ("Tension - Ambient", "Loose_Pipes.wav", 7.50, 0.72, True),
    "ambient_occult.wav": ("Tension - Ambient", "The_Occult.wav", 7.50, 0.72, True),
    "ambient_wind.wav": ("Tension - Ambient", "Winds_of_Uncertainty.wav", 7.50, 0.70, True),
    "tension_drone.wav": ("Tension - Ambient", "Scent_of_Death.wav", 6.50, 0.74, True),
    "scare_sub_01.wav": ("RPG Magic Sound", "RPG3_DarkMagic3_HeavyImpactCrit03.wav", 1.50, 0.93, False),
    "scare_sub_02.wav": ("RPG Magic Sound", "RPG3_GenericMisc_LowBoom02.wav", 1.60, 0.92, False),
    "scare_shriek_01.wav": ("RPG Magic Sound", "RPG3_DarkMagicMisc_VoiceAgony02.wav", 1.60, 0.91, False),
    "scare_shriek_02.wav": ("RPG Magic Sound", "RPG3_DarkMagic3_EvilSpiritCast01v3_VoicesOnly.wav", 1.75, 0.90, False),
    "scare_shriek_03.wav": ("RPG Magic Sound", "RPG3_DarkMagicEpic_MonsterRoar01.wav", 1.65, 0.91, False),
    "scare_crunch_01.wav": ("RPG Magic Sound", "RPG3_IceMagic2_HeavyImpact02.wav", 1.10, 0.89, False),
    "scare_crunch_02.wav": ("RPG Magic Sound", "RPG3_ElectricMagic2_HeavyImpact01.wav", 1.20, 0.89, False),
    "drowned_hiss.wav": ("RPG Magic Sound", "RPG3_MONSTER_Hurt02.wav", 1.15, 0.88, False),
    "puddle_bubble.wav": ("RPG Magic Sound", "RPG3_WaterMagicBubble_Impact01.wav", 1.20, 0.84, False),
    "puddle_splash.wav": ("RPG Magic Sound", "RPG3_WaterMagic2_HeavyImpact02.wav", 1.30, 0.88, False),
    "ghost_whisper.wav": ("RPG Magic Sound", "RPG3_DarkMagic_DebuffVoices01.wav", 2.10, 0.84, False),
}


def find_package(pkg_sub: str) -> Path:
    for p in sorted(CACHE_DIR.glob("*.unitypackage")):
        if pkg_sub.lower() in p.name.lower():
            return p
    raise FileNotFoundError(f"Missing cached package matching '{pkg_sub}' in {CACHE_DIR}")


def extract_needed_blobs(tmp_dir: Path) -> dict:
    by_pkg: dict[str, list[tuple[str, str]]] = {}
    for out_name, (pkg_sub, asset_sub, _, _, _) in SOURCES.items():
        by_pkg.setdefault(pkg_sub, []).append((out_name, asset_sub.lower()))

    extracted: dict[str, Path] = {}
    for pkg_sub, targets in by_pkg.items():
        up_path = find_package(pkg_sub)
        print(f"Scanning {up_path.name}...")
        guid_to_path: dict[str, str] = {}
        with tarfile.open(up_path, "r:gz") as tf:
            members = tf.getmembers()
            by_name = {m.name: m for m in members}
            for m in members:
                if m.name.endswith("/pathname"):
                    guid = m.name.split("/")[0]
                    f = tf.extractfile(m)
                    if f:
                        p = f.read().decode("utf-8", "ignore").strip().splitlines()[0]
                        guid_to_path[guid] = p
            for out_name, asset_sub in targets:
                matched_guid = None
                for guid, p in guid_to_path.items():
                    if asset_sub in p.lower():
                        matched_guid = guid
                        break
                if not matched_guid:
                    raise RuntimeError(f"Could not find '{asset_sub}' inside {up_path.name}")
                asset_member = by_name.get(f"{matched_guid}/asset")
                if asset_member is None:
                    raise RuntimeError(f"Missing asset blob for {asset_sub}")
                raw_out = tmp_dir / f"raw_{out_name}"
                with tf.extractfile(asset_member) as src_f:
                    raw_out.write_bytes(src_f.read())
                extracted[out_name] = raw_out
    return extracted


def process_and_normalize(raw_path: Path, out_path: Path, max_dur: float, target_peak: float, loop_xfade: bool) -> None:
    tmp_wav = raw_path.with_suffix(".conv.wav")
    # Use ffmpeg for clean resampling to 22050 Hz mono + warm 8200Hz lowpass & 32Hz DC-blocking highpass
    af = "highpass=f=32,lowpass=f=8200"
    start_offset = "0.35" if loop_xfade else "0.0"
    dur_arg = str(max_dur + (0.6 if loop_xfade else 0.0))
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-ss", start_offset, "-i", str(raw_path),
        "-t", dur_arg, "-ac", "1", "-ar", str(SAMPLE_RATE),
        "-af", af, "-sample_fmt", "s16", str(tmp_wav),
    ]
    subprocess.run(cmd, check=True)

    with wave.open(str(tmp_wav), "rb") as wf:
        raw_pcm = wf.readframes(wf.getnframes())
    samples = np.frombuffer(raw_pcm, dtype=np.int16).astype(np.float32) / 32768.0

    # Trim leading digital dead-air for crisp one-shots
    if not loop_xfade and len(samples) > 400:
        nz = np.where(np.abs(samples) > 0.008)[0]
        if len(nz) > 0 and nz[0] > 60:
            samples = samples[max(0, int(nz[0]) - 40):]

    target_n = int(max_dur * SAMPLE_RATE)
    if loop_xfade and len(samples) > target_n + 400:
        xf = min(int(0.5 * SAMPLE_RATE), len(samples) - target_n)
        head = samples[:xf].copy()
        body = samples[xf:xf + target_n].copy()
        alpha = np.linspace(0.0, 1.0, xf, dtype=np.float32)
        body[-xf:] = body[-xf:] * (1.0 - alpha) + head * alpha
        samples = body
    elif len(samples) > target_n:
        samples = samples[:target_n].copy()
        fade_n = min(int(0.06 * SAMPLE_RATE), len(samples) // 4)
        if fade_n > 8:
            samples[-fade_n:] *= np.linspace(1.0, 0.0, fade_n, dtype=np.float32)

    # Remove DC offset & soft-compress extreme spikes before clean peak normalization
    samples -= float(np.mean(samples))
    rms = float(np.sqrt(np.mean(samples ** 2))) if len(samples) else 0.0
    if rms < 0.02 and len(samples) > 0:
        samples = np.tanh(samples * 2.4)
        samples -= float(np.mean(samples))

    peak = float(np.max(np.abs(samples))) if len(samples) else 1.0
    if peak > 1e-6:
        samples = samples * (target_peak / peak)
    samples -= float(np.mean(samples))
    samples = np.clip(samples, -0.97, 0.97)

    pcm16 = (samples * 32767.0).astype(np.int16)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm16.tobytes())


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        tmp_dir = Path(td)
        extracted = extract_needed_blobs(tmp_dir)
        for out_name, (_, _, max_dur, target_peak, loop_xfade) in SOURCES.items():
            process_and_normalize(extracted[out_name], OUT_DIR / out_name, max_dur, target_peak, loop_xfade)
            print(f"BUILT: assets/audio/{out_name}")
    print(f"REAL_HORROR_AUDIO_DONE ({len(SOURCES)} WAV files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
