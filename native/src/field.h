// The wave model on the CPU. core/waves.gdshaderinc is the same model on the graphics card: change both together, then run core/tests/run.py gpu.
// Water has a rest coordinate (x, zr). A wave passes through the water; the rest coordinate of a drop does not change.
//   u = (zr - zcrest(x)) / L + 0.5       position across the wave cell, 0 = sea edge, 1 = shore edge
//   world = (x, H*T0.y + chop, zr + reach(H)*T0.x)
// T0[b][u] = forward shift/H0, height/H, lip mask, foam source.  T1[b][u] = d(shift)/dzr per H0, d(height)/dzr per H, sun path in water/H, sky visibility.
#pragma once
#include "vec.h"
#include <vector>
#include <algorithm>
namespace surf {
constexpr double L = 104, H0 = 11, C = 13, VPEEL = 17, SECTION = 420, BMAX = 2, ZR_TIP = -1.2, SOFT = 6, LOCK = -90, R0 = 108;
constexpr int NWAVES = 8, NU = 512, NB = 192;
struct Tables { std::vector<float> T0, T1; };
Tables build_tables();
const Tables &tables();                      // made once, at the first call
double bend(double x);                       // slow bend of all crests, m
inline double reach(double H) { return H0 * js::pow(sat(H / 7), 1.5); }
struct Pack { float a[NWAVES * 4] = {}; float &operator[](int i) { return a[i]; } float operator[](int i) const { return a[i]; } };
struct Ride { double R = 0, Rv = 0, size = 1, sizeV = 0, base = 0, baseV = 0, hold = 0; bool free = false, tired = false; };   // the break of a wave that the surfer has taken
/// What the director asked for (Sim.waves). A wave without a plan behaves as the story of the sea says.
struct WavePlan { bool on = false, calm = false; double goal = 0, w = 1, hv = 0, hard = 1, base = 0, len = 0; int side = 0; int tubes = -1; /* -1 = the tube comes and goes by itself */ double at[4] = {}, dur[4] = {}; bool done[4] = {}; };
struct WaveAsk { double at = 0, height = 9, length = 0; int side = 0, tubes = -1; double tube_at[4] = {}, tube_for[4] = {}; bool near = false; };
struct Wave { int id = -1; double zc = 0, h = 0, offV = 0, off = 0, seed = 0; bool locked = false, soft = false, taken = false; Ride ride; WavePlan plan; };
struct Phase { double b = 0, H = 0, ahead = 1e3; };
struct SurfaceState { V3 pos, tx, tz, n, vel; int wave = -1; double u = 0, b = 0, H = 0, ahead = 1e3, lip = 0, foam = 0, sun_path = 0, sky = 1, y01 = 0; };

struct WaveField {
	const float *T0, *T1; Rng rand; double time = 0, prev_time = 0, zone = 0, quiet = 0, quietX = 0, zoneV = 0, px = 0, pvx = 0, zoneRate = 0; bool px_set = false, rate_set = false; int count = 0; Wave waves[NWAVES], dead; Pack A, B, pA, pB; double flat = 1;   // flat 0 = a sea without waves (tests)
	explicit WaveField(uint32_t seed = 7);
	Wave spawn(double zc, double playerX);
	void update(double dt, V3 player);
	// waves on command. All changes are made far out or slowly: a wave grows out of the low swell while it comes in
	std::vector<WaveAsk> asks; double calmT = 0, ex = 0, ez = 0, sea = 0, vx = 0; /* sea = his mean speed out to the waves */ double eta(const Wave &w) const { return (ez - w.zc - bend(ex)) / (C + sea); }
	double ask(const WaveAsk &a); double farthest() const { double m = 0; for (const Wave &w : waves) if (!w.taken) m = fmax2(m, eta(w)); return m; } double give(const WaveAsk &a); void order(Wave &w, bool calm); void calm(double seconds); double next_in() const; void plans(double dt);
	void refresh() { for (int i = 0; i < NWAVES; i++) pack(waves[i], i, A, B, 0); }
	void pack(const Wave &w, int i, Pack &A, Pack &B, double dt) const;
	Wave &take(int i);
	Wave *find(int id) { for (Wave &w : waves) if (w.id == id) return &w; return nullptr; }
	int cell(double x, double zr) const { return cell(x, zr, A); }
	static int cell(double x, double zr, const Pack &A) { double q = zr - bend(x); for (int i = 0; i < NWAVES; i++) if (js::abs(q - A[i * 4]) <= L / 2) return i; return -1; }
	Phase phase(double x, int i, const Pack &A, const Pack &B) const;
	static double chop(double x, double zr, double t);
	V3 position(double x, double zr, int i, const Pack &A, const Pack &B, double t) const;
	V3 position(double x, double zr, int i) const { return position(x, zr, i, A, B, time); }
	SurfaceState eval(double x, double zr) const;
};
/// One value of a table (bilinear). c = column 0..3.
inline double table(const float *T, double u, double b, int c) {
	double x = sat(u) * (NU - 1), y = sat(b / BMAX) * (NB - 1); int i = (int)x, j = (int)y; if (i > NU - 2) i = NU - 2; if (j > NB - 2) j = NB - 2; double f = x - i, g = y - j; const float *o = T + (j * NU + i) * 4 + c; constexpr int n = NU * 4;
	return (o[0] * (1 - f) + o[4] * f) * (1 - g) + (o[n] * (1 - f) + o[n + 4] * f) * g;
}
}
