"""Voice of the giant and the music of the chapters. All own synthesis, all from ONE melody of six notes:  A  E' D' C' G  A  (la mi re do sol la).
In the game it always ends on la and stays open. Only at sunrise the last note is do: coming home.
python tools/run.py --timeout=900 cmd python audio/src/story.py [giant] [first] [red] [black] [last] [sunrise]
giant -> ../sfx/g_<mood>_n.wav, ../loops/g_hum.wav.   music -> work/story_<chapter>_<layer>.wav and ../music/<chapter>_<layer>.ogg. The layers of a chapter have the same length and are written on a ring: no seam."""
import build, zlib, sys
from build import *
from build_fight import modal, glass, plate, thud, psh, rough, ring_noise, write_loop, fade
import music as mu
hz = lambda m: 440 * 2 ** ((m - 69) / 12); T = lambda n: np.arange(n) / SR
def sd(name): g = np.random.default_rng(zlib.crc32(name.encode())); build.rng = g; import build_fight as bf; bf.rng = g; globals()['rng'] = g; mu.R = g
# the melody: (beat, length in beats, note as distance from A)
P1 = [(0, 1.4, 0), (1, 1.5, 7), (2.5, .5, 5), (3, .5, 3), (3.5, 1, -2), (4.5, 3.2, 0)]
P2 = [(0, 1.4, 3), (1, 1.5, 10), (2.5, .5, 7), (3, .5, 5), (3.5, 1, 3), (4.5, 3.2, 5)]
P4 = [(0, 1.4, 0), (1, 1.5, 7), (2.5, .5, 5), (3, .5, 3), (3.5, 1, 2), (4.5, 3.2, 0)]
HOME = [(0, 1.4, 0), (1, 1.5, 7), (2.5, .5, 5), (3, .5, 3), (3.5, 1.0, -2), (4.5, 5, 3)]
THEME = [P1, P2, P1, P4]                                       # 8 bars of 4 beats
CHORDS = [(45, 57, 60, 64), (41, 53, 57, 60), (48, 55, 60, 64), (43, 55, 59, 62), (45, 57, 60, 64), (41, 53, 57, 60), (50, 53, 57, 62), (45, 52, 57, 60)]   # Am F C G Am F Dm Am

class Tape:
    """Stereo tape, closed to a ring (or open: ring=False)."""
    def __init__(s, n, ring=True): s.n = n; s.x = np.zeros((n, 2)); s.ring = ring
    def add(s, t, y, pan=0.0, g=1.0):
        t = int(round(t)); a = (pan + 1) * np.pi / 4; y = np.stack([y * np.cos(a), y * np.sin(a)], 1) * 1.414 * g if y.ndim == 1 else y * np.array([[min(1, 1 - pan), min(1, 1 + pan)]]) * g
        if not s.ring: k = min(len(y), s.n - t); s.x[t:t + k] += y[:k] if k > 0 else 0; return
        t %= s.n
        while len(y): k = min(len(y), s.n - t); s.x[t:t + k] += y[:k]; y = y[k:]; t = 0
    def conv(s, x, h): F = np.fft.rfft; m = s.n if s.ring else s.n + len(h); return np.stack([np.fft.irfft(F(x[:, c], m) * F(h[:, c], m), m)[:s.n] for c in (0, 1)], 1)
def hall(t60, lo=70, hi=6000, pre=.03, sec=None, seed_=3):
    r = np.random.default_rng(seed_); n = S(sec or t60 * 1.25); t = T(n); h = np.zeros((n, 2))
    for a, b, k in ((lo, 350, 1.1), (350, 1500, 1.0), (1500, 4500, .62), (4500, 11000, .33)):
        if a < hi: h += filt1(r.normal(size=(n, 2)), 'bandpass', [a, min(b, hi)]) * np.exp(-6.9 * t / (t60 * k))[:, None]
    h *= (1 - np.exp(-t / .03))[:, None]; h = np.concatenate([np.zeros((S(pre), 2)), h])[:n]; return h / np.sqrt((h ** 2).sum(0).mean())
def formants(x, fs): return sum(ss.lfilter(*ss.iirpeak(f / (SR / 2), q), x) * g for f, q, g in fs)
def bow(f, sec, vel=1.0, bright=1.0, players=1, vib=.006, att=.12, rel=.25, noise_=.02, swell=0.0, seed_=0):
    """Bowed string(s): a saw with a soft top that opens with the pressure, slow vibrato that comes late, the wooden body of a cello, a little bow noise. f = number or curve; players a little apart in tune, time and place."""
    n = S(sec + rel); t = T(n); f = np.broadcast_to(np.asarray(f, float), (n,)) if np.ndim(f) == 0 else np.concatenate([f, np.full(max(0, n - len(f)), f[-1])])[:n]; e = np.minimum(t / att, 1) ** 1.3 * np.where(t > sec, np.exp(-(t - sec) / (rel * .35)), 1) * (1 + swell * np.sin(np.pi * np.clip(t / sec, 0, 1))) * np.clip((n / SR - t) / .02, 0, 1); out = np.zeros((n, 2)); top = int(min(40, 9000 / f.max()))
    for p in range(players):
        rate = 4.6 + rng.normal(0, .35); v = 1 + vib * np.sin(2 * np.pi * rate * t + rng.uniform(0, 6)) * np.clip((t - .35) / .6, 0, 1) + .0015 * np.interp(t, np.linspace(0, t[-1], 24), rng.normal(size=24)); ph = 2 * np.pi * np.cumsum(f * v * 2 ** (rng.normal(0, 5.5 if players > 1 else 0) / 1200)) / SR + rng.uniform(0, 6); w = np.zeros(n)
        for h in range(1, top + 1): roll = h ** -.75 if h <= 5 else 5 ** -.75 * (h / 5) ** -(1.0 + .9 / max(bright, .1)); w += roll * np.sin(h * ph + h) * (e ** (.15 * h) if h > 2 else 1)
        w = w + noise_ * ss.lfilter(*ss.butter(2, [900 / 24000, 5200 / 24000], 'band'), rng.normal(size=n)) * 3; q = .5 + (.32 * rng.uniform(-1, 1) if players > 1 else 0); out[:, 0] += w * np.cos(q * np.pi / 2); out[:, 1] += w * np.sin(q * np.pi / 2)
    y = .55 * out + formants(out.T, ((98, 6, .7), (190, 7, .7), (285, 8, .5), (420, 7, .5), (980, 5, .25), (2300, 3, .16 * min(bright, 2)))).T; return y * e[:, None] * vel / players ** .6
def bell(m, sec=7.0, g=1.0, far=True):
    """A bell far away under water: soft strike, long, its low tones live longest."""
    x = modal(sec, hz(m), (.5, 1, 1.004, 1.19, 1.5, 2.0, 2.52, 3.01, 4.1), (sec * .5, sec * .42, sec * .4, sec * .25, sec * .16, sec * .2, sec * .10, sec * .08, sec * .04), (.55, 1, .7, .35, .22, .35, .16, .1, .06), .25, 0, .02 if far else .004); return x * g
def breath(sec, f0, f1, g=1.0): n = S(sec); t = T(n); return build_sweep(n, np.interp(t, [0, sec * .4, sec], [f0, f1, f0 * .8]), .9, -3) * (np.sin(np.pi * np.clip(t / sec, 0, 1)) ** 1.7)[:, None] * g
build_sweep = sweep_band
def glide(points, sec, rel=.25):
    """Curve of the pitch in Hz: (time, note) pairs, soft slides between them."""
    n = S(sec + rel); t = T(n); y = np.interp(t, [p[0] for p in points], [p[1] for p in points]); k = S(.16); y = ss.fftconvolve(np.pad(y, (k, k), 'edge'), np.hanning(2 * k + 1) / np.hanning(2 * k + 1).sum(), 'valid'); return hz(y[:n])
def whale(pts, sec, g=1.0, breathy=.25):
    """The high voice of the giant: nearly a pure tone in a throat that opens and closes."""
    f = glide(pts, sec); n = len(f); t = T(n); f = f * (1 + .008 * np.sin(2 * np.pi * 3.1 * t) * np.clip(t - .8, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR; op = .5 + .5 * np.sin(np.pi * np.clip(t / sec, 0, 1)); w = np.sin(ph) + .42 * op * np.sin(2 * ph + .4) + .24 * op ** 2 * np.sin(3 * ph) + .1 * op ** 3 * np.sin(4 * ph + 1); w *= 1 + .12 * np.sin(2 * np.pi * 11.5 * t) * op; e = np.clip(t / (.28 * sec), 0, 1) ** 1.5 * np.clip((sec + .2 - t) / (.45 * sec), 0, 1) ** 1.5; air_ = sweep_band(n, np.maximum(f * 2.2, 150), 1.2, -2)
    return (stereo(w) * .7 + air_ * breathy) * e[:, None] * g

# ---------------------------------------------------------------- the giant
def big_space(x, t60, wet, hi, dry=1.0, pre=.06): y = np.concatenate([x, np.zeros((S(t60 * .9), 2))]); h = hall(t60, 40, hi, pre); r = np.stack([ss.fftconvolve(y[:, c], h[:, c])[:len(y)] for c in (0, 1)], 1); return fade(y * dry + r * wet, 0, 1.2)
def giant():
    sd('giant'); far, near, call = [], [], []
    for i, pts in enumerate(([(0, 45), (1.2, 45), (1.9, 52), (4.2, 52), (4.8, 51)], [(0, 52), (1.4, 50), (2.3, 48), (4.5, 45)], [(0, 43), (1.5, 45), (4.0, 45), (4.6, 44)])):   # far: a wave of low tone, a bell, nothing sharp
        x = np.zeros((S(6.5), 2)); put(x, bow(glide([(a, b - 12) for a, b in pts], 4.6), 4.6, .8, .35, 2, .004, 1.2, 1.2), 0, .8); put(x, whale(pts, 4.4), .5, .5); put(x, bell((57, 52, 57)[i], 6), 1.1, .16); far.append(lp(big_space(x, 6.5, .9, 900, .35), 620, 2))
    for i, pts in enumerate(([(0, 45), (.9, 45), (1.5, 52), (3.6, 52), (4.3, 50)], [(0, 57), (1.1, 55), (1.8, 52), (3.8, 45), (4.4, 45)], [(0, 48), (1.0, 52), (3.0, 50), (4.2, 45)])):    # near: the body, the breath, a purr
        n = S(7.0); t = T(n); x = np.zeros((n, 2)); put(x, bow(glide([(a, b - 12) for a, b in pts], 4.6), 4.6, 1, .8, 3, .006, .7, 1.0), .2, 1.0); put(x, bow(glide(pts, 4.6), 4.6, 1, .6, 2, .006, .9, 1.0), .25, .35); put(x, whale([(a, b + 12) for a, b in pts], 4.2, 1, .35), .7, .30); put(x, breath(3.6, 180, 620), 0, .22); put(x, breath(3.0, 240, 480), 3.8, .16)
        purr = stereo(np.sin(2 * np.pi * 41.2 * t) * (.5 + .5 * np.sin(2 * np.pi * 9.5 * t)) ** 2) * (np.sin(np.pi * t / 7) ** 2)[:, None]; near.append(big_space(x + .5 * purr, 4.5, .42, 2600, .9))
    for i, (oct_, beat) in enumerate(((0, .72), (-12, .80))):                                     # calling: the whole melody, slow
        sec = 10 * beat; pts = [(0, 45)]; last = None
        for b, l, k in P1: pts += [(b * beat - .06, last if last is not None else 45 + k), (b * beat + .08, 45 + k)]; last = 45 + k
        pts = [(max(0, a), b) for a, b in pts] + [(sec, last)]; x = np.zeros((S(sec + 2.5), 2)); put(x, bow(glide([(a, b + oct_) for a, b in pts], sec), sec, 1, 1.0, 5, .007, .4, 1.2, .02, .35), .1, 1.0); put(x, bow(glide([(a, b + oct_ - 12) for a, b in pts], sec), sec, 1, .7, 3, .005, .5, 1.2), .1, .7); put(x, whale([(a, b + 12) for a, b in pts], sec, 1, .3), .12, .45); put(x, breath(3, 200, 800), 0, .2)
        for b, l, k in P1: put(x, bell(57 + k, 6.5), b * beat + .1, .10)
        call.append(big_space(x, 5.5, .5, 3800, .9))
    out_set('g_far', far, -20, win=.8); out_set('g_near', near, -16, win=.8); out_set('g_call', call, -13, win=.8)
    n = S(16); t = T(n); y = np.zeros((n, 2))                                                     # presence: a hum that is felt more than heard; 16 s, all tones close exactly
    for f, g, r, p in ((27.5, .8, 2, 0), (55, 1, 3, 1), (82.5, .55, 1, 2), (110, .5, 2, .5), (165, .28, 3, 2), (220, .10, 1, 4)): a = g * (.62 + .38 * np.sin(2 * np.pi * r / 16 * t + p)); y[:, 0] += a * np.sin(2 * np.pi * f * t + p); y[:, 1] += a * np.sin(2 * np.pi * f * t + p + .5 + .3 * np.sin(2 * np.pi * t / 16))
    y += .35 * ring_noise(n, 45, 420, -4) * wobble(n, .5, .2, 1); write_loop('hum', y, -26); [os.replace(f'{OUT}/loops/f_hum.wav{e}', f'{OUT}/loops/g_hum.wav{e}') for e in ('', '.import') if os.path.exists(f'{OUT}/loops/f_hum.wav{e}')]

# ---------------------------------------------------------------- instruments of the chapters
def guitar(m, vel, dur, soft=2600): y = mu.pluck(m, vel, dur, 4.0, .26, rng.uniform(.15, .22), soft, .08, .06); return y
GB = np.stack([mu.GUITAR, mu.GUITAR], 1)
def kalimba(m, sec=2.4, g=1.0):
    f = hz(m); t = T(S(sec)); tau = .75 * (440 / f) ** .5; y = np.sin(2 * np.pi * f * t) * np.exp(-t / tau) + .16 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / (tau * .2)) + .05 * np.sin(2 * np.pi * f * 6.2 * t) * np.exp(-t / (tau * .08)); return y * np.minimum(t / .0015, 1) * g
def taiko(f, tau, g=1.0, slap=.3): n = S(tau * 6); t = T(n); y = np.sin(2 * np.pi * (f * t + f * .55 * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / tau) + .4 * np.sin(2 * np.pi * f * 1.62 * t) * np.exp(-t / (tau * .45)); x = stereo(y) + slap * noise(n, 120, 2600, -3) * np.exp(-t / .028)[:, None] * .5; return x * np.minimum(t / .0015, 1)[:, None] * g * np.clip((n / SR - t) / .02, 0, 1)[:, None]
def choir(m, sec, g=1.0, open_=.6):
    """Voices far away, no words: 'oo' that opens to 'ah'."""
    n = S(sec + 1.0); t = T(n); out = np.zeros((n, 2)); e = np.clip(t / (sec * .4), 0, 1) ** 1.4 * np.clip((sec + 1 - t) / 1.4, 0, 1) ** 1.4
    for p in range(5):
        ph = 2 * np.pi * np.cumsum(hz(m) * 2 ** (rng.normal(0, 7) / 1200) * (1 + .005 * np.sin(2 * np.pi * rng.uniform(4.2, 5.4) * t + rng.uniform(0, 6)))) / SR; w = sum(h ** -1.1 * np.sin(h * ph) for h in range(1, int(min(26, 7000 / hz(m))) + 1)) + .10 * rng.normal(size=n); q = .5 + .4 * rng.uniform(-1, 1); out += np.stack([w * np.cos(q * np.pi / 2), w * np.sin(q * np.pi / 2)], 1)
    a = formants(out.T, ((330, 5, 1), (760, 7, .35), (2500, 9, .10))).T; b = formants(out.T, ((680, 5, 1), (1090, 7, .6), (2600, 9, .22))).T; k = (open_ * e)[:, None]; return (a * (1 - k) + b * k) * e[:, None] * g * 2.0
def horn(m, sec, g=1.0, bright=1.0):
    n = S(sec + .3); t = T(n); e = np.clip(t / .09, 0, 1) * np.where(t > sec, np.exp(-(t - sec) / .09), 1) * (.8 + .2 * np.sin(np.pi * np.clip(t / sec, 0, 1))) * np.clip((n / SR - t) / .02, 0, 1); out = np.zeros((n, 2))
    for p in range(3): ph = 2 * np.pi * np.cumsum(hz(m) * 2 ** (rng.normal(0, 4) / 1200) * (1 + .003 * np.sin(2 * np.pi * 4.9 * t + p) - .012 * np.exp(-t / .04))) / SR; w = sum((e ** (.35 * h)) * h ** -(.35 if h < 5 else 1.5) * np.sin(h * ph) for h in range(1, int(min(14, 6500 * bright / hz(m))) + 1)); out += np.stack([w * (.8 - .3 * p), w * (.2 + .3 * p)], 1)
    return out * e[:, None] * g * .3
def finish_layers(name, L, wet, h, target, tape, gain={}):
    """Same room for all layers, one common level, then each layer to its own file. target = loudness of all layers together."""
    Y = {k: tape.conv(x, h) * wet.get(k, .25) + x * 1.0 for k, x in ((k, v * gain.get(k, 1.0)) for k, v in L.items())}; Y = {k: filt_ring(y, 'highpass', 30, tape.ring) for k, y in Y.items()}; s = sum(Y.values()); p = f'{WORK}/tmp.wav'; save(p, s * lin(-30) / rms(s)); g = lin(-30) / rms(s) * lin(target - lufs(p)['I']); m = np.abs(s * g).max(); os.makedirs(f'{OUT}/music', exist_ok=True)
    for k, y in Y.items():
        y = y * g; y = np.tanh(y * 1.1) / 1.1; q = f'{WORK}/story_{name}_{k}.wav'; save(q, y); o = f'{OUT}/music/{name}_{k}.ogg'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', q, '-c:a', 'libvorbis', '-q:a', '4', o], check=True); a = sf.info(o).frames; st = np.abs(np.diff(y[:, 0]))
        print(f"{name}_{k:9} {len(y) / SR:6.2f} s {'ok' if a == len(y) else 'LENGTH!'} {os.path.getsize(o) / 1e6:.2f} MB  {lufs(q)}  seam {db(np.abs(y[0] - y[-1]).max()):.0f} (p99 {db(np.percentile(st, 99)):.0f})  oct {[int(v) for v in octaves(y)[1:]]}", flush=True); picture(y, f'{WORK}/pic/story_{name}_{k}.png', f'{name} {k}', h=300, lo=-95, hi=-30)
    save(f'{WORK}/story_{name}_all.wav', s * g); print(name, 'all layers', lufs(f'{WORK}/story_{name}_all.wav'), 'peak', round(float(db(m)), 1)); picture(s * g, f'{WORK}/pic/story_{name}_all.png', f'{name}, all layers', lo=-95, hi=-30)
def filt_ring(x, kind, f, ring): k = min(len(x), SR); y = np.concatenate([x[-k:] if ring else np.zeros((k, 2)), x]); return filt1(y, kind, f, 2)[k:]

# ---------------------------------------------------------------- the chapters
def first():
    """First light: almost nothing. Single warm notes that ask, long silence between them; the sea is the music."""
    sd('first'); B = SR; n = B * 64; a, b = Tape(n), Tape(n); hum = lambda t: t + rng.normal(0, .012) * SR
    for bar, notes in ((1, [(0, 69), (1, 76)]), (4, [(0, 74), (.75, 72)]), (6, [(0, 67), (1, 69)]), (9, [(0, 69), (1, 76), (2.5, 74), (3, 72)]), (11, [(0, 67), (1, 69)]), (14, [(0, 64)])):
        for t, m in notes: a.add(hum((bar * 4 + t) * B), kalimba(m, 3.2), rng.uniform(-.2, .3), .5); a.add(hum((bar * 4 + t) * B), kalimba(m - 12, 3, .5), 0, .35)
    for i, ch in enumerate((0, 1, 4, 5)): a.add((i * 16 + .02) * B, choir(CHORDS[ch][1], 13, .5, .15), 0, .8); a.add((i * 16 + 2) * B, choir(CHORDS[ch][3], 11, .4, .15), 0, .6); a.add(hum(i * 16 * B), guitar(CHORDS[ch][0], 1, 5, 1300), -.15, .9)
    G = Tape(n)
    for bar in range(16):
        c = CHORDS[(bar // 2) % 8]
        for t, s, v in ((0, 0, 1), (1, 1, .6), (1.5, 2, .55), (2, 3, .7), (3, 2, .5), (3.5, 1, .45)): G.add(hum((bar * 4 + t) * B), guitar(c[s] + (12 if s and c[s] < 55 else 0), v * rng.uniform(.8, 1.05), 2.2), -.25 + .12 * s, 1)
        if bar % 2 == 0: b.add(bar * 4 * B, bow(hz(c[0] - (12 if c[0] > 47 else 0)), 7.4, 1, .3, 2, .003, 1.6, 1.4), 0, .16)
    b.x += b.conv(G.x, GB) * .55; a.x = a.conv(a.x, stereo(np.r_[1.0, np.zeros(9)])); finish_layers('first', dict(base=a.x, more=b.x), dict(base=.5, more=.35), hall(3.2, 120, 5500), -21, a, dict(base=1.35, more=.9))
def red():
    """Red tide: 112 to the minute. Four layers that come with the machines: drone and heart, bows, drums and metal, horns with the melody as a threat."""
    sd('red'); B = 25714; bar = B * 4; n = bar * 32; low, st, dr, hi = Tape(n), Tape(n), Tape(n), Tape(n); hum = lambda t, s=.005: t + rng.normal(0, s) * SR; roots = [33, 33, 33, 33, 29, 29, 31, 31] * 4; sec = B / SR
    for i in range(32):
        r = roots[i]
        if i % 2 == 0: low.add(i * bar, bow(hz(r + 12), 2 * bar / SR - .1, 1, .35, 3, .003, .8, .8), 0, .5); low.add(i * bar, bow(hz(r), 2 * bar / SR - .1, 1, .5, 2, .002, .8, .8), 0, .4)
        for t, v in ((0, 1), (.45, .5), (2, .8), (2.45, .4)): low.add(hum(i * bar + t * B), taiko(46, .11, 1, .06), 0, .42 * v)
        if i % 8 == 6:
            for t, l, k in P1: low.add(i * bar + t * B * 1.33, glass(3.5, 69 + k - (0 if i % 16 == 6 else 12), .9, .3), .3 * rng.uniform(-1, 1), .10)
        pat = (0, 0, 3, 0, 5, 0, 7, 5) if i % 4 < 3 else (0, 0, 3, 0, 5, 3, -2, 0)                      # the ostinato is made of the notes of the melody
        for k, p in enumerate(pat): v = (1.15 if k in (0, 3, 6) else .72) * rng.uniform(.9, 1.06); st.add(hum(i * bar + k * B / 2), bow(hz(r + 12 + p), .13, 1, 1.5, 4, 0, .012, .12, .06), -.2, .62 * v); st.add(hum(i * bar + k * B / 2), bow(hz(r + 24 + p), .11, 1, 1.4, 3, 0, .010, .10, .06), .3, (.30 if i % 16 >= 8 else .16) * v)
        for t, v, f in ((0, 1, 52), (.75, .6, 64), (1.5, .85, 58), (2, .7, 52), (2.75, .6, 64), (3, .9, 58), (3.5, .7, 70)): dr.add(hum(i * bar + t * B, .003), taiko(f, .16, 1, .5), .5 * (f - 60) / 12, .62 * v)
        for t in range(16): dr.add(hum(i * bar + t * B / 4, .003), psh(.07, 2500, 9000, .002, .012 if t % 4 else .02), .4, (.22 if t % 4 == 2 else .12) * rng.uniform(.7, 1.1))
        for t in (1, 3): dr.add(hum(i * bar + t * B, .003), plate(.5, 172, .09, .55), -.35, .13)
        if i % 4 == 3:
            for k, t in enumerate((2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75)): dr.add(hum(i * bar + t * B, .003), taiko(76 - 3 * k, .14, 1, .5), .6 - k * .16, .35 + .05 * k)
        if i % 8 == 0: dr.add(i * bar, taiko(36, .55, 1, .5), 0, 1.0); dr.add(i * bar, plate(2.6, 96, .7, .5, 22), 0, .20)
    for q in range(4):                                                                               # horns: the melody low and heavy, two bars for one
        for t, l, k in (P1 if q % 2 == 0 else P4): at = q * 8 * bar + t * 2 * B; hi.add(hum(at), horn(45 + k, l * 2 * sec * .92, 1, .9), .15, .62); hi.add(hum(at), horn(57 + k, l * 2 * sec * .92, 1, .8), -.25, .30 if q > 1 else .12)
        for i in range(4, 8):                                                                        # trembling high strings, a second that rubs
            for k in range(16): hi.add(hum((q * 8 + i) * bar + k * B / 4), bow(hz(69 + (0 if i < 6 else 1) + (7 if k % 2 else 0)), .09, 1, 1.2, 2, 0, .012, .09, .06), .5 if k % 2 else -.5, .12 + .012 * k * (i == 7))
    finish_layers('red', dict(low=low.x, strings=st.x, drums=dr.x, horns=hi.x), dict(low=.25, strings=.22, drums=.26, horns=.34), hall(1.9, 70, 6000), -18, low, dict(low=.55, strings=1.5, drums=1.7, horns=1.3))
def black():
    """Blackout: he is alone. Glass that is rubbed, breath, a far bell, very wide. The second layer is the theme of the giant: low bows and its own throat."""
    sd('black'); B = 43636; n = B * 4 * 24; w, g = Tape(n), Tape(n)
    def rub(m, sec, v): k = S(sec); t = T(k); e = np.clip(t / (sec * .45), 0, 1) ** 1.6 * np.clip((sec - t) / (sec * .5), 0, 1) ** 1.6; f = hz(m); d = 2 * np.pi * f * t + .8 * np.sin(2 * np.pi * .23 * t + rng.uniform(0, 6)); return np.stack([np.sin(d) + .12 * np.sin(2.0 * d + 1) + .05 * np.sin(3.01 * d), np.sin(1.0016 * d + 1) + .12 * np.sin(2.0 * d) + .05 * np.sin(3 * d)], 1) * (e * (1 + .10 * np.sin(2 * np.pi * 5.1 * t)))[:, None] * v
    for i in range(6):
        ch = ((57, 64, 72, 79), (53, 60, 69, 76), (57, 64, 71, 76), (50, 60, 65, 77), (53, 60, 67, 76), (52, 59, 64, 71))[i]
        for k, m in enumerate(ch): w.add((i * 16 + k * 2.2) * B, rub(m, 13 - k, (.34, .26, .20, .13)[k]), (-.7, .6, -.35, .8)[k], 1)
        w.add((i * 16 + 9) * B, breath(5.5, 300, 1500), rng.uniform(-.6, .6), .10); w.add((i * 16 + 13) * B, breath(4.0, 700, 260), rng.uniform(-.6, .6), .07)
        w.add((i * 16 + 6.5) * B, bell((69, 64, 76, 57, 72, 64)[i], 8), (-.6, .7)[i % 2], .10)
    for q, P in enumerate((P1, P4)):                                                                 # the giant: the melody, half as fast, twice
        for t, l, k in P: at = (8 + q * 40 + t * 4) * B; g.add(at, bow(hz(45 + k - 12), l * 4 * B / SR * .95, 1, .8, 4, .006, 2.2 if t == 0 else .5, 1.0, .02, .3), -.1, .8); g.add(at, bow(hz(45 + k), l * 4 * B / SR * .95, 1, .7, 3, .007, 2.4 if t == 0 else .6, 1.0, .02, .3), .2, .42); g.add(at + .1 * B, whale([(0, 57 + k), (l * 4 * B / SR * .8, 57 + k)], l * 4 * B / SR * .85), .1, .16); g.add(at, bell(57 + k, 7), .2 * (-1) ** int(t), .10)
        g.add((8 + q * 40) * B, bow(hz(33), 14, 1, .3, 2, .002, 3, 3), 0, .3); g.add((8 + q * 40 + 18) * B, bow(hz(33 if q else 29), 12, 1, .3, 2, .002, 3, 3), 0, .3)
    finish_layers('black', dict(wide=w.x, giant=g.x), dict(wide=.8, giant=.55), hall(5.0, 60, 5000, .05), -20, w, dict(wide=1.9, giant=1.0))
def last():
    """Last ride: the theme of the giant with full power, 100 to the minute. Everybody plays the same melody: bows, horns, voices, glass, his guitar."""
    sd('last'); B = 28800; bar = 4 * B; n = 32 * bar; a, b = Tape(n), Tape(n); G = Tape(n); hum = lambda t, s=.006: t + rng.normal(0, s) * SR; sec = B / SR
    for i in range(32):
        c = CHORDS[i % 8]; q = i // 8; root = c[0] - (12 if c[0] > 44 else 0)
        for k, m in enumerate(c[1:]): a.add(hum(i * bar), bow(hz(m), bar / SR * .98, 1, .9, 4, .006, .16, .35), (-.5, 0, .5)[k], .20)
        for k in range(8): a.add(hum(i * bar + k * B / 2), bow(hz(root + (12 if k in (3, 6) else 0)), .24, 1, 1.0, 3, 0, .015, .14, .05), 0, .50 * (1.1 if k % 2 == 0 else .8)); a.add(hum(i * bar + k * B / 2), bow(hz(c[1 + (0, 1, 2, 1, 2, 1, 2, 1)[k]] + 12), .16, 1, 1.3, 3, 0, .012, .12, .06), .35, .20)
        for t, v, f in ((0, 1.1, 46), (1.5, .6, 58), (2, .9, 52), (3, .6, 58), (3.5, .75, 64)): a.add(hum(i * bar + t * B, .003), taiko(f, .20, 1, .4), .3 * (f - 54) / 10, .62 * v)
        for t, d in ((0, 1), (1, 1), (1.5, -1), (2.5, -1), (3, 1), (3.5, -1)):
            for z, m in enumerate(sorted([c[1], c[2], c[3], c[1] + 12])[::d]): G.add(hum(i * bar + t * B) + z * .010 * SR, guitar(m, rng.uniform(.6, 1) * (1 if t % 1 == 0 else .7), .5, 3600), -.4 + .1 * z, .6)
        if i % 4 == 3:
            for k in range(8): b.add(hum(i * bar + (2 + k / 4) * B, .003), taiko(80 - 4 * k, .16, 1, .5), .7 - .2 * k, .4 + .07 * k)
        if i % 8 == 0: b.add(i * bar, taiko(34, .7, 1, .5), 0, 1.3); b.add(i * bar, psh(4.0, 1500, 11000, .004, 1.1), .1, .30)
        for t in range(8): b.add(hum(i * bar + t * B / 2, .003), psh(.09, 3000, 11000, .002, .018), .4, .12 if t % 2 else .07)
        for t, v in ((1, 1), (3, 1), (3.75, .4)): b.add(hum(i * bar + t * B, .003), psh(.3, 180, 6000, .001, .06), -.1, .40 * v); b.add(hum(i * bar + t * B, .003), taiko(150, .05, 1, .5), -.1, .35 * v)
        b.add(i * bar, choir(c[2] + 12, bar / SR * .95, 1, .7), -.3, .26); b.add(i * bar, choir(c[3] + 12, bar / SR * .95, 1, .7), .3, .26)
        for t, l, k in THEME[(i // 2) % 4] if i % 2 == 0 else []:
            at = i * bar + t * B * 1; L = l * sec * .97; m = 57 + k
            a.add(hum(at), bow(hz(m - 12), L, 1, 1.0, 5, .007, .07, .3, .02, .2), -.15, .62); a.add(hum(at), bow(hz(m), L, 1, 1.0, 4, .008, .07, .3, .02, .2), .1, .50)
            b.add(hum(at), horn(m, L, 1, 1.1), .2, .62); b.add(hum(at), horn(m - 12, L, 1, .9), -.2, .45); b.add(hum(at), glass(2.4, m + 12, .8, .6), .1, .16)
            if q in (1, 3): b.add(hum(at), bow(hz(m + 12), L, 1, 1.1, 5, .008, .06, .3, .02, .2), .3, .40); b.add(hum(at), choir(m + 12, L, 1, .9), 0, .34)
    a.x += a.conv(G.x, GB) * .55; finish_layers('last', dict(base=a.x, full=b.x), dict(base=.26, full=.36), hall(2.4, 80, 7000), -17.5, a, dict(base=.62, full=1.6))
def sunrise():
    """Sunrise: the melody alone, quiet, warm. It asks twice as always (la), and then for the first time it goes home (do). Plays once."""
    sd('sunrise'); B = int(SR * 60 / 60); n = B * 58; a, G = Tape(n, False), Tape(n, False); at0 = 1.0; hum = lambda t: t + rng.normal(0, .014) * SR
    for p, (P, ch) in enumerate(((P1, (45, 57, 60, 64)), (P2, (48, 55, 60, 64)), (P1, (41, 53, 57, 60)), (HOME, (43, 55, 59, 62)))):
        o = at0 + p * 10 + (1.0 if p == 3 else 0); slow = 1.12 if p == 3 else 1.0
        for t, l, k in P: a.add(hum((o + t * slow) * B), kalimba(69 + k, 3.4), .1, .62); G.add(hum((o + t * slow) * B), guitar(57 + k, .75, 2.4, 2200), -.1, .5)
        for t, s in ((0, 0), (1.5, 1), (2.0, 2), (3, 3), (6, 1), (7, 2), (8, 3)):
            if p < 3 or t < 4: G.add(hum((o + t * slow) * B), guitar(ch[s], .75 if s else 1, 3.6, 1900 if s else 1200), -.35 + .1 * s, .6)
    e = at0 + 31 + 4.5 * 1.12
    for k, m in enumerate((48, 55, 64, 67, 72, 76, 84)): G.add((e + .10 * k) * B, guitar(m, .9 if k == 0 else .6, 7, 1800), -.3 + .1 * k, .62); a.add((e + .10 * k + .02) * B, glass(7, m + 12, 2.2, .3), .5 * rng.uniform(-1, 1), .07)
    a.add((e - .6) * B, choir(60, 9, .5, .4), -.3, .30); a.add((e - .6) * B, choir(67, 9, .5, .4), .3, .26); a.add((e + 5.5) * B, whale([(0, 48), (2.0, 48), (2.8, 55), (6, 55)], 6), 0, .12); a.add((e + 5.5) * B, bow(hz(36), 7, 1, .3, 2, .003, 2, 2.5), 0, .22); a.add((e + 6.4) * B, bell(60, 8), .1, .06)
    a.x += a.conv(G.x, GB) * .6; a.x = fade(a.x, .01, 3.0); finish_layers('sunrise', dict(theme=a.x), dict(theme=.35), hall(2.8, 110, 6000), -21, a)
if __name__ == '__main__':
    import time
    for k in sys.argv[1:] or ['giant', 'first', 'red', 'black', 'last', 'sunrise']: t = time.time(); globals()[k](); print(k, round(time.time() - t), 's', flush=True)
    write_imports()
