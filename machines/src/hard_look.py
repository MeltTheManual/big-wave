"""grey or painted check of a machine: run.py cmd python machines/src/hard_look.py gull out [size]"""
import numpy as np, sys, os; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import soft; from PIL import Image
n, out = sys.argv[1:3]; d = np.load(f'{H}/work/{n}.npz'); V, T, N, m, e = d['V'], d['T'], d['N'], d['mat'], d['edge']; C = np.array([[.16, .17, .19], [.42, .44, .46], [.30, .31, .33], [.08, .08, .09], [.9, .35, .05], [.9, .4, .05], [1, .6, .2], [.6, .6, .6], [.2, .3, .35], [.07, .07, .08]])[m] * 1.5; C[e == 1] = C[e == 1] * .6 + .35
VV = V[T].reshape(-1, 3).astype(float); NN = N.reshape(-1, 3).astype(float); CC = np.repeat(C, 3, 0); TT = np.arange(len(VV)).reshape(-1, 3); s = float(np.abs(V).max()); k = s / .6
views = [((.75 * k, .45 * k, 1.05 * k), (0, 0, 0), 40), ((0, .10 * k, 1.5 * k), (0, .02 * k, 0), 40), ((0, 1.6 * k, -.01), (0, 0, -.03 * k), 40), ((1.5 * k, .15 * k, .1 * k), (0, 0, -.03 * k), 40), ((-.7 * k, .55 * k, -1.05 * k), (0, 0, 0), 40), ((.3 * k, -.75 * k, .9 * k), (0, 0, 0), 40)]
soft.shots(VV, TT, NN, f'{H}/work/{out}.jpg', views, CC); print('parts', d['names'], 'tris', len(T))
