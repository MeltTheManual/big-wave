"""Measures a recording of the game (rec_<name>.wav + .csv from test_audio.gd): loudness, peaks, silence, clicks, octave bands against research/AUDIO_SPEC.md, repetition. Writes a spectrogram picture."""
import sys, csv
from dsp import *
def load(n):
    x, sr = sf.read(f'{WORK}/rec_{n}.wav', always_2d=True); x = x if sr == SR else ss.resample_poly(x, SR // np.gcd(SR, sr), sr // np.gcd(SR, sr), axis=0); return x, list(csv.DictReader(open(f'{WORK}/rec_{n}.csv')))
def clicks(x):
    """A click is a jump that the neighbours do not explain: error of a straight prediction against the local level of that error."""
    out = []
    for c in (0, 1):
        d = np.abs(np.diff(x[:, c], 3)); loc = np.sqrt(ss.fftconvolve(d ** 2, np.ones(1201) / 1201, mode='same').clip(1e-14)); r = d / loc; i = np.nonzero((r > 13) & (d > 0.02))[0]
        for k in i:
            if not out or all(abs(k - o[0]) > 480 for o in out): out.append((k, float(r[k]), float(d[k])))
    return sorted(out)
if __name__ == '__main__':
    for n in sys.argv[1:]:
        x, rows = load(n); L = lufs(f'{WORK}/rec_{n}.wav'); T = len(x) / SR; 
        for r in rows: r['t'] = float(r['audio'])                              # place in the recording, not the time of the game
        print(f'== {n}: {T:.1f} s, {L}, peak {db(np.abs(x).max()):.1f} dB, samples over -0.1 dB: {(np.abs(x) > .988).sum()}') ; e = envelope(x, .1); q = db(e)[::S1] if (S1 := SR // 10) else 0
        quiet = np.nonzero(q < -60)[0] / 10; print('silence (under -60 dB):', 'none' if not len(quiet) else f'{len(quiet) / 10:.1f} s, first {quiet[0]} last {quiet[-1]}')
        ck = clicks(x); print('click candidates:', len(ck), [(round(k / SR, 2), round(r), round(d, 2)) for k, r, d in ck[:14]])
        t = np.array([float(r['t']) for r in rows]); mode = np.array([r['mode'] for r in rows]); near = np.array([float(r['near']) for r in rows]); sp = np.array([float(r['speed']) for r in rows]); tu = np.array([float(r['tube']) for r in rows]); un = np.array([float(r['under']) for r in rows]); lands = [float(r['t']) for r in rows if 'land' in r['events'].split()]; gate = np.array([float(r['gate']) for r in rows])
        def part(mask):
            m = np.interp(np.arange(len(x)) / SR, t, mask.astype(float)) > .5; return x[m]
        print(f"{'octaves (dB)':16}", *[f'{f:>6}' for f in OCT[1:]], '   rms   LUFS-like')
        for name, m in (('rest', (sp < .05) & (mode == 'ride')), ('ride, calm', (sp > .3) & (near < .15) & (mode == 'ride')), ('ride, wave near', (sp > .3) & (near > .4) & (mode == 'ride')), ('air', (mode == 'air')), ('tube', tu > .8), ('under water', un > .5)):
            m &= gate > .95; y = part(m)
            if len(y) > SR // 2: o = octaves(y); k = db(rms(peak(hp(y, 38, 1), 3500, .5, 3.5))) - .7; print(f'{name:16}', *[f'{v:6.1f}' for v in o[1:]], f'{db(rms(y)):7.1f} {k:7.1f}   {len(y) / SR:.1f} s')
        ref = [-35, -31, -28, -27, -27, -26, -27, -30, -33]; print(f"{'clip, riding':16}", *[f'{v:6.1f}' for v in ref]); ref = [-27, -27, -28, -30, -32, -35, -39, -47, -54]; print(f"{'clip, air':16}", *[f'{v:6.1f}' for v in ref])
        for tl in lands:
            k = int(tl * SR); h = np.abs(bp(x[max(0, k - SR // 2):k + SR], 4000, 12000)).mean(1); lo = np.abs(bp(x[max(0, k - SR // 2):k + SR], 60, 250)).mean(1); e1 = db(np.sqrt(np.convolve(h ** 2, np.ones(240) / 240, 'same'))); e2 = db(np.sqrt(np.convolve(lo ** 2, np.ones(960) / 960, 'same'))); i = np.argmax(np.diff(e1[S0 - 9600:S0 + 9600][::240])) if (S0 := SR // 2) else 0; b = np.median(e1[S0 - 14400:S0 - 4800]); print(f'landing at {tl:.2f}: 4-12 kHz up {e1[S0 - 4800:S0 + 9600].max() - b:.0f} dB, 60-250 Hz up {e2[S0 - 4800:S0 + 9600].max() - np.median(e2[S0 - 14400:S0 - 4800]):.0f} dB')
        picture(x, f'{WORK}/pic/rec_{n}.png', f'{n}  I {L["I"]} LUFS  LRA {L["LRA"]}  TP {L["TP"]}', w=1800, h=440, lo=-95, hi=-28, marks=[(float(r['t']), w) for r in rows for w in r['events'].split() if w in ('takeoff', 'land', 'wipeout', 'respawn', 'tubeIn', 'tubeOut', 'line', 'bank')])
