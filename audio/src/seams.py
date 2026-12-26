"""Looks at every loop where it starts again (recording 'seam') and searches the files for parts that come twice."""
from analyse import *
x, rows = load('seam'); print('clicks:', [(round(k / SR, 3), round(r)) for k, r, d in clicks(x)]); marks = [(float(r['audio']), r['events']) for r in rows if r['events']]; picture(x, f'{WORK}/pic/seam.png', 'every loop over its end', marks=marks)
for (t, n) in marks:
    c = 1.0 if 'music' not in n else 2.0; y = x[int((t + .15) * SR):int((t + 2 * c - .2) * SR)]; e = db(envelope(y, .02)); print(f'{n:11} level {np.median(e):6.1f} dB, lowest {e.min() - np.median(e):5.1f}, highest {e.max() - np.median(e):5.1f}')
for p in sorted(glob.glob(f'{HERE}/../loops/*.wav')) if (glob := __import__('glob')) else []:
    y = sf.read(p)[0].mean(1)[::4]; X = np.fft.rfft(y, 2 * len(y)); X /= np.convolve(np.abs(X), np.ones(301) / 301, 'same') + 1e-9; a = np.fft.irfft(X)[3600:len(y)]; k = np.argmax(np.abs(a)); print(os.path.basename(p), 'strongest repeat', round((k + 3600) / 12000, 2), 's:', round(np.abs(a[k]) / a.std(), 1), 'x noise (chance is about 4.5 to 5.5)')
