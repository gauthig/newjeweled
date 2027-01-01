"""
Jewel Cascade - Original Studio Audio & Music Synthesizer
Generates all original sound effects (crystalline chimes, cascades, special blasts,
UI taps) and seamless looping background music tracks (Classic, Zen, Blitz)
as crisp, warm stereo WAV assets with zero external dependencies beyond NumPy.
"""
import math
import os
import wave
import numpy as np

SFX_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "music")
os.makedirs(SFX_DIR, exist_ok=True)
os.makedirs(MUSIC_DIR, exist_ok=True)

SR_SFX = 44100
SR_MUSIC = 24000


def save_wav(path, audio, sr):
    """Save float32 mono or stereo (-1..1) array to 16-bit PCM WAV."""
    audio = np.asarray(audio, dtype=np.float32)
    if audio.ndim == 1:
        audio = np.stack([audio, audio], axis=-1)
    # Soft limiter for clean commercial headroom
    audio = np.tanh(audio * 0.95) * 0.92
    pcm = (np.clip(audio, -1.0, 1.0) * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    print(f"Saved {os.path.basename(path)} ({len(audio)/sr:.2f}s)")


def midi_to_hz(m):
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def crystal_bell(freq, dur, sr=SR_SFX, brightness=1.0, attack=0.004):
    """Pure, luminous gemstone bell/celesta voice with inharmonic crystal shimmer."""
    n = int(dur * sr)
    t = np.arange(n, dtype=np.float32) / sr
    env = np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-t * (5.2 / max(dur, 0.15)))
    # Fundamental + octave + crystal bell overtones
    sig = (
        1.00 * np.sin(2 * math.pi * freq * t)
        + 0.42 * brightness * np.sin(2 * math.pi * freq * 2.0 * t) * np.exp(-t * 8.0)
        + 0.22 * brightness * np.sin(2 * math.pi * freq * 3.005 * t) * np.exp(-t * 14.0)
        + 0.12 * brightness * np.sin(2 * math.pi * freq * 5.02 * t) * np.exp(-t * 22.0)
    )
    return sig * env * 0.45


def soft_pad_chord(freqs, dur, sr=SR_MUSIC, amp=0.14):
    """Lush detuned warm velvet synth pad with gentle attack/release envelope."""
    n = int(dur * sr)
    t = np.arange(n, dtype=np.float32) / sr
    att = np.minimum(t / (dur * 0.22), 1.0)
    rel = np.minimum((dur - t) / (dur * 0.28), 1.0)
    env = np.sin(att * math.pi * 0.5) * np.sin(rel * math.pi * 0.5)
    left = np.zeros(n, dtype=np.float32)
    right = np.zeros(n, dtype=np.float32)
    for idx, f in enumerate(freqs):
        # Slight stereo chorus detune
        d = 1.003 + idx * 0.0005
        w_l = 0.65 * np.sin(2 * math.pi * f * t) + 0.22 * np.sin(2 * math.pi * f * 2.0 * t) * 0.4 + 0.18 * np.sin(2 * math.pi * (f * d) * t)
        w_r = 0.65 * np.sin(2 * math.pi * (f / d) * t) + 0.22 * np.sin(2 * math.pi * f * 2.0 * t) * 0.4 + 0.18 * np.sin(2 * math.pi * f * t)
        left += w_l
        right += w_r
    norm = amp / max(len(freqs), 1)
    return np.stack([left * env * norm, right * env * norm], axis=-1)


def harp_note(freq, dur, sr=SR_MUSIC, amp=0.22):
    """Warm plucked harp / glass celesta tone."""
    n = int(dur * sr)
    t = np.arange(n, dtype=np.float32) / sr
    env = np.minimum(t / 0.006, 1.0) * np.exp(-t * 2.8)
    sig = (
        1.00 * np.sin(2 * math.pi * freq * t)
        + 0.36 * np.sin(2 * math.pi * freq * 2.0 * t) * np.exp(-t * 6.5)
        + 0.16 * np.sin(2 * math.pi * freq * 3.0 * t) * np.exp(-t * 11.0)
        + 0.08 * np.sin(2 * math.pi * freq * 4.0 * t) * np.exp(-t * 16.0)
    )
    return sig * env * amp


def add_stereo_reverb(stereo, sr, decay=0.35):
    """Clean multi-tap Schroeder-style stereo delay shimmer for lush space."""
    out = stereo.copy()
    taps = [(0.043, 0.26), (0.079, 0.20), (0.131, 0.15), (0.197, 0.10)]
    n = len(stereo)
    for dt, gain in taps:
        d = int(dt * sr)
        if d < n:
            # Cross-channel ping-pong shimmer
            out[d:, 0] += stereo[: n - d, 1] * (gain * decay)
            out[d:, 1] += stereo[: n - d, 0] * (gain * decay)
    return out


def mix_at(buf, clip, start_sample, pan=0.0):
    """Mix mono or stereo clip into stereo buffer with wrap-around for seamless loops."""
    n_buf = len(buf)
    if clip.ndim == 1:
        gl = math.cos((pan + 1.0) * math.pi * 0.25)
        gr = math.sin((pan + 1.0) * math.pi * 0.25)
        clip = np.stack([clip * gl, clip * gr], axis=-1)
    n_clip = len(clip)
    end = start_sample + n_clip
    if end <= n_buf:
        buf[start_sample:end] += clip
    else:
        first = n_buf - start_sample
        buf[start_sample:] += clip[:first]
        rem = n_clip - first
        buf[:rem] += clip[first:first + min(rem, n_buf)]


def generate_sfx():
    rng = np.random.default_rng(42)

    # 1. Select gem - crisp glass tap
    s = crystal_bell(midi_to_hz(84), 0.14, brightness=0.8) * 0.65
    save_wav(os.path.join(SFX_DIR, "sfx_select.wav"), s, SR_SFX)

    # 2. UI click - refined glass button tap
    s = crystal_bell(midi_to_hz(79), 0.11, brightness=0.65) * 0.6
    save_wav(os.path.join(SFX_DIR, "sfx_ui_click.wav"), s, SR_SFX)

    # 3. Swap whoosh - silky resonant pitch glide + tiny crystal click
    n = int(0.16 * SR_SFX)
    t = np.arange(n, dtype=np.float32) / SR_SFX
    freq = 420.0 + 380.0 * np.sin(t / 0.16 * math.pi)
    phase = 2.0 * math.pi * np.cumsum(freq) / SR_SFX
    env = np.sin(t / 0.16 * math.pi) ** 1.4
    noise = rng.normal(0, 1, n).astype(np.float32)
    # Smooth noise gently
    noise = np.convolve(noise, np.ones(12, dtype=np.float32) / 12.0, mode="same")
    swap = (np.sin(phase) * 0.25 + noise * 0.16) * env
    save_wav(os.path.join(SFX_DIR, "sfx_swap.wav"), swap, SR_SFX)

    # 4. Invalid swap - soft muted double thud
    n = int(0.24 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    for idx, (st, f) in enumerate([(0.0, 210.0), (0.095, 165.0)]):
        dur = 0.11
        k = int(dur * SR_SFX)
        tk = np.arange(k, dtype=np.float32) / SR_SFX
        thud = np.sin(2 * math.pi * (f * np.exp(-tk * 4.5)) * tk) * np.exp(-tk * 22.0) * 0.55
        mix_at(buf, thud, int(st * SR_SFX), pan=0.0)
    save_wav(os.path.join(SFX_DIR, "sfx_invalid.wav"), buf, SR_SFX)

    # 5. Match / Cascade chimes 1..8 (ascending Lydian crystal arpeggios!)
    # C5, D5, E5, F#5, G5, A5, B5, C6
    scale_midi = [72, 74, 76, 78, 79, 81, 83, 84]
    for step, root in enumerate(scale_midi, start=1):
        n = int(0.55 * SR_SFX)
        buf = np.zeros((n, 2), dtype=np.float32)
        notes = [root, root + 4, root + 7]
        if step >= 4:
            notes.append(root + 12)
        for j, m in enumerate(notes):
            b = crystal_bell(midi_to_hz(m), 0.42, brightness=0.85 + step * 0.08) * (0.55 + step * 0.04)
            pan = (j - 1.0) * 0.35
            mix_at(buf, b, int(j * 0.036 * SR_SFX), pan=pan)
        buf = add_stereo_reverb(buf, SR_SFX, decay=0.42)
        save_wav(os.path.join(SFX_DIR, f"sfx_match_{step}.wav"), buf, SR_SFX)

    # 6. Special jewel created - shimmering celestial bloom
    n = int(0.85 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    for j, m in enumerate([72, 76, 79, 83, 88, 91]):
        b = crystal_bell(midi_to_hz(m), 0.58, brightness=1.25) * 0.5
        mix_at(buf, b, int(j * 0.042 * SR_SFX), pan=(j - 2.5) * 0.25)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.55)
    save_wav(os.path.join(SFX_DIR, "sfx_special_create.wav"), buf, SR_SFX)

    # 7. Flame Jewel explosion - warm punchy bass boom + crystal shatter crackle
    n = int(0.75 * SR_SFX)
    t = np.arange(n, dtype=np.float32) / SR_SFX
    sub_f = 150.0 * np.exp(-t * 6.5) + 38.0
    sub = np.sin(2 * math.pi * np.cumsum(sub_f) / SR_SFX) * np.exp(-t * 5.2) * 0.72
    noise = rng.normal(0, 1, n).astype(np.float32)
    # Warm low-passed crackle
    roar = np.convolve(noise, np.ones(18, dtype=np.float32) / 18.0, mode="same") * np.exp(-t * 4.8) * 0.55
    buf = np.stack([sub + roar, sub + np.roll(roar, 120)], axis=-1)
    for j, m in enumerate([79, 84, 88]):
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.35, brightness=1.1) * 0.35, int((0.02 + j * 0.03) * SR_SFX), pan=(j - 1) * 0.4)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.4)
    save_wav(os.path.join(SFX_DIR, "sfx_flame.wav"), buf, SR_SFX)

    # 8. Lightning Jewel - electric plasma arc zap + resonant shimmer
    n = int(0.72 * SR_SFX)
    t = np.arange(n, dtype=np.float32) / SR_SFX
    zap_f = 1600.0 * np.exp(-t * 7.5) + 180.0 + 90.0 * np.sin(2 * math.pi * 65.0 * t)
    zap = np.tanh(np.sin(2 * math.pi * np.cumsum(zap_f) / SR_SFX) * 2.4) * np.exp(-t * 5.5) * 0.48
    crackle = rng.normal(0, 1, n).astype(np.float32) * (np.sin(2 * math.pi * 42.0 * t) ** 2) * np.exp(-t * 6.0) * 0.32
    buf = np.stack([zap + crackle, zap * 0.92 + np.roll(crackle, 90)], axis=-1)
    for j, m in enumerate([86, 91, 95]):
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.38, brightness=1.3) * 0.32, int(j * 0.035 * SR_SFX), pan=(j - 1) * 0.5)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.45)
    save_wav(os.path.join(SFX_DIR, "sfx_lightning.wav"), buf, SR_SFX)

    # 9. Rainbow Jewel - prismatic cascading harp glissando + beam resonance
    n = int(1.15 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    gliss = [67, 71, 74, 76, 79, 83, 86, 88, 91, 95, 98]
    for j, m in enumerate(gliss):
        b = crystal_bell(midi_to_hz(m), 0.65, brightness=1.35) * 0.42
        mix_at(buf, b, int(j * 0.048 * SR_SFX), pan=math.sin(j * 0.8) * 0.7)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.65)
    save_wav(os.path.join(SFX_DIR, "sfx_rainbow.wav"), buf, SR_SFX)

    # 10. Nova Jewel - epic deep cosmic impact + golden supernova choir bells
    n = int(1.25 * SR_SFX)
    t = np.arange(n, dtype=np.float32) / SR_SFX
    boom_f = 130.0 * np.exp(-t * 4.2) + 34.0
    boom = np.sin(2 * math.pi * np.cumsum(boom_f) / SR_SFX) * np.exp(-t * 3.2) * 0.82
    noise = rng.normal(0, 1, n).astype(np.float32)
    wash = np.convolve(noise, np.ones(24, dtype=np.float32) / 24.0, mode="same") * np.exp(-t * 3.5) * 0.42
    buf = np.stack([boom + wash, boom + np.roll(wash, 210)], axis=-1)
    for j, m in enumerate([60, 67, 72, 76, 79, 84, 88, 91]):
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.85, brightness=1.25) * 0.36, int((0.03 + j * 0.045) * SR_SFX), pan=(j - 3.5) * 0.22)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.7)
    save_wav(os.path.join(SFX_DIR, "sfx_nova.wav"), buf, SR_SFX)

    # 11. Level Up fanfare
    n = int(1.45 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    fanfare = [(0.0, 72), (0.11, 76), (0.22, 79), (0.34, 84), (0.50, 88), (0.50, 79), (0.50, 72)]
    for st, m in fanfare:
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.85, brightness=1.15) * 0.48, int(st * SR_SFX), pan=0.0)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.6)
    save_wav(os.path.join(SFX_DIR, "sfx_level_up.wav"), buf, SR_SFX)

    # 12. Game Over gentle resolution
    n = int(1.30 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    notes = [(0.0, 76), (0.18, 72), (0.36, 69), (0.56, 64), (0.56, 60)]
    for st, m in notes:
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.72, brightness=0.75) * 0.48, int(st * SR_SFX), pan=0.0)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.55)
    save_wav(os.path.join(SFX_DIR, "sfx_game_over.wav"), buf, SR_SFX)

    # 13. Countdown tick
    n = int(0.09 * SR_SFX)
    t = np.arange(n, dtype=np.float32) / SR_SFX
    tick = (np.sin(2 * math.pi * 1150.0 * t) * 0.55 + np.sin(2 * math.pi * 2300.0 * t) * 0.25) * np.exp(-t * 48.0)
    save_wav(os.path.join(SFX_DIR, "sfx_tick.wav"), tick, SR_SFX)

    # 14. Reshuffle swirl
    n = int(0.95 * SR_SFX)
    buf = np.zeros((n, 2), dtype=np.float32)
    swirl = [72, 74, 79, 81, 84, 81, 79, 84, 88, 91]
    for j, m in enumerate(swirl):
        mix_at(buf, crystal_bell(midi_to_hz(m), 0.35, brightness=1.1) * 0.38, int(j * 0.068 * SR_SFX), pan=math.cos(j * 0.9) * 0.65)
    buf = add_stereo_reverb(buf, SR_SFX, decay=0.55)
    save_wav(os.path.join(SFX_DIR, "sfx_reshuffle.wav"), buf, SR_SFX)


def generate_music():
    # ---------------------------------------------------------
    # TRACK 1: CLASSIC / MENU (Warm royal starlight harp & velvet pads)
    # 8 bars at 90 BPM = 21.333 seconds seamless loop
    # ---------------------------------------------------------
    bpm = 90.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 8.0
    n = int(round(total_dur * SR_MUSIC))
    buf = np.zeros((n, 2), dtype=np.float32)

    # Progression: Fmaj7 -> G6 -> Em7 -> Am7 -> Dm7 -> G9 -> Cmaj7 -> Cmaj9
    chords = [
        [53, 60, 64, 69],
        [55, 62, 67, 71],
        [52, 59, 64, 67],
        [57, 64, 67, 72],
        [50, 57, 60, 65],
        [55, 62, 65, 71],
        [48, 55, 60, 64],
        [48, 55, 62, 67],
    ]
    arp_patterns = [
        [65, 69, 72, 76, 72, 69, 76, 79],
        [67, 71, 74, 79, 74, 71, 79, 83],
        [64, 67, 71, 76, 71, 67, 74, 76],
        [69, 72, 76, 81, 76, 72, 79, 76],
        [62, 65, 69, 74, 69, 65, 72, 74],
        [67, 71, 74, 77, 74, 71, 76, 74],
        [60, 64, 67, 72, 76, 72, 67, 71],
        [60, 67, 72, 74, 79, 76, 74, 71],
    ]
    for b_idx, (ch, arp) in enumerate(zip(chords, arp_patterns)):
        t_bar = b_idx * bar
        pad = soft_pad_chord([midi_to_hz(m) for m in ch], bar * 1.18, sr=SR_MUSIC, amp=0.17)
        mix_at(buf, pad, int(t_bar * SR_MUSIC))
        for step, m in enumerate(arp):
            st = int((t_bar + step * (beat * 0.5)) * SR_MUSIC)
            note = harp_note(midi_to_hz(m), 1.2, sr=SR_MUSIC, amp=0.14)
            mix_at(buf, note, st, pan=math.sin(step * 0.9) * 0.45)
        # Gentle crystal top melody accent on beat 1 & 3
        top_m = arp[3] + 12 if b_idx % 2 == 0 else arp[7] + 12
        mix_at(buf, crystal_bell(midi_to_hz(top_m), 1.1, sr=SR_MUSIC, brightness=0.75) * 0.14, int((t_bar + beat * 2.0) * SR_MUSIC), pan=0.25)

    buf = add_stereo_reverb(buf, SR_MUSIC, decay=0.65)
    save_wav(os.path.join(MUSIC_DIR, "music_classic.wav"), buf, SR_MUSIC)

    # ---------------------------------------------------------
    # TRACK 2: ZEN (Ultra-relaxing crystal sanctuary, 68 BPM, 8 bars = 28.23s)
    # ---------------------------------------------------------
    bpm = 68.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 8.0
    n = int(round(total_dur * SR_MUSIC))
    buf = np.zeros((n, 2), dtype=np.float32)

    zen_chords = [
        [48, 55, 62, 67],
        [48, 55, 64, 67],
        [53, 60, 67, 72],
        [53, 60, 69, 72],
        [57, 64, 67, 74],
        [55, 62, 67, 71],
        [53, 60, 64, 69],
        [55, 62, 67, 74],
    ]
    zen_chimes = [
        (0.5, 79), (2.5, 84), (4.0, 81), (6.5, 76),
        (9.0, 84), (11.5, 86), (13.5, 79), (16.0, 88),
        (19.0, 84), (21.5, 81), (24.0, 79), (26.5, 74),
    ]
    for b_idx, ch in enumerate(zen_chords):
        t_bar = b_idx * bar
        pad = soft_pad_chord([midi_to_hz(m) for m in ch], bar * 1.35, sr=SR_MUSIC, amp=0.19)
        mix_at(buf, pad, int(t_bar * SR_MUSIC))
    for t_sec, m in zen_chimes:
        if t_sec < total_dur:
            chime = crystal_bell(midi_to_hz(m), 2.4, sr=SR_MUSIC, brightness=0.65, attack=0.025) * 0.22
            mix_at(buf, chime, int(t_sec * SR_MUSIC), pan=math.sin(t_sec) * 0.55)

    buf = add_stereo_reverb(buf, SR_MUSIC, decay=0.80)
    save_wav(os.path.join(MUSIC_DIR, "music_zen.wav"), buf, SR_MUSIC)

    # ---------------------------------------------------------
    # TRACK 3: BLITZ / TIMED (Energetic sparkling synth pulse, 128 BPM, 8 bars = 15.0s)
    # ---------------------------------------------------------
    bpm = 128.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_dur = bar * 8.0
    n = int(round(total_dur * SR_MUSIC))
    buf = np.zeros((n, 2), dtype=np.float32)

    blitz_roots = [57, 57, 53, 53, 48, 48, 55, 55]  # Am -> F -> C -> G
    blitz_chords = [
        [57, 64, 69, 72], [57, 64, 69, 76],
        [53, 60, 65, 69], [53, 60, 65, 72],
        [48, 55, 60, 64], [48, 55, 60, 67],
        [55, 62, 67, 71], [55, 62, 67, 74],
    ]
    for b_idx, (root, ch) in enumerate(zip(blitz_roots, blitz_chords)):
        t_bar = b_idx * bar
        # Punchy warm pad pulse
        pad = soft_pad_chord([midi_to_hz(m) for m in ch], bar * 1.05, sr=SR_MUSIC, amp=0.14)
        mix_at(buf, pad, int(t_bar * SR_MUSIC))

        # Driving 8th-note bass pulse + crisp hi-hat shimmer + kick on every beat
        for eighth in range(8):
            st = int((t_bar + eighth * (beat * 0.5)) * SR_MUSIC)
            # Bass note (octave bounce)
            bm = root - 12 if eighth % 2 == 0 else root
            bf = midi_to_hz(bm)
            nb = int(0.20 * SR_MUSIC)
            tb = np.arange(nb, dtype=np.float32) / SR_MUSIC
            bass = (np.sin(2 * math.pi * bf * tb) * 0.7 + np.sin(2 * math.pi * bf * 2.0 * tb) * 0.25) * np.exp(-tb * 9.0) * 0.24
            mix_at(buf, bass, st, pan=0.0)

            # Sparkling crystal arpeggio
            am = ch[eighth % len(ch)] + (12 if eighth >= 4 else 0)
            mix_at(buf, harp_note(midi_to_hz(am), 0.34, sr=SR_MUSIC, amp=0.17), st, pan=math.sin(eighth * 1.2) * 0.5)

            # Soft punchy electronic kick on beats 0, 2, 4, 6
            if eighth % 2 == 0:
                nk = int(0.14 * SR_MUSIC)
                tk = np.arange(nk, dtype=np.float32) / SR_MUSIC
                kf = 125.0 * np.exp(-tk * 28.0) + 46.0
                kick = np.sin(2 * math.pi * np.cumsum(kf) / SR_MUSIC) * np.exp(-tk * 16.0) * 0.34
                mix_at(buf, kick, st, pan=0.0)

    buf = add_stereo_reverb(buf, SR_MUSIC, decay=0.40)
    save_wav(os.path.join(MUSIC_DIR, "music_blitz.wav"), buf, SR_MUSIC)


if __name__ == "__main__":
    generate_sfx()
    generate_music()
