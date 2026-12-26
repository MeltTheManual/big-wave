"""Puts the plant pictures of plants.py into one atlas: ../tex/trees_color.png (sqrt colour + alpha), ../tex/trees_normal.png (xy of the normal, b = thickness for light through leaves). Fills the empty parts with leaf colour so mipmaps have no dark edges."""
import numpy as np, cv2, json, os
import cv2; cv2.setNumThreads(2)
MAP = {7: 16, 8: 17, 9: 22, 10: 18, 13: 19, 14: 20, 15: 21}      # cell: picture of plants.py. The round trees 7-10 and 13-15 of the first version are out
H = os.path.dirname(os.path.abspath(__file__)); W = H + '/work/plants/'; C = np.zeros((2048, 2048, 4), np.float32); N = np.zeros((2048, 2048, 3), np.float32); S = []
for i in range(16):
    c = cv2.imread(W + f'{MAP.get(i, i)}_c.png', -1)[..., [2, 1, 0, 3]].astype(np.float32) / 65535; n = cv2.imread(W + f'{MAP.get(i, i)}_n.png', -1)[..., [2, 1, 0, 3]].astype(np.float32) / 65535; a = c[..., 3]; rgb = np.where(a[..., None] > .02, c[..., :3] / np.maximum(a, .02)[..., None] * 1.0, 0); nn = np.where(n[..., 3:] > .02, n[..., :3], 0)
    if i in (5, 6, 11, 12): # free trees: same light level and hue family as the tropical green around
        l = rgb @ np.array([.2126, .7152, .0722]); m = np.average(rgb.reshape(-1, 3), axis=0, weights=a.ravel()); t = np.array([.038, .056, .024]) * (1. if i < 13 else 1.2); k = np.array([.7, .7, .7]); rgb = rgb * (t / np.maximum(m, .004)) ** k * ((t.mean() / m.mean()) ** .3)
    if i in MAP:   # less light rim and less black inside: at 400 m the rims drew a line around every crown
        l = np.maximum(rgb @ np.array([.25, .65, .10]), 1e-4); ml = np.average(l, weights=a + 1e-6); green = rgb[..., 1:2] > rgb[..., 0:1] * 1.08; rgb = np.where(green, rgb * ((ml / l) ** .26)[..., None], rgb).astype(np.float32)
    for x, w in ((rgb, a), (nn, a)):   # push colours outward
        f = x * w[..., None]; g = w.copy()
        for s in (1.5, 4, 12, 40): bf = cv2.GaussianBlur(f, (0, 0), s); bg = cv2.GaussianBlur(g, (0, 0), s); x[:] = np.where((w > .5)[..., None], x, np.where((bg > .01)[..., None] & (x.sum(2, keepdims=True) == 0), bf / np.maximum(bg, 1e-4)[..., None], x))
    r, q = divmod(i, 4); th = cv2.GaussianBlur(a, (0, 0), 14); C[r * 512:r * 512 + 512, q * 512:q * 512 + 512] = np.dstack([np.sqrt(np.clip(rgb, 0, 1)), a]); N[r * 512:r * 512 + 512, q * 512:q * 512 + 512] = np.dstack([nn[..., :2], th]); S.append((lambda j: [j['size'], j['height'] / j['size'] * .985])(json.load(open(W + f'{MAP.get(i, i)}.json')))); print(i, S[-1], 'mean', np.average(rgb.reshape(-1, 3), axis=0, weights=a.ravel()).round(3))
C[..., 3][[0, 511, 512, 1023, 1024, 1535, 1536, 2047]] = 0; C[..., 3][:, [0, 511, 512, 1023, 1024, 1535, 1536, 2047]] = 0
o = (np.clip(C, 0, 1) * 255 + .5).astype(np.uint8)[..., [2, 1, 0, 3]]; cv2.imwrite(H + '/../tex/trees_color.png', o); cv2.imwrite(H + '/../tex/trees_normal.png', (np.clip(N, 0, 1) * 255 + .5).astype(np.uint8)[..., ::-1]); json.dump(S, open(H + '/work/plant_sizes_n.json', 'w'))
cv2.imwrite(H + '/work/atlas_n.jpg', (np.clip((C[..., :3] ** 2 * 3) ** (1 / 2.2) * C[..., 3:] + (1 - C[..., 3:]) * .8, 0, 1)[..., ::-1] * 255).astype(np.uint8))
json.dump([round(j[1], 4) for j in S], open(H + '/../data/plant_fill.json', 'w'))
