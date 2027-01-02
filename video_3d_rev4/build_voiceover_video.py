#!/usr/bin/env python3
"""Generate Indonesian neural TTS voice-over (edge-tts id-ID-ArdiNeural) synced frame-accurately
to all 15 construction stages of the Rev. 4 Railing 2 Lantai & Atap Monopitch 3D render,
mix with a subtle procedural studio background bed, and encode the final 1080p MP4."""

import asyncio
import math
import os
import struct
import subprocess
import wave
import edge_tts
import imageio_ffmpeg
import numpy as np

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
VOICE = "id-ID-ArdiNeural"
RATE = "+9%"

# (stage_id, n_frames_at_30fps, narration_text)
# Note: English loanwords written phonetically for natural id-ID-ArdiNeural pronunciation.
STAGES = [
    (0,  96, "Simulasi konstruksi reiling dua lantai dan atap monopich, diawali kondisi kontainer eksisting."),
    (1,  78, "Tahap satu: pemasangan umpak beton dan angkur kaki kontainer."),
    (2,  78, "Tahap dua: pendirian kolom pipa tiga inci dan kolom balkon."),
    (3,  96, "Tahap tiga: pemasangan balok tepi, aut-riger UNP, dan lantai balkon."),
    (4, 108, "Tahap empat: perakitan tangga baja dan bordes lantai satu hingga lantai dua."),
    (5, 108, "Tahap lima: pemasangan tiang reiling satu meter di tepi balkon dan tangga."),
    (6,  96, "Tahap enam: penyambungan hendrel atas dan rel pengaman menerus."),
    (7, 114, "Tahap tujuh: pengisian jeruji vertikal di seluruh bentang reiling."),
    (8,  84, "Tahap delapan: balok tumpuan atap WF seratus lima puluh di atas kontainer."),
    (9, 132, "Tahap sembilan: pemasangan delapan rangka kuda-kuda baja Tensyen-Prat."),
    (10, 84, "Tahap sepuluh: pemasangan kopel memanjang dan siku flai-breis."),
    (11, 90, "Tahap sebelas: sembilan jalur gording CNP seratus tepat di titik buhul."),
    (12, 96, "Tahap dua belas: ikatan angin silang tern-bakel dan sagrod dua belas milimeter."),
    (13, 138, "Tahap tiga belas: penutup atap spandek, lisplang, dan talang air hujan."),
    (14, 240, "Konstruksi selesai. Struktur reiling dua lantai, tangga baja, dan atap monopich V-enam Lait Revisi Empat terpasang lengkap."),
]


async def synth_all(out_dir: str):
    os.makedirs(out_dir, exist_ok=True)
    for sid, _, text in STAGES:
        mp3_path = os.path.join(out_dir, f"raw_{sid:02d}.mp3")
        wav_path = os.path.join(out_dir, f"vo_{sid:02d}.wav")
        comm = edge_tts.Communicate(text, VOICE, rate=RATE)
        await comm.save(mp3_path)
        # Convert to 48kHz mono float/16-bit PCM WAV & trim leading/trailing silence
        subprocess.run([
            FFMPEG, "-y", "-loglevel", "error", "-i", mp3_path,
            "-af", "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.03,"
                   "areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,areverse",
            "-ar", "48000", "-ac", "1", "-c:a", "pcm_s16le", wav_path
        ], check=True)


def read_wav_mono(path: str) -> np.ndarray:
    with wave.open(path, "rb") as wf:
        n = wf.getnframes()
        raw = wf.readframes(n)
    arr = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    return arr


def build_audio_and_concat(vo_dir: str, frames_dir: str, out_mp4: str):
    sr = 48000
    clips = []
    stage_durs = []
    print(f"{'Stage':>5} | {'Frames':>6} | {'Orig(s)':>7} | {'VO(s)':>6} | {'New(s)':>7} | {'EffFPS':>6}")
    print("-" * 52)
    for sid, n_frames, _ in STAGES:
        arr = read_wav_mono(os.path.join(vo_dir, f"vo_{sid:02d}.wav"))
        vo_s = len(arr) / sr
        orig_s = n_frames / 30.0
        lead_in = 0.18 if sid > 0 else 0.25
        tail_pad = 0.42 if sid < 14 else 1.20
        new_s = max(orig_s, lead_in + vo_s + tail_pad)
        eff_fps = n_frames / new_s
        print(f"{sid:5d} | {n_frames:6d} | {orig_s:7.2f} | {vo_s:6.2f} | {new_s:7.2f} | {eff_fps:6.1f}")
        clips.append((sid, n_frames, arr, lead_in, new_s))
        stage_durs.append(new_s)

    total_s = sum(stage_durs)
    total_samples = int(round(total_s * sr))
    print("-" * 52)
    print(f"Total duration: {total_s:.2f} s ({sum(x[1] for x in STAGES)} frames)")

    # 1. Assemble voice-over track (normalized per clip for consistent loudness)
    vo_track = np.zeros(total_samples, dtype=np.float32)
    stage_starts = []
    cursor_s = 0.0
    for sid, n_frames, arr, lead_in, new_s in clips:
        stage_starts.append(cursor_s)
        peak = float(np.max(np.abs(arr))) or 1.0
        norm_arr = arr * (0.82 / peak)
        start_idx = int(round((cursor_s + lead_in) * sr))
        end_idx = min(total_samples, start_idx + len(norm_arr))
        vo_track[start_idx:end_idx] += norm_arr[: end_idx - start_idx]
        cursor_s += new_s

    # 2. Subtle warm studio ambient pad + soft stage chime (-27 dB under voice)
    t = np.arange(total_samples, dtype=np.float32) / sr
    # Warm major-9th ambient drone (C3, G3, D4, E4) gently modulated
    freqs = [130.81, 196.00, 293.66, 329.63]
    amps = [0.40, 0.30, 0.18, 0.12]
    pad_L = np.zeros(total_samples, dtype=np.float32)
    pad_R = np.zeros(total_samples, dtype=np.float32)
    for k, (f, a) in enumerate(zip(freqs, amps)):
        lfo = 0.85 + 0.15 * np.sin(2 * math.pi * (0.07 + 0.02 * k) * t + k)
        pad_L += a * lfo * np.sin(2 * math.pi * f * t)
        pad_R += a * lfo * np.sin(2 * math.pi * (f * 1.0015) * t + 0.4 * k)
    # Soft stage-transition chime
    for s0 in stage_starts[1:]:
        idx0 = int(round(s0 * sr))
        n_ch = min(int(0.45 * sr), total_samples - idx0)
        if n_ch > 0:
            tc = np.arange(n_ch, dtype=np.float32) / sr
            env = np.exp(-tc * 9.0) * (1.0 - np.exp(-tc * 120.0))
            chime = 0.55 * env * (np.sin(2 * math.pi * 587.33 * tc) + 0.4 * np.sin(2 * math.pi * 880.0 * tc))
            pad_L[idx0:idx0 + n_ch] += chime
            pad_R[idx0:idx0 + n_ch] += chime

    # Fade in (0.8s) and fade out (1.8s) on background pad
    fi = int(0.8 * sr)
    fo = int(1.8 * sr)
    env_master = np.ones(total_samples, dtype=np.float32)
    env_master[:fi] = np.linspace(0.0, 1.0, fi, dtype=np.float32)
    env_master[-fo:] = np.linspace(1.0, 0.0, fo, dtype=np.float32)

    bg_gain = 0.038  # subtle, clean studio bed
    left = np.clip(vo_track + bg_gain * pad_L * env_master, -0.98, 0.98)
    right = np.clip(vo_track + bg_gain * pad_R * env_master, -0.98, 0.98)

    stereo_pcm = np.empty(total_samples * 2, dtype=np.int16)
    stereo_pcm[0::2] = (left * 32767.0).astype(np.int16)
    stereo_pcm[1::2] = (right * 32767.0).astype(np.int16)

    master_wav = os.path.join(vo_dir, "master_mix.wav")
    with wave.open(master_wav, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(stereo_pcm.tobytes())

    # 3. Write ffconcat file mapping exact per-stage duration across the 1,638 frames
    concat_path = os.path.join(vo_dir, "frames.ffconcat")
    frame_idx = 0
    with open(concat_path, "w") as cf:
        cf.write("ffconcat version 1.0\n")
        for sid, n_frames, _, _, new_s in clips:
            dt = new_s / n_frames
            for _ in range(n_frames):
                fpath = os.path.abspath(os.path.join(frames_dir, f"f_{frame_idx:05d}.jpg"))
                cf.write(f"file '{fpath}'\n")
                cf.write(f"duration {dt:.8f}\n")
                frame_idx += 1
        # Repeat last frame path per ffmpeg concat demuxer spec
        last_fpath = os.path.abspath(os.path.join(frames_dir, f"f_{frame_idx - 1:05d}.jpg"))
        cf.write(f"file '{last_fpath}'\n")

    assert frame_idx == 1638, f"Expected 1638 frames, got {frame_idx}"

    # 4. Encode final 1080p H.264 + AAC MP4
    subprocess.run([
        FFMPEG, "-y", "-loglevel", "error",
        "-f", "concat", "-safe", "0", "-i", concat_path,
        "-i", master_wav,
        "-vf", "fps=30,scale=in_range=pc:out_range=tv,format=yuv420p",
        "-c:v", "libx264", "-preset", "slow", "-crf", "22", "-color_range", "tv",
        "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
        "-shortest", "-movflags", "+faststart",
        out_mp4
    ], check=True)
    print(f"[OK] Encoded {out_mp4} ({os.path.getsize(out_mp4) / (1024*1024):.2f} MiB)")


if __name__ == "__main__":
    base = os.path.dirname(os.path.abspath(__file__))
    vo_dir = os.path.join(base, "vo")
    frames_dir = os.path.join(base, "frames")
    out_mp4 = os.path.join(base, "Video_Simulasi_Konstruksi_3D_Railing_Atap_V6_Rev4.mp4")
    asyncio.run(synth_all(vo_dir))
    build_audio_and_concat(vo_dir, frames_dir, out_mp4)
