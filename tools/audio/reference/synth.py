import numpy as np
from scipy import signal
from scipy.io import wavfile
import subprocess, os

SR = 44100
rng = np.random.default_rng(7)
OUT = "/tmp/audio_reference_out"; os.makedirs(OUT, exist_ok=True)

def t(d): return np.arange(int(SR * d)) / SR

def env(n, a, r, curve=4.0):
    e = np.ones(n)
    na, nr = int(a * SR), int(r * SR)
    if na: e[:na] = np.linspace(0, 1, na)
    if nr: e[-nr:] *= np.exp(-curve * np.linspace(0, 1, nr))
    return e

def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)

def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, fs=SR, output="sos"), x)

def save(name, x, peak=0.89):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    wav = os.path.join(OUT, name + ".wav")
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav,
                    "-c:a", "libvorbis", "-q:a", "6", wav[:-4] + ".ogg"], check=True)

# --- UI button click: short pitched blip + tiny noise transient
def button():
    tt = t(0.09)
    f = 1400 * np.exp(-tt * 18)            # quick downward chirp
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) * np.exp(-tt * 45)
    click = bp(rng.standard_normal(len(tt)), 2000, 6000) * np.exp(-tt * 400) * 0.5
    return tone + click

# --- UI select/confirm: two rising sine notes
def select():
    parts = []
    for f, d in [(660, 0.07), (990, 0.14)]:
        tt = t(d)
        s = np.sin(2*np.pi*f*tt) + 0.3*np.sin(2*np.pi*2*f*tt)
        parts.append(s * env(len(tt), 0.004, d * 0.8))
    return np.concatenate(parts)

# --- Portal open: build-up rumble, rising sweep, burst, settling hum
def portal_open():
    d = 3.2; tt = t(d); n = len(tt)
    noise = rng.standard_normal(n)
    # rising filtered noise sweep (the "charge")
    sweep = np.zeros(n); hop = 512
    for i in range(0, n - hop, hop):
        k = i / n
        lo = 80 + 1500 * k**2
        seg = bp(noise[max(0, i-2048):i+hop], lo, lo * 2.2)[-hop:]
        sweep[i:i+hop] = seg
    sweep *= np.clip(tt / 1.6, 0, 1)**2 * np.exp(-np.clip(tt - 1.6, 0, None) * 6)
    # burst ("whoosh") at 1.6s
    burst_env = np.exp(-np.clip(tt - 1.6, 0, None) * 3.5) * (tt >= 1.6)
    burst = lp(noise, 900, 4) * burst_env * 2.5
    # sub boom
    boom = np.sin(2*np.pi*(45 + 30*np.exp(-np.clip(tt-1.6,0,None)*8))*tt) * burst_env * 1.5
    # settling shimmering hum
    hum_env = np.clip((tt - 1.7) / 0.6, 0, 1) * env(n, 0, 0.8)
    hum = (np.sin(2*np.pi*110*tt) + 0.5*np.sin(2*np.pi*165.5*tt)
           + 0.3*np.sin(2*np.pi*220.7*tt)) * (1 + 0.3*np.sin(2*np.pi*5*tt)) * hum_env * 0.4
    return sweep * 1.2 + burst + boom + hum

# --- Portal close: hum collapses with downward sweep and a thump
def portal_close():
    d = 1.6; tt = t(d); n = len(tt)
    f = 220 * np.exp(-tt * 2.5) + 30
    ph = 2*np.pi*np.cumsum(f)/SR
    hum = (np.sin(ph) + 0.4*np.sin(1.5*ph)) * np.exp(-tt * 2.2)
    suck = bp(rng.standard_normal(n), 300, 2500) * np.clip(tt/0.9,0,1)**3 * (tt < 0.95)
    thump_t = np.clip(tt - 0.95, 0, None)
    thump = np.sin(2*np.pi*55*thump_t) * np.exp(-thump_t*12) * (tt >= 0.95) * 1.8
    return hum * 0.6 + suck * 0.8 + thump

# --- Alien-ish voice gibberish: glottal pulses through vowel formants
VOWELS = {"a": (800, 1200, 2500), "e": (400, 2000, 2600), "i": (300, 2300, 3000),
          "o": (500, 900, 2400), "u": (350, 700, 2400), "ae": (650, 1700, 2500)}

def voice(base=120, syllables=8, seed=1):
    r = np.random.default_rng(seed)
    out = []
    for s in range(syllables):
        d = r.uniform(0.09, 0.2); tt = t(d); n = len(tt)
        f0 = base * r.uniform(0.85, 1.25) * (1 + 0.15*np.sin(np.pi*tt/d))
        ph = np.cumsum(f0) / SR
        pulses = (ph % 1.0) * 2 - 1                    # sawtooth source
        pulses += 0.05 * r.standard_normal(n)          # breath
        v = VOWELS[r.choice(list(VOWELS))]
        y = sum(bp(pulses, f*0.9, f*1.1) * g for f, g in zip(v, (1, 0.6, 0.3)))
        # consonant burst at syllable start
        cons = bp(r.standard_normal(n), 2500, 7000) * np.exp(-tt*120) * r.uniform(0, 0.8)
        out.append((y + cons) * env(n, 0.01, d*0.4, 3))
        if r.random() < 0.25: out.append(np.zeros(int(SR*0.08)))
    return np.concatenate(out)

save("ui_button", button())
save("ui_select", select())
save("portal_open", portal_open())
save("portal_close", portal_close())
save("voice_gibberish_male", voice(110, 9, 3))
save("voice_gibberish_female", voice(210, 9, 11))
