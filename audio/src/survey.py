"""Pictures and numbers of the downloaded recordings, to choose good parts (nobody can listen here)."""
import sys, glob
from dsp import *
for n in sys.argv[1:]:
    try: x = raw(n)
    except Exception as e: print(n, 'not ready', type(e).__name__); continue
    e = db(envelope(x, .4))[::SR // 2]; m = x.mean(1); c = np.corrcoef(x[:, 0], x[:, 1])[0, 1]
    print(f"{n:10} {len(x) / SR:6.1f}s rms {db(rms(x)):6.1f} peak {db(np.abs(x).max()):5.1f} level p10/50/90 {np.percentile(e, 10):.0f}/{np.percentile(e, 50):.0f}/{np.percentile(e, 90):.0f} corr {c:.2f} oct", [float(v) for v in octaves(x)]); picture(x[:300 * SR], f'{WORK}/pic/src_{n}.png', n, h=300, lo=-100, hi=-30)
