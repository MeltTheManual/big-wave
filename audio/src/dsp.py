"""Small sound tools: read, write, filters, seamless loops, measurements, spectrogram pictures. 48 kHz, float, shape (n, 2)."""
import os, re, subprocess, numpy as np, soundfile as sf, scipy.signal as ss
from PIL import Image, ImageDraw
SR = 48000; HERE = os.path.dirname(os.path.abspath(__file__)); RAW = f'{HERE}/dl/raw'; WORK = f'{HERE}/work'; os.makedirs(WORK, exist_ok=True)
db = lambda x: 20 * np.log10(np.maximum(np.abs(x), 1e-9)); lin = lambda d: 10 ** (d / 20)
rms = lambda x: float(np.sqrt(np.mean(np.square(x)) + 1e-20))

def raw(name, t0=0.0, t1=None):
    """Part of a downloaded recording at 48 kHz, stereo. A copy at 48 kHz is kept in work/."""
    w = f'{WORK}/raw_{name}.wav'
    if not os.path.exists(w):
        f = next(f'{RAW}/{name}.{e}' for e in ('flac', 'mp3') if os.path.exists(f'{RAW}/{name}.{e}'))
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-map', '0:a:0', '-ac', '2', '-ar', str(SR), '-c:a', 'pcm_s24le', w], check=True)
    a = int(t0 * SR); x, _ = sf.read(w, start=a, stop=None if t1 is None else int(t1 * SR), always_2d=True); return x
def save(path, x, sub='PCM_24'): os.makedirs(os.path.dirname(path), exist_ok=True); sf.write(path, x, SR, subtype=sub)
def filt(x, kind, f, order=2): return ss.sosfiltfilt(ss.butter(order, np.array(f) / (SR / 2), kind, output='sos'), x, axis=0)
def filt1(x, kind, f, order=2): return ss.sosfilt(ss.butter(order, np.array(f) / (SR / 2), kind, output='sos'), x, axis=0)
hp = lambda x, f, o=2: filt(x, 'highpass', f, o); lp = lambda x, f, o=2: filt(x, 'lowpass', f, o); bp = lambda x, a, b, o=2: filt(x, 'bandpass', [a, b], o)
def peak(x, f, q, g, causal=True):
    """Bell filter, g in dB."""
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); b = np.array([1 + al * A, -2 * np.cos(w), 1 - al * A]); a = np.array([1 + al / A, -2 * np.cos(w), 1 - al / A]); return ss.lfilter(b / a[0], a / a[0], x, axis=0)
def width(x, w):
    m = x.mean(1, keepdims=True); return m + (x - m) * w
def stereo(m, d=0.0):
    return np.stack([m, m], 1)
def fade(x, a=0.005, b=0.02):
    x = x.copy(); n = int(a * SR); k = int(b * SR)
    if n: x[:n] *= (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n)))[:, None]
    if k: x[-k:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    return x
def norm(x, d=-3.0): return x * lin(d) / np.max(np.abs(x))
def norm_rms(x, d=-20.0): return x * lin(d) / rms(x)
def loop(x, cross=3.0):
    """Seamless: the tail is mixed into the head with equal power (noise like sounds are not correlated)."""
    n = int(cross * SR); t = np.linspace(0, np.pi / 2, n)[:, None]; y = x[:-n].copy(); y[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t); return y
def envelope(x, sec=0.05):
    """Smooth level curve (rms)."""
    n = max(1, int(sec * SR)); p = np.mean(np.square(x), 1); return np.sqrt(np.maximum(ss.sosfiltfilt(ss.butter(1, 1 / sec / (SR / 2) * 0.35, output='sos'), p), 1e-14))
def flatten(x, sec=1.5, amount=1.0):
    """Take out slow level changes, so that the game can set the level."""
    e = envelope(x, sec); e = np.clip(e, np.median(e) * .3, np.median(e) * 3); return x * ((np.median(e) / e) ** amount)[:, None]
def lufs(path):
    r = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr[-900:]
    g = lambda k: float(re.findall(k + r':\s+(-?[\d.]+|-inf|nan)', r)[-1]); return dict(I=g('I'), LRA=g('LRA'), TP=g('Peak'))
OCT = [31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 14000]
def octaves(x):
    f, p = ss.welch(x.mean(1) if x.ndim == 2 else x, SR, nperseg=8192); return [round(10 * np.log10(np.sum(p[(f >= c / 2 ** .5) & (f < c * 2 ** .5)]) * f[1] + 1e-14), 1) for c in OCT]
def picture(x, path, title='', w=1500, h=420, lo=-95, hi=-25, marks=()):
    """Spectrogram, 30 Hz to 20 kHz on a log scale, with the level curve on top."""
    m = x.mean(1); n = 4096; hop = max(1, len(m) // w); f, t, S = ss.stft(m, SR, nperseg=n, noverlap=n - min(hop, n) if hop < n else 0, boundary=None, padded=False); P = 20 * np.log10(np.abs(S) + 1e-9)
    xi = np.linspace(0, P.shape[1] - 1, w).astype(int); fy = np.geomspace(20000, 30, h); yi = np.interp(fy, f, np.arange(len(f))); a = np.floor(yi).astype(int); fr = (yi - a)[:, None]; I = P[a][:, xi] * (1 - fr) + P[np.minimum(a + 1, len(f) - 1)][:, xi] * fr
    v = np.clip((I - lo) / (hi - lo), 0, 1); stops = np.array([[0, 0, 8], [50, 10, 90], [170, 40, 90], [250, 140, 30], [255, 250, 200]]); c = np.stack([np.interp(v, np.linspace(0, 1, 5), stops[:, k]) for k in range(3)], -1).astype(np.uint8)
    im = Image.new('RGB', (w, h + 90), (12, 14, 20)); im.paste(Image.fromarray(c), (0, 90)); d = ImageDraw.Draw(im); e = db(envelope(x, 0.03)); ee = [e[int(i * (len(e) - 1) / (w - 1))] for i in range(w)]; d.line([(i, 88 - np.clip((q + 60) / 60, 0, 1) * 86) for i, q in enumerate(ee)], fill=(120, 220, 255))
    for hz in (100, 1000, 10000): y = 90 + np.log(20000 / hz) / np.log(20000 / 30) * h; d.line([(0, y), (8, y)], fill=(255, 255, 255)); d.text((10, y - 6), f'{hz}', fill=(255, 255, 255))
    T = len(m) / SR; s = next(q for q in (0.05, 0.1, 0.25, 0.5, 1, 2, 5, 10, 20, 60) if T / q < 25)
    for k in range(int(T / s) + 1): d.line([(k * s / T * w, 88), (k * s / T * w, 94)], fill=(255, 255, 255)); d.text((k * s / T * w + 2, 76), f'{k * s:g}', fill=(150, 150, 150))
    for tm, s in marks: d.line([(tm / T * w, 90), (tm / T * w, h + 90)], fill=(90, 255, 120)); d.text((tm / T * w + 2, 92), s, fill=(90, 255, 120))
    d.text((6, 2), title, fill=(255, 255, 255)); os.makedirs(os.path.dirname(path), exist_ok=True); im.save(path)
