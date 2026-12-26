#include "surface.h"
namespace surf {
static const double EX = 0.4, EZ = 0.35, DT = 1.0 / 120;
Surf &Surf::at(double o) { off = o; time = f.time + o; for (int i = 0; i < NWAVES; i++) { f.pack(f.waves[i], i, A, B, o); f.pack(f.waves[i], i, A2, B2, o + DT); } return *this; }
Sample Surf::sample(double x, double zr) const {
	Sample s; int i = cell(x, zr); s.x = x; s.zr = zr; s.wave = i; s.pos = pos(x, zr, i); s.tx = sub2(pos(x + EX, zr, i), pos(x - EX, zr, i), 0.5 / EX); s.tz = sub2(pos(x, zr + EZ, i), pos(x, zr - EZ, i), 0.5 / EZ); s.w = sub2(f.position(x, zr, i, A2, B2, time + DT), s.pos, 1 / DT); s.n = norm(cross(s.tz, s.tx));
	if (i >= 0) { Phase r = phase(x, i); s.b = r.b; s.H = r.H; s.ahead = r.ahead; s.rel = zr - bend(x) - A[i * 4]; s.u = s.rel / L + 0.5; s.lip = table(f.T0, s.u, r.b, 2); s.foam = table(f.T0, s.u, r.b, 3); s.y01 = table(f.T0, s.u, r.b, 1); } return s;
}
Column Surf::column(double x, double z) const {
	const float *T = f.T0; double bx = bend(x); Column out;
	for (int i = 0; i < NWAVES; i++) {
		double zc = A[i * 4] + bx, lo = zc - L / 2, hi = zc + L / 2; if (z < lo - 2 || z > hi + 2) continue; Phase p = phase(x, i); double b = p.b, M = reach(p.H), pz = lo, pr = lo; const int steps = 104; const double d = L / steps;
		if (b < 0.4) { double a = lo, c = hi; for (int k = 0; k < 14; k++) { double m = (a + c) / 2; if (m + M * table(T, (m - lo) / L, b, 0) < z) a = m; else c = m; } double r = (a + c) / 2; if (z >= lo && z <= hi) out.push(pos(x, r, i).y, r); continue; }   // no overhang: one crossing
		for (int k = 1; k <= steps; k++) {
			double r = lo + d * k, q = r + M * table(T, (double)k / steps, b, 0);
			if ((pz - z) * (q - z) <= 0 && pz != q) { double a = pr, c = r, qa = pz - z; for (int n = 0; n < 6; n++) { double m = (a + c) / 2, qm = m + M * table(T, (m - lo) / L, b, 0) - z; if (qa * qm <= 0) c = m; else { a = m; qa = qm; } } double rr = (a + c) / 2; out.push(pos(x, rr, i).y, rr); } pz = q; pr = r;
		}
	}
	if (!out.n) out.push(pos(x, z, -1).y, z);
	else if (out.n > 1) { for (int i = 1; i < out.n; i++) { Hit t = out.h[i]; int j = i; while (j > 0 && out.h[j - 1].y < t.y) { out.h[j] = out.h[j - 1]; j--; } out.h[j] = t; } for (int k = out.n - 1; k > 0; k--) if (js::abs(out.h[k].zr - out.h[k - 1].zr) < 0.05) { for (int j = k; j + 1 < out.n; j++) out.h[j] = out.h[j + 1]; out.n--; } }
	return out;
}
NextWave Surf::next(double x, double z, double skip) const { int bi = -1; double bd = 1e9, bx = bend(x); for (int i = 0; i < NWAVES; i++) { double d = z - (A[i * 4] + bx); if (d > -skip && d < bd) { bd = d; bi = i; } } if (bi < 0) return { -1, z - L, L, 0, 200, 0 }; Phase r = phase(x, bi); return { bi, z - bd, bd, r.b, r.ahead, r.H }; }
}
