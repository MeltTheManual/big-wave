"""Checks that every string is in tune and how long it rings; and that the chroma of the song follows the chords."""
from music import *
import librosa
for m in (36, 41, 45, 52, 60, 64, 72, 79):
    for name, kw in dict(guitar=dict(t60=3.0, dark=.3), bass=dict(t60=4.5, dark=.45, soft=520), twang=dict(t60=3.2, dark=.07, pos=.09, soft=5600), uke=dict(t60=1.7, dark=.33, soft=3000)).items():
        y = pluck(m, 1, 1.5, **kw); f = librosa.yin(y[4800:60000], fmin=hz(m) * .7, fmax=hz(m) * 1.4, sr=SR, frame_length=8192); c = 1200 * np.log2(np.median(f) / hz(m)); e = envelope(stereo(y), .02); t = np.argmax(e[2000:] < e.max() * .1) / SR; print(m, name, f'{c:+.1f} cents, -20 dB after {t:.2f} s', end=' | ')
    print()
x, _ = sf.read(f'{WORK}/music_calm.wav'); C = librosa.feature.chroma_cqt(y=x.mean(1), sr=SR, hop_length=4096); names = 'C C# D D# E F F# G G# A A# B'.split()
for i in range(0, 40): seg = C[:, int(i * BAR / 4096):int((i + 1) * BAR / 4096)].mean(1); print(SONG[i], [names[k] for k in np.argsort(-seg)[:5]], end='; ')
