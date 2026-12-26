#include "sea.h"
#include <algorithm>
#include <thread>
namespace surf {
static const double G = 9.81, W0 = TAU / SEA_LOOP;
struct Sys { double height, len, dir, focus; }; static const Sys SYSTEMS[2] = { { 0.46, 19, 0.42, 2.2 }, { 0.24, 52, -0.35, 9 } };   // wind waves, and an old, long, low swell
static const double BANDS[3][2] = { { 0, TAU / 173 * 60 }, { TAU / 173 * 60, TAU / 41.7 * 60 }, { TAU / 41.7 * 60, 1e9 } };
/// Energy of a wave with wave numbers kx, kz (JONSWAP shape in frequency, spread over directions).
static double energy(const Sys &S, double kx, double kz) {
	double k = js::hypot(kx, kz); if (k < 1e-6) return 0; double w = js::sqrt(G * k), wp = js::sqrt(G * TAU / S.len), r = wp / w, sg = w < wp ? 0.07 : 0.09, d = w - wp, peak = js::pow(3.3, js::exp(-(d * d) / (2 * sg * sg * wp * wp)));
	double E = js::pow(w, -5) * js::exp(-1.25 * js::pow(r, 4)) * peak, c = (kx * js::sin(S.dir) + kz * js::cos(S.dir)) / k, wide = w / wp, s = S.focus * (wide > 1 ? js::pow(wide, -0.9) : 1), D = js::pow(fmax2(0, 0.5 + 0.5 * c), 2 * s);
	static const std::vector<double> ring = [] { std::vector<double> v; for (int i = 0; i < 24; i++) v.push_back(0.5 + 0.5 * js::cos(TAU * i / 24)); return v; }(); double n = 0; for (double v : ring) n += js::pow(v, 2 * s); return E * D / (n / 24) * 0.5 * js::sqrt(G / k) / k;
}
static Spectrum make() {
	const int N = SEA_N; Spectrum sp; sp.h0.assign(3 * N * N * 4, 0.f); sp.kw.assign(3 * N * N * 4, 0.f); Rng R{ 11 }; auto gauss = [&] { double a = js::sqrt(-2 * js::log(fmax2(1e-9, R()))); return a * js::cos(TAU * R()); };
	auto num = [](int i, double d) { return (i < N / 2 ? i : i - N) * d; }; std::vector<double> en[2]; for (auto &v : en) v.assign(3 * N * N, 0.0);
	{ std::vector<std::thread> T; for (int th = 0; th < 4; th++) T.emplace_back([&, th] { for (int c = 0; c < 3; c++) { double d = TAU / SEA_L[c]; for (int j = th; j < N; j += 4) for (int i = 0; i < N; i++) { double kx = num(i, d), kz = num(j, d), k = js::hypot(kx, kz); if (k >= BANDS[c][0] && k < BANDS[c][1]) for (int q = 0; q < 2; q++) en[q][(c * N + j) * N + i] = energy(SYSTEMS[q], kx, kz); } } }); for (auto &t : T) t.join(); }
	double scale[2]; for (int q = 0; q < 2; q++) { double v = 0; for (int c = 0; c < 3; c++) { double d = TAU / SEA_L[c]; int st = c ? 2 : 1; for (int j = 0; j < N; j += st) for (int i = 0; i < N; i += st) { double k = js::hypot(num(i, d), num(j, d)); if (k >= BANDS[c][0] && k < BANDS[c][1]) v += en[q][(c * N + j) * N + i] * d * d * (c ? 4 : 1); } } double h = SYSTEMS[q].height / 4; scale[q] = h * h / v; }   // each system gets its height
	std::vector<double> a(N * N * 2);
	for (int c = 0; c < 3; c++) {
		double d = TAU / SEA_L[c]; for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) {
			double kx = num(i, d), kz = num(j, d), k = js::hypot(kx, kz); int o = (j * N + i) * 2; double g1 = gauss(), g2 = gauss(), e = 0; if (k >= BANDS[c][0] && k < BANDS[c][1] && k > 0 && i != N / 2 && j != N / 2) for (int q = 0; q < 2; q++) e += scale[q] * en[q][(c * N + j) * N + i];
			double m = js::sqrt(e) * d / 2, w = js::round(js::sqrt(G * k) / W0) * W0; float a0 = (float)(g1 * m), a1 = (float)(g2 * m); a[o] = a0; a[o + 1] = a1; if (c < 2 && m > 0) sp.list.push_back({ js::hypot(a0, a1), kx, kz, w, (double)a0 * 2, (double)a1 * 2, k }); int t = (j * 3 * N + c * N + i) * 4; sp.kw[t] = (float)kx; sp.kw[t + 1] = (float)kz; sp.kw[t + 2] = (float)w; sp.kw[t + 3] = k > 0 ? (float)(1 / k) : 0;
		}
		for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) { int o = (j * N + i) * 2, m = (((N - j) % N) * N + (N - i) % N) * 2, t = (j * 3 * N + c * N + i) * 4; sp.h0[t] = (float)a[o]; sp.h0[t + 1] = (float)a[o + 1]; sp.h0[t + 2] = (float)a[m]; sp.h0[t + 3] = (float)a[m + 1]; }
	}
	std::stable_sort(sp.list.begin(), sp.list.end(), [](const Spectrum::W &p, const Spectrum::W &q) { return p.a > q.a; }); return sp;
}
const Spectrum &spectrum() { static const Spectrum s = make(); return s; }
Sea::Sea(int count) { const auto &Q = spectrum().list; n = std::min(count, (int)Q.size()) & ~3; for (int i = 0; i < n; i++) { kx.push_back(Q[i].kx); kz.push_back(Q[i].kz); w.push_back(Q[i].w); a.push_back(Q[i].re); b.push_back(Q[i].im); ik.push_back(1 / Q[i].k); } ph.assign(n, 0.0); }
void Sea::at(double t) { time = __builtin_fmod(__builtin_fmod(t, SEA_LOOP) + SEA_LOOP, SEA_LOOP); for (int i = 0; i < n; i++) ph[i] = w[i] * time; }
typedef double D4 __attribute__((vector_size(32), aligned(8)));
/// Four sines and cosines at once, error under 1e-14.
static inline void sincos4(D4 q, D4 &s, D4 &c) {
	D4 t = q * 0.63661977236758134308, sh = t + 6755399441055744.0, n = sh - 6755399441055744.0; typedef long long I4 __attribute__((vector_size(32), aligned(8))); I4 k = (I4)sh; D4 r = q - n * 1.57079632673412561417e+00 - n * 6.07710050650619224932e-11, z = r * r;
	D4 S = r + r * z * (-1.66666666666666324348e-01 + z * (8.33333333332248946124e-03 + z * (-1.98412698298579493134e-04 + z * (2.75573137070700676789e-06 + z * (-2.50507602534068634195e-08 + z * 1.58969099521155010221e-10)))));
	D4 K = 1 - 0.5 * z + z * z * (4.16666666666666019037e-02 + z * (-1.38888888888741095749e-03 + z * (2.48015872894767294178e-05 + z * (-2.75573143513906633035e-07 + z * (2.08757232129817482790e-09 + z * -1.13596475577881948265e-11)))));
	I4 swap = (k & 1) != 0, ns = (k & 2) << 62, nc = ((k + 1) & 2) << 62; s = (D4)((((I4)K & swap) | ((I4)S & ~swap)) ^ ns); c = (D4)((((I4)S & swap) | ((I4)K & ~swap)) ^ nc);
}
V3 Sea::disp(double x, double z) const {
	D4 h{}, dx{}, dz{}; for (int i = 0; i < n; i += 4) { const D4 &KX = *(const D4 *)&kx[i], &KZ = *(const D4 *)&kz[i], &A = *(const D4 *)&a[i], &B = *(const D4 *)&b[i], &I = *(const D4 *)&ik[i], &P = *(const D4 *)&ph[i]; D4 s, c; sincos4(KX * x + KZ * z - P, s, c); h += A * c - B * s; D4 im = (A * s + B * c) * I; dx -= im * KX; dz -= im * KZ; }
	return { (dx[0] + dx[1] + dx[2] + dx[3]) * CHOPPY, h[0] + h[1] + h[2] + h[3], (dz[0] + dz[1] + dz[2] + dz[3]) * CHOPPY };
}
/// The water comes from a little beside the place, because crests lean together.
double Sea::height(double x, double z) const { double a = x, b = z; V3 d; for (int i = 0; i < 3; i++) { d = disp(a, b); a = x - d.x; b = z - d.z; } return clamp(d.y, -2, 2); }
}
