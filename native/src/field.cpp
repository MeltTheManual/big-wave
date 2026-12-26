#include "field.h"
namespace surf {
/// The story of the sea: height of each wave in metres, again and again. Under SOFT = slow swell that never breaks. Between the real waves the water is calm.
static const double STORY[] = { 3.6, 0.7, 8, 0.6, 0.7, 0.6, 0.7, 0.5, 0.6, 11, 0.7, 0.5, 0.8, 0.6, 3.2, 0.7, 14, 0.6, 0.8, 0.5, 9, 0.7, 0.6, 4.2, 0.6, 0.7, 12.5, 0.5, 0.7, 0.6, 0.8, 7.5, 0.6, 0.7 };
constexpr int NSTORY = sizeof(STORY) / sizeof(double);

double bend(double x) { static thread_local double lx = 1e300, lv = 0; if (x == lx) return lv; lx = x; return lv = 5 * js::sin(x * 0.0113) + 3 * js::sin(x * 0.0271 + 1.3); }
static const double KN_A[] = { -175, -60, -46, -21, -6, 8, 28, 75 }, KN_B[] = { 2, 1.0, 0.88, 0.72, 0.565, 0.455, 0.37, -1 }, KN_W = 7;
static double phase_raw(double a, double base) { if (a >= KN_A[7]) return base; for (int i = 6; i >= 0; i--) if (a >= KN_A[i]) return lerp(KN_B[i], i == 6 ? base : KN_B[i + 1], (a - KN_A[i]) / (KN_A[i + 1] - KN_A[i])); return 2; }
static double phase_b(double a, double base) { return (phase_raw(a - KN_W, base) + 2 * phase_raw(a - KN_W / 2, base) + 2 * phase_raw(a, base) + 2 * phase_raw(a + KN_W / 2, base) + phase_raw(a + KN_W, base)) / 8; }
/// Rounded distance along the crest to the nearest break peak, 0..SECTION/2.
static double peak_dist(double x) { double h = SECTION / 2, f = x / SECTION - js::floor(x / SECTION), k = js::abs(f - 0.5) * SECTION, d = js::sqrt(k * k + 144) - 12, e = h - d; return h - (js::sqrt(e * e + 144) - 12); }

static const double MOVE = 40;   // m/s
WaveField::WaveField(uint32_t seed) {
	const Tables &t = tables(); T0 = t.T0.data(); T1 = t.T1.data(); rand.a = seed; for (int i = 0; i < NWAVES; i++) waves[i] = spawn((i - 5) * L + 40, 0); refresh(); pA = A; pB = B;
}
Wave WaveField::spawn(double zc, double playerX) {
	Wave w; int n = count++; w.id = n; w.zc = zc; w.off = playerX + (rand() - 0.5) * 70; double h = STORY[n % NSTORY], k = 0.93 + 0.14 * rand(); h = h * k; w.h = h * flat; w.soft = h < SOFT; w.seed = hash1(n + 3) * 50; return w;
}
void WaveField::update(double dt, V3 player) {
	pA = A; pB = B; prev_time = time; time += dt;
	double target = clamp((player.z - zone) * 0.35, -9, 8); zoneV += (target - zoneV) * (1 - js::exp(-dt * 0.8)); zone += zoneV * dt; int reset = -1;
	if (dt > 0) { double v = px_set ? clamp((player.x - px) / dt, -25, 25) : 0; px = player.x; px_set = true; pvx = pvx + (v - pvx) * (1 - js::exp(-dt / 2)); }
	if (dt > 0 && px_set) vx += (clamp((player.x - ex) / dt, -25, 25) - vx) * (1 - js::exp(-dt / 0.7)), sea += (clamp((ez - player.z) / dt, 0, 16) - sea) * (1 - js::exp(-dt / 1.5)); ex = player.x; ez = player.z; if (calmT > 0 || !asks.empty()) plans(dt);
	for (Wave &w : waves) {
		if (w.plan.on) { WavePlan &q = w.plan; q.hv += (q.w * q.w * (q.goal - w.h) - 2 * q.w * q.hv) * dt; w.h = fmax2(0.3, w.h + q.hv * dt); q.hard = clamp(q.hard + (q.calm ? -dt / 2.5 : dt / 3), 0, 1); q.base += clamp((q.calm ? 0 : 0.31) - q.base, -0.1 * dt, 0.1 * dt); }
		// better: an ordered wave stays open where he will meet it, also when he turns round after the order. Far away nobody sees that its open part moves along
		if (w.plan.on && !w.plan.calm && !w.taken) { const double t = eta(w); if (t > 1.6 && t < 16) { const double mid = player.x + vx * fmin2(t, 6) + w.plan.side * 38; double e = mid - w.off; e -= js::round(e / SECTION) * SECTION; const double free = w.plan.side ? 12 : 55, go = js::sign(e) * fmin2(MOVE, fmax2(0, js::abs(e) - free)); w.offV += (go - w.offV) * (1 - js::exp(-dt * 2)); } else w.offV *= js::exp(-dt * 2); }
		w.zc += C * dt; w.off += w.offV * dt; Ride &r = w.ride;
		if (w.taken) {
			if (r.free && r.hold > 0) r.hold -= dt;
			else if (r.free) { double k = 1 - js::exp(-dt); w.offV -= w.offV * k; bool weak = r.tired || r.size < 0.6; r.Rv += ((weak ? -30 : 9) - r.Rv) * k; if (weak) { r.sizeV = r.size > 0.6 ? -0.2 : -0.05; r.baseV = -0.1; } if (r.R < LOCK - 5) r.Rv = 0; }
			r.R += r.Rv * dt; r.size = fmax2(0.05, r.size + r.sizeV * dt); r.base = clamp(r.base + r.baseV * dt, 0, 0.31);
		}
		if (!w.taken && !w.locked && (w.zc - zone + R0) / C * VPEEL > LOCK - 4) { w.locked = true; w.off = player.x + pvx * 3 + (rand() - 0.5) * 70; if (w.plan.on && w.plan.side) w.off = player.x + pvx * 3 + w.plan.side * 38; }
	}
	for (int i = 0; i < NWAVES; i++) if (waves[i].zc > zone + 3.2 * L) { double m = waves[0].zc; for (Wave &w : waves) m = fmin2(m, w.zc); waves[i] = spawn(m - L, player.x); reset = i; }
	refresh(); if (reset >= 0) for (int j = 0; j < 4; j++) { pA[reset * 4 + j] = A[reset * 4 + j]; pB[reset * 4 + j] = B[reset * 4 + j]; }
}
/// A = crest z, height, section offset, break radius.  B = base phase, seed, speed of the offset, speed of the break.
void WaveField::pack(const Wave &w, int i, Pack &A, Pack &B, double dt) const {
	double zc = w.zc + C * dt, rel = zc - zone; int o = i * 4; const Ride &r = w.ride; A[o] = (float)zc; A[o + 2] = (float)(w.off + w.offV * dt); B[o + 1] = (float)w.seed; B[o + 2] = (float)w.offV;
	if (w.taken) { A[o + 1] = (float)(w.h * (r.size + r.sizeV * dt)); A[o + 3] = (float)(w.soft ? LOCK : fmax2(LOCK, r.R + r.Rv * dt)); B[o] = (float)(w.soft ? 0 : r.base); B[o + 3] = (float)r.Rv; return; }
	if (w.plan.on) { const double k = w.plan.hard; A[o + 1] = (float)w.h; A[o + 3] = (float)lerp(LOCK, fmax2(LOCK, (rel + R0) / C * VPEEL), k); B[o] = (float)w.plan.base; B[o + 3] = (float)VPEEL; return; }
	A[o + 1] = (float)(w.h * lerp(0.22, 1, smoothstep(-460, -130, rel))); A[o + 3] = (float)(w.soft ? LOCK : fmax2(LOCK, (rel + R0) / C * VPEEL)); B[o] = (float)(w.soft ? 0 : lerp(0, 0.31, smoothstep(-330, -80, rel))); B[o + 3] = (float)VPEEL;
}
/// Seconds until the next real wave reaches the place where he is now. -1 = none in sight.
double WaveField::next_in() const { double best = -1; for (const Wave &w : waves) { const double t = eta(w), h = w.plan.on ? w.plan.goal : w.h; if (w.taken || h < SOFT || t < 0) continue; if (best < 0 || t < best) best = t; } for (const WaveAsk &a : asks) if (best < 0 || a.at < best) best = a.at; return best; }
/// From now on the plan moves the height and the steepness of this wave. They start where they are.
void WaveField::order(Wave &w, bool calm) { WavePlan &q = w.plan; if (!q.on) { const int o = int(&w - waves) * 4; q = WavePlan(); q.on = true; q.hard = w.soft ? 0 : 1; q.base = B[o]; w.h = A[o + 1]; } q.calm = calm; }
/// Gives the order to the wave that arrives nearest to the wanted time, but not to one that is nearer than 6 s. Answer: the seconds until it comes.
double WaveField::give(const WaveAsk &a) {
	Wave *b = nullptr; double bd = 1e9; for (Wave &w : waves) { const double t = eta(w); if (w.taken || (w.plan.on && !w.plan.calm) || t < (a.near ? 2.2 : 6)) continue; const double d = js::abs(t - a.at); if (d < bd) { bd = d; b = &w; } } if (!b) return -1;
	const double t = eta(*b); WavePlan &q = b->plan; order(*b, false); const bool low = q.hard < 0.05; q.goal = clamp(a.height, 6.5, 18); q.w = a.near ? 4 / clamp(t - 0.8, 1.6, 9) : 4 / clamp(t - 2.5, 3, 9); q.len = a.length; q.side = a.side; q.tubes = a.tubes; for (int i = 0; i < 4; i++) { q.at[i] = a.tube_at[i]; q.dur[i] = a.tube_for[i]; q.done[i] = false; }
	b->soft = false; if (low && b->locked && q.side) b->off = ex + pvx * 3 + q.side * 38; return t;
}
/// An order for a time when no wave is in sight yet waits until one is there.
double WaveField::ask(const WaveAsk &a) { if (a.at > farthest() + 2) { asks.push_back(a); return a.at; } return give(a); }
/// Low water for the next seconds: waves that would come in this time stay small. The wave that he rides, and one that is nearer than 5 s, run on. An order that is given later wins.
void WaveField::calm(double seconds) { calmT = fmax2(0, seconds); if (seconds <= 0) return; asks.clear(); for (Wave &w : waves) if (!w.taken && w.plan.on && !w.plan.calm && eta(w) >= 5 && eta(w) < calmT) { order(w, true); w.plan.goal = 0.6; w.plan.w = 1; } plans(0); }
void WaveField::plans(double dt) {
	calmT = fmax2(0, calmT - dt); for (size_t i = 0; i < asks.size();) { asks[i].at -= dt; if (asks[i].at <= farthest() + 1) { give(asks[i]); asks.erase(asks.begin() + i); } else i++; }
	for (Wave &w : waves) { const double t = eta(w); if (w.taken || w.plan.on || t < 5 || t > calmT) continue; order(w, true); w.plan.goal = fmin2(w.h, 0.6); w.plan.w = 1; }
}
/// The surfer takes wave i. From now on line.cpp moves its break: off = place of the open face, R = size of the break, size = height, base = steepness.
Wave &WaveField::take(int i) { Wave &w = waves[i]; int o = i * 4; if (!w.taken) { w.taken = true; w.ride = Ride(); w.ride.R = A[o + 3]; w.ride.size = A[o + 1] / w.h; w.ride.base = B[o]; } return w; }
Phase WaveField::phase(double x, int i, const Pack &A, const Pack &B) const {
	int o = i * 4; double seed = B[o + 1]; static thread_local double lx = 1e300, ls = 1e300, s[5];   // finite differences ask for the same place many times
	if (x != lx || seed != ls) { lx = x; ls = seed; s[0] = js::sin(x * 0.21 + seed); s[1] = js::sin(x * 0.53 + seed * 2); s[2] = js::sin(x * 0.021 + seed * 1); s[3] = js::sin(x * 0.047 + seed * 2); s[4] = js::sin(x * 0.118 + seed * 3); }
	double ahead = peak_dist(x - A[o + 2]) - A[o + 3] + 1.5 * s[0] + 0.6 * s[1], k = quiet > 0 ? quiet * (1 - smoothstep(45, 210, js::abs(x - quietX))) : 0;
	return { phase_b(ahead, B[o]) * (1 - k), A[o + 1] * (1 - k * (1 - 0.03)) * (1 + 0.085 * s[2] + 0.06 * s[3] + 0.028 * s[4]), ahead };
}
/// The real shape of the water between the waves: long, slow and low.
double WaveField::chop(double x, double zr, double t) { static const double S[3][5] = { { 0.17, 0.028, 0.088, 0.7, 0.3 }, { 0.09, -0.062, 0.128, 0.9, 2.1 }, { 0.03, 0.11, 0.21, 1.2, 4.0 } }; double h = 0; for (auto &s : S) h += s[0] * js::sin(s[1] * x + s[2] * zr - s[3] * t + s[4]); return h; }
V3 WaveField::position(double x, double zr, int i, const Pack &A, const Pack &B, double t) const {
	if (i < 0) return { x, chop(x, zr, t), zr }; Phase p = phase(x, i, A, B); double u = (zr - bend(x) - A[i * 4]) / L + 0.5, y = table(T0, u, p.b, 1), lip = table(T0, u, p.b, 2);
	return { x, p.H * y + chop(x, zr, t) * lerp(1, 0.2, smoothstep(0.15, 0.6, y)) * (1 - lip), zr + reach(p.H) * table(T0, u, p.b, 0) };
}
SurfaceState WaveField::eval(double x, double zr) const {
	SurfaceState s; int i = cell(x, zr); double e = 0.25, dt = 1.0 / 120; s.wave = i; s.pos = position(x, zr, i); s.tx = sub2(position(x + e, zr, i), position(x - e, zr, i), 1 / (2 * e)); s.tz = sub2(position(x, zr + 0.1, i), position(x, zr - 0.1, i), 5); s.n = norm(cross(s.tz, s.tx)); Pack A2, B2;
	if (i >= 0) {
		pack(waves[i], i, A2, B2, dt); s.vel = sub2(position(x, zr, i, A2, B2, time + dt), s.pos, 1 / dt); Phase r = phase(x, i, A, B); s.b = r.b; s.H = r.H; s.ahead = r.ahead; s.u = (zr - bend(x) - A[i * 4]) / L + 0.5;
		s.lip = table(T0, s.u, r.b, 2); s.foam = table(T0, s.u, r.b, 3); s.y01 = table(T0, s.u, r.b, 1); s.sun_path = table(T1, s.u, r.b, 2) * r.H; s.sky = table(T1, s.u, r.b, 3);
	} else s.vel = sub2(position(x, zr, i, A, B, time + dt), s.pos, 1 / dt);
	return s;
}
}
