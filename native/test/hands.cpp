#include "hands.h"
namespace surf {
typedef std::shared_ptr<Rng> R;
struct Taps { R r; std::vector<int> codes; double g0, g1, h0, h1, off = 0, on = 0; int cur = 0; Taps(R rr, std::vector<int> c, double a, double b, double d, double e) : r(rr), codes(c), g0(a), g1(b), h0(d), h1(e) { on = g0 * (*r)(); }
	void operator()(Sim &s, double t) { if (t > on) { int c = codes[(size_t)((*r)() * codes.size())]; if (cur) s.key(cur, false); cur = c; s.key(c, true); off = t + h0 + (*r)() * (h1 - h0); on = off + g0 + (*r)() * (g1 - g0); } if (off && t > off) { if (cur) s.key(cur, false); cur = 0; off = 0; } } };
/// A beginner who understands the goal: turns to the wave, holds Space on the face, lets go near the top, presses it again in the air, sometimes with A or D. 0.25-0.45 s late. late = he presses the trick button at any time, also much too late.
static Hand casual(R r, bool late) {
	struct S { double next = 0, jumpAt = 0, trickAt = 0, off = 0, side = 0; int seen = 0; }; auto q = std::make_shared<S>(); return [=](Sim &s, double t) { auto &z = *q; const Player &P = s.g.player; const SurfaceState &w = P.surf;
		if (t > z.next && !z.off) { z.next = t + 0.22 + (*r)() * 0.2; double a = js::atan2(P.vel.x, -P.vel.z), want = (js::sin(t * 0.21) > 0 ? 1 : -1) * 0.7, d = wrap_angle(want - a); int see = z.seen; z.seen = P.mode == Mode::air || js::abs(d) < 0.45 ? 0 : (int)js::sign(d); s.key(KD, see > 0); s.key(KA, see < 0); }
		bool up = P.mode == Mode::ride && w.y01 > 0.3 && w.n.z > 0.1 && P.vel.y > 2; if (up && !z.jumpAt) z.jumpAt = t + 0.1 + (*r)() * 0.3; if (z.jumpAt && t > z.jumpAt) s.key(SP, true); if ((P.mode == Mode::air && !z.off) || (z.jumpAt && t > z.jumpAt + 0.8)) { s.key(SP, false); z.jumpAt = 0; }
		if (P.mode == Mode::air && P.air_time > 0.15 && !z.trickAt) { z.trickAt = t + 0.05 + (*r)() * (late ? 2 : 0.6); z.side = (*r)(); } if (P.mode != Mode::air) z.trickAt = 0;
		if (z.trickAt && t > z.trickAt && !z.off) { s.key(KA, z.side < 0.33); s.key(KD, z.side > 0.66); s.key(SP, true); z.off = t + 0.08 + (*r)() * 0.12; z.trickAt = late && (*r)() < 0.5 ? t + 0.3 + (*r)() : t + 9; }
		if (z.off && t > z.off) { s.key(SP, false); s.key(KA, false); s.key(KD, false); z.off = 0; } };
}
template <class... T> static Hand all(T... p) { return [=](Sim &s, double t) { ((*p)(s, t), ...); }; }
Hand hand(const std::string &n, uint32_t seed) {
	R r = std::make_shared<Rng>(Rng{ seed }); auto taps = [&](std::vector<int> c, double a, double b, double d, double e) { return std::make_shared<Taps>(r, c, a, b, d, e); };
	if (n == "left") return [](Sim &s, double) { s.key(KA, true); }; if (n == "right") return [](Sim &s, double) { s.key(KD, true); }; if (n == "space") return [](Sim &s, double) { s.key(SP, true); };
	if (n == "taps") return all(taps({ KA, KD }, 0.3, 1.4, 0.08, 0.5)); if (n == "turns") return all(taps({ KA, KD }, 0.05, 0.4, 0.5, 1.6)); if (n == "jumps") return all(taps({ SP }, 0.4, 2.5, 0.06, 0.9));
	if (n == "spammer") { auto a = taps({ SP }, 0.08, 0.25, 0.04, 0.12), c = taps({ KA, KD }, 0.5, 2, 0.3, 1.5); return all(a, c); } if (n == "mash") { auto a = taps({ KA }, 0.1, 2.5, 0.05, 0.75), b = taps({ KD }, 0.1, 2.5, 0.05, 0.75), c = taps({ SP }, 0.1, 2.5, 0.05, 0.75); return all(a, b, c); }
	if (n == "surfer") { struct S { double next = 0, sp = 0; int cur = 0; }; auto q = std::make_shared<S>(); return [=](Sim &s, double t) { auto &z = *q; const Player &P = s.g.player; const SurfaceState &w = P.surf;   // rides along each wave that comes, with random presses while he is on it
		if (P.line) { if (t > z.next) { if (z.cur) s.key(z.cur, false); double u = (*r)(); z.cur = u < 0.3 ? KA : u < 0.6 ? KD : 0; if (z.cur) s.key(z.cur, true); z.next = t + 0.25 + (*r)() * 1.6; if ((*r)() < 0.22) { s.key(SP, true); z.sp = t + 0.15 + (*r)() * 0.5; } } }
		else if (P.mode == Mode::ride) { bool on = w.H > 2.5 && w.y01 > 0.14 && w.n.z > 0.08; if (on && !z.cur) { z.cur = (*r)() < 0.5 ? KA : KD; s.key(z.cur, true); z.next = t + 0.5; } else if (!on && z.cur && t > z.next) { s.key(z.cur, false); z.cur = 0; } }
		else if (P.mode == Mode::air && P.air_time > 0.25 && !z.sp && (*r)() < 0.05) { s.key(SP, true); z.sp = t + 0.1; } if (z.sp && t > z.sp) { s.key(SP, false); z.sp = 0; } }; }
	if (n == "driver") { struct S { bool on = true; double next, s = 0; }; auto q = std::make_shared<S>(); q->next = 1 + 6 * (*r)(); auto a = taps({ KA, KD }, 0.4, 2.5, 0.2, 1.4), j = taps({ SP }, 2, 7, 0.1, 0.7); return [=](Sim &s, double t) { auto &z = *q; (*a)(s, t); (*j)(s, t);   // drives like a car: W down and up at any time (also on a wave, in the tube, in the air), S sometimes
		if (t > z.next) { z.on = !z.on; s.key(KW, z.on); if (!z.on && (*r)() < 0.3) { s.key(KS, true); z.s = t + 0.4 + 2 * (*r)(); } double u = z.on ? 2 + 10 * (*r)() : 0; if (!z.on) { double b = (*r)(), c = (*r)(); u = 0.2 + 5 * b * c; } z.next = t + u; } if (z.s && (t > z.s || z.on)) { s.key(KS, false); z.s = 0; } }; }
	if (n == "casual") return casual(r, false); if (n == "latehand") return casual(r, true); return [](Sim &, double) {};
}
static double wet_(const Surf &F, V3 p) { Column c = F.column(p.x, p.z); if (!c.n || p.y > c[0].y) return 0; if (c.n < 3) return c[0].y - p.y; return p.y >= c[1].y ? fmin2(c[0].y - p.y, p.y - c[1].y) : p.y > c.last().y ? 0 : c.last().y - p.y; }
static V3 project(const CamOut &cam, V3 p) { V3 d = sub(p, cam.pos), z0 = mul(cam.fwd, -1), x = norm(cross(cam.up, z0)), y = cross(z0, x); double z = dot(d, cam.fwd), k = 1 / js::tan(cam.fov / 2), A = 16.0 / 9; if (z < 0.1) return { 9, 9, z }; return { dot(d, x) * k / A / z, dot(d, y) * k / z, z }; }
Pic look_at(Sim &s) {
	Game &G = s.g; const Player &P = G.player; Surf &F = G.probe.at(0); V3 up = qrot(P.q, { 0, 1, 0 }), mid = mad(P.pos, up, P.mode == Mode::wipeout ? 0.2 : 0.8), m = project(G.cam, mid); int cover = 0; for (int k = 1; k < 16; k++) { double t = 0.03 + 0.94 * k / 16; if (wet_(F, lerp3(G.cam.pos, mid, t)) > 0.12) cover++; }
	return { 0.5 + m.x / 2, 0.5 - m.y / 2, fmax2(js::abs(m.x), js::abs(m.y)), wet_(F, G.cam.pos), cover / 15.0, hyp(G.cam.pos, P.pos) };
}
}
