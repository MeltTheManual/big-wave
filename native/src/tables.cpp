// Makes the profile table of the wave: how a wave looks in cross-section for each breaking phase b (0 = soft hill, 0.45 = vertical, 0.6..0.9 = tube, 1..2 = white water).
#include "field.h"
#include <thread>
namespace surf {
static const V3 SUN = norm({ -0.55, 0.42, -0.72 });
static const double RATIO = 2.2, TILT = 50;
struct Mat { double xx, xy, yy; };
static const Mat M = [] { double a = -TILT * PI / 180, c = js::cos(a), s = js::sin(a), r = RATIO * RATIO; return Mat{ c * c * r + s * s, c * s * r - s * c, s * s * r + c * c }; }();
struct Oval { double x, y, nx, ny; };
/// Tilted oval, clockwise tangent angle psi: 0 = flat trough, 90 deg = vertical, 180 = roof, more = falling lip.
static Oval oval(double psi) { double nx = -js::sin(psi), ny = -js::cos(psi), mx = M.xx * nx + M.xy * ny, my = M.xy * nx + M.yy * ny, k = 1 / js::sqrt(nx * mx + ny * my), q = js::sqrt(M.yy); return { mx * k + M.xy / q, my * k + q, nx, ny }; }
template <int N> static double interp(double x, const double (&xs)[N], const double (&ys)[N]) { int i = 0; while (i < N - 2 && x > xs[i + 1]) i++; return lerp(ys[i], ys[i + 1], sat((x - xs[i]) / (xs[i + 1] - xs[i]))); }
typedef std::vector<V3> Pts; typedef std::vector<double> Row;
/// Points from the shore side to the sea side, in units of H, crest at z = 0. x = z of the world, y = height, z = lip mask.
static Pts plunging(double b, int &iTipOut) {
	const double D = PI / 180, IX[] = { -0.1, 0, 0.3, 0.5, 0.7, 0.9, 1 }, IY[] = { 24, 34, 78, 150, 215, 290, 325 }; double tip_deg = 0; for (double d : { -0.08, -0.04, 0.0, 0.04, 0.08 }) tip_deg = tip_deg + interp(b + d, IX, IY) / 5;
	double k0 = smoothstep(95, 180, tip_deg); Pts pts; const int NI = 260, NC = 14, NT = 100, NBK = 120; double ytop = 0; for (int i = 0; i <= NI; i++) ytop = fmax2(ytop, oval(D * tip_deg * i / NI).y);
	double k = (1 - 0.165 * k0) / ytop; auto thick = [&](double psi) { return 0.05 + 0.115 * smoothstep(0, 110, tip_deg - psi); }; double tx = 0, ty = 0;
	for (int i = 0; i <= NI; i++) { Oval o = oval(D * tip_deg * i / NI); tx = o.x * k; ty = o.y * k; pts.push_back({ tx, ty, smoothstep(105, 170, tip_deg * i / NI) }); }
	double pc = fmin2(tip_deg, 180); Pts outer; for (int i = 0; i < NT; i++) { double q = lerp(tip_deg, pc, (double)i / (NT - 1)); Oval o = oval(D * q); double t = thick(q) * k0; outer.push_back({ o.x * k + o.nx * t, o.y * k + o.ny * t, smoothstep(105, 170, q) }); }
	V3 o0 = outer[0]; double cx = (tx + o0.x) / 2, cy = (ty + o0.y) / 2, r = js::hypot(o0.x - tx, o0.y - ty) / 2, dx = -js::cos(D * tip_deg), dy = js::sin(D * tip_deg);   // round cap at the tip
	for (int i = 1; i <= NC; i++) { double a = PI * i / (NC + 1), c = js::cos(a), s = js::sin(a) * r; pts.push_back({ cx + c * (tx - cx) + s * dx, cy + c * (ty - cy) + s * dy, smoothstep(105, 170, tip_deg) }); }
	int iTip = NI + (NC >> 1); if (k0 > 0) pts.insert(pts.end(), outer.begin(), outer.end()); else pts.resize(NI + 1);
	V3 e = pts.back(); const double WX[] = { 0, 90, 140, 180 }, WY[] = { 1, 0.12, 0.2, 1.2 }, LX[] = { 0, 0.9 }, LY[] = { 4.1, 3.7 }; double dd = D * (pc - 180 * k0), w = interp(pc, WX, WY), len0 = interp(b, LX, LY);   // back slope: a Bezier curve down to still water
	double b1x = e.x - js::cos(dd) * w, b1y = e.y + js::sin(dd) * w, b3x = e.x - len0, b2x = b3x + 1.7, el = e.z;
	for (int i = 1; i <= NBK; i++) { double s = (double)i / NBK, t = 1 - s, A = t * t * t, B = 3 * s * t * t, Cc = 3 * s * s * t, Dd = s * s * s; pts.push_back({ A * e.x + B * b1x + Cc * b2x + Dd * b3x, A * e.y + B * b1y + Cc * 0 + Dd * 0, el * (1 - smoothstep(0, 0.22, s)) }); }
	int top = 0; for (int i = 1; i < (int)pts.size(); i++) if (pts[i].y > pts[top].y) top = i; double z0 = pts[top].x, y0 = 1 / pts[top].y; for (V3 &p : pts) { p.x -= z0; p.y *= y0; } iTipOut = std::min(iTip, (int)pts.size() - 1); return pts;
}
/// Resample one plunging row onto the u grid: columns shift, height, lip.
static void plunging_row(double b, Row out[3]) {
	int iTip; Pts pts = plunging(b, iTip); const double hl = L / 2 / H0; int n = (int)pts.size(); auto slow = [](double y) { return 1 / fmax2(0.35, js::sqrt(fmax2(0, 1 - 0.95 * y))) - 1; };   // front part: on the face the water slows as it climbs, so it bunches up
	double arc = 0, extra = 0; Row ds(n, 0.0), zr(n, 0.0); for (int i = 1; i < n; i++) ds[i] = js::hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y);
	for (int i = 1; i <= iTip; i++) { arc += ds[i]; extra += ds[i] * slow((pts[i].y + pts[i - 1].y) / 2); }
	double need = pts[0].x - ZR_TIP, a = (need - arc) / extra; zr[0] = pts[0].x; for (int i = 1; i <= iTip; i++) zr[i] = zr[i - 1] - ds[i] * fmax2(0.12, 1 + a * slow((pts[i].y + pts[i - 1].y) / 2));
	{ double s = (zr[0] - ZR_TIP) / (zr[0] - zr[iTip]); for (int i = 1; i <= iTip; i++) zr[i] = zr[0] - (zr[0] - zr[i]) * s; }
	double tail = fmax2(0, hl + pts[n - 1].x), S = tail; for (int i = iTip + 1; i < n; i++) S += ds[i];                      // back part: spread the remaining stretch smoothly so it is zero at both ends
	double rest = hl + ZR_TIP, k = (1 - rest / S) * 2, acc = 0; for (int i = iTip + 1; i < n; i++) { acc += ds[i]; double W = acc - k * (acc / 2 - js::sin(2 * PI * acc / S) * S / (4 * PI)); zr[i] = ZR_TIP - W; }
	for (int c = 0; c < 3; c++) out[c].assign(NU, 0.0); int j = n - 1;
	for (int i = 0; i < NU; i++) {
		double q = ((double)i / (NU - 1) - 0.5) * 2 * hl; if (q >= zr[0]) continue; if (q <= zr[n - 1]) { double t = sat((q + hl) / fmax2(1e-6, zr[n - 1] + hl)); out[0][i] = (pts[n - 1].x - zr[n - 1]) * t; continue; }
		while (j > 1 && zr[j - 1] < q) j--; double d = zr[j - 1] - zr[j]; if (d == 0) d = 1; double t = (q - zr[j]) / d; V3 A = pts[j], B = pts[j - 1]; out[0][i] = lerp(A.x, B.x, t) - q; out[1][i] = lerp(A.y, B.y, t); out[2][i] = lerp(A.z, B.z, t);
	}
}
static void blur(Row &a, double sig) {
	if (sig < 0.3) return; int r = (int)js::ceil(sig * 3); Row o(NU, 0.0), w; double s = 0; for (int i = -r; i <= r; i++) { w.push_back(js::exp(-i * i / (2 * sig * sig))); s += w[i + r]; }
	for (int i = 0; i < NU; i++) { double v = 0; for (int j = -r; j <= r; j++) v += w[j + r] * a[std::clamp(i + j, 0, NU - 1)]; o[i] = v / s; } a = o;
}
static void bore_row(double b, Row out[3]) {   // white water: a steep rolling front that gets lower
	double t = sat(b - 1), h = lerp(0.74, 0.2, js::pow(t, 0.75)), hl = L / 2 / H0; for (int c = 0; c < 3; c++) out[c].assign(NU, 0.0);
	for (int i = 0; i < NU; i++) { double q = ((double)i / (NU - 1) - 0.5) * 2 * hl, f = 1 - smoothstep(-0.75, 0.55, q), bk = smoothstep(-4.4, -0.7, q); out[1][i] = h * f * bk; out[0][i] = 0.5 * h * js::exp(-((q + 0.35) * (q + 0.35)) / 0.32); }
}
template <class F> static void parallel(int n, F f) { std::vector<std::thread> T; for (int k = 0; k < 4; k++) T.emplace_back([=] { for (int r = k; r < n; r += 4) f(r); }); for (auto &t : T) t.join(); }
/// For each table point: metres of water between it and the sun (per H), and the open part of the sky, in cross-section.
static void bake_light(Tables &t) {
	const int RS = 3, US = 2, nr = 65, nu = NU / US + 1; std::vector<float> path(nr * nu), sky(nr * nu); const double hl = L / 2 / H0, se = js::atan2(SUN.y, js::hypot(SUN.x, SUN.z)) + 0.16, hz = SUN.z / js::hypot(SUN.x, SUN.z), sz = js::cos(se) * hz, sy = js::sin(se);
	V3 dirs[12]; for (int i = 0; i < 12; i++) { double a = PI * (i + 0.5) / 12; dirs[i] = { js::cos(a), js::sin(a), js::sin(a) }; } float *T0 = t.T0.data(), *T1 = t.T1.data(), *pp = path.data(), *ps = sky.data();
	parallel(nr, [=](int r) {
		Row Z(nu), Y(nu), hits; int row = std::min(r * RS, NB - 1); for (int i = 0; i < nu; i++) { int m = std::min(i * US, NU - 1), o = (row * NU + m) * 4; Z[i] = ((double)m / (NU - 1) - 0.5) * 2 * hl + T0[o]; Y[i] = T0[o + 1]; }
		for (int i = 0; i < nu; i++) {
			int a = std::max(i - 1, 0), c = std::min(i + 1, nu - 1); double tz = Z[c] - Z[a], ty = Y[c] - Y[a], tl = js::hypot(tz, ty); if (tl == 0) tl = 1; tz /= tl; ty /= tl; double nz = -ty, ny = tz, pz = Z[i] + nz * 0.004, py = Y[i] + ny * 0.004;
			auto cast = [&](double dz, double dy, bool all) { hits.clear(); for (int j = 0; j < nu - 1; j++) { double ez = Z[j + 1] - Z[j], ey = Y[j + 1] - Y[j], den = dz * ey - dy * ez; if (js::abs(den) < 1e-9) continue; double qz = Z[j] - pz, qy = Y[j] - py, q = (qz * ey - qy * ez) / den, s = (qz * dy - qy * dz) / den; if (q > 1e-5 && s >= 0 && s < 1) { if (!all) return true; hits.push_back(q); } } return false; };
			cast(sz, sy, true); std::sort(hits.begin(), hits.end()); double w = 0; for (size_t j = 0; j + 1 < hits.size(); j += 2) w += hits[j + 1] - hits[j]; pp[r * nu + i] = (float)w; double v = 0, q = 0; for (V3 d : dirs) { q += d.z; if (d.x * nz + d.y * ny > 0 && !cast(d.x, d.y, false)) v += d.z; } ps[r * nu + i] = (float)(v / q);
		}
	});
	auto S = [&](const float *A, int r, int i) { double fr = fmin2((double)r / RS, nr - 1.001), fi = (double)i / US; int a = (int)fr, c = (int)fi; double x = fr - a, y = fi - c; int n = std::min(c + 1, nu - 1); return lerp(lerp(A[a * nu + c], A[a * nu + n], y), lerp(A[(a + 1) * nu + c], A[(a + 1) * nu + n], y), x); };
	for (int r = 0; r < NB; r++) for (int i = 0; i < NU; i++) { int o = (r * NU + i) * 4; T1[o + 2] = (float)S(pp, r, i); T1[o + 3] = (float)S(ps, r, i); }
}
Tables build_tables() {
	Tables t; t.T0.assign(NU * NB * 4, 0.f); t.T1.assign(NU * NB * 4, 0.f); float *T0 = t.T0.data(), *T1 = t.T1.data();
	parallel(NB, [=](int r) {
		double b = BMAX * r / (NB - 1); Row row[3];
		if (b < 1.06) { plunging_row(fmin2(b, 0.9), row); double sig = lerp(5.5, 1.1, smoothstep(0.3, 0.62, b)); blur(row[0], sig); blur(row[1], sig); blur(row[2], 2); if (b > 0.88) { Row w[3]; bore_row(b, w); double k = smoothstep(0.88, 1.06, b); for (int c = 0; c < 3; c++) for (int i = 0; i < NU; i++) row[c][i] = lerp(row[c][i], w[c][i], k); } } else bore_row(b, row);
		const double hl = L / 2 / H0; for (int i = 0; i < NU; i++) {
			int o = (r * NU + i) * 4; double q = ((double)i / (NU - 1) - 0.5) * 2 * hl; T0[o] = (float)row[0][i]; T0[o + 1] = (float)row[1][i]; T0[o + 2] = (float)row[2][i]; double e = (q - ZR_TIP) / 0.16;
			double tip = js::exp(-(e * e)) * smoothstep(0.46, 0.62, b) * (1 - smoothstep(0.95, 1.05, b)), white = smoothstep(0.86, 1.0, b) * smoothstep(-3.2 - b, -0.9, q) * (1 - smoothstep(0.1, 0.7, q)) * (1 - 0.55 * smoothstep(1.2, 2, b)); T0[o + 3] = (float)fmax2(tip, white);
		}
		const double dz = L / (NU - 1); for (int i = 0; i < NU; i++) { int o = (r * NU + i) * 4, lo = std::max(i - 1, 0), hi = std::min(i + 1, NU - 1), a = (r * NU + lo) * 4, c = (r * NU + hi) * 4; double w = 1 / (dz * (hi - lo)); T1[o] = (float)(((double)T0[c] - T0[a]) * w); T1[o + 1] = (float)(((double)T0[c + 1] - T0[a + 1]) * w); }
	});
	bake_light(t); return t;
}
const Tables &tables() { static const Tables t = build_tables(); return t; }
}
