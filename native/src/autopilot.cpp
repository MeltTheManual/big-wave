// Autopilot. It plays with the same buttons as a person. Calm water: soft turns. A real wave: ride along it (up, down, a jump, the tube), or jump over it, or roll over it.
#include "game.h"
namespace surf {
static double sea_(double a) { return js::atan2(js::sin(a), -js::cos(a)); }          // heading: a = angle away from straight out to sea, + = toward +x
static bool has(const std::vector<const char *> &v, const char *id) { for (const char *q : v) if (!strcmp(q, id)) return true; return false; }
/// Steering for a heading, measured on the unrolled face.
double Autopilot::yaw(double want, double k, double max) { V2 u = unroll(R.fwd, R.s.n); double d = wrap_angle(want - js::atan2(u.x, u.y)); return js::abs(d) < 0.03 ? 0 : -clamp(d * k, -max, max); }
const Input &Autopilot::update(double dt) {
	Rng &r = rand; t += dt; I.x = 0; I.jump = false; I.trick.def = nullptr; if (R.mode == Mode::wipeout) { plan.on = false; return I; } if (R.mode == Mode::air) { in_air(); return I; } if (R.line) { ride_line(dt); return I; } seg.on = false;
	R.surf.at(0); const Surf &S = R.surf; bool have = false; NextWave n; int id = -1; bool soft = false;   // the next real wave out at sea
	for (int i = 0; i < NWAVES; i++) { if (S.A[i * 4 + 1] * (1 - R.F.quiet) < 2.3) continue; NextWave w = S.wave(i, R.p.x, R.p.z); if (w.dist > -5 && (!have || w.dist < n.dist)) { have = true; n = w; id = R.F.waves[i].id; soft = R.F.waves[i].soft; } }
	const Sample &s = R.s; bool front = s.wave >= 0 && s.H > 2.3 && s.n.z > 0.08 && s.y01 > 0.06 && s.rel > -14; if (R.lineAgain) return I;
	if (!have || n.dist > 75) { I.x = yaw(sea_(0.75 * js::sin(t * 0.42)), 0.9, 0.55); return I; }
	if (!plan.on || plan.id != id) { int k = count++ % 5, act = soft ? (r() < 0.6 ? 0 : 2) : k == 1 || k == 3 ? 1 : 0; plan.on = true; plan.id = id; plan.act = act; plan.side = r() < 0.5 ? -1 : 1; plan.late = 0.2 + r() * 0.25; }   // act: 0 = along the wave, 1 = jump, 2 = over it
	if (n.b > 0.56 && n.dist < 30) { I.x = yaw(sea_(1.2 * R.open_side(R.p.x, R.p.z, n.i)), 2, 1); return I; }
	if (plan.act == 0 && front && s.y01 > plan.late) { I.x = plan.side; return I; }                                             // out to sea, D is +x
	I.x = yaw(sea_(0.3 * plan.side)); if (plan.act == 1) I.jump = front && s.y01 > 0.28 && !(R.v.y > 3 && s.y01 > 0.76 && s.n.y < 0.75); return I;
}
/// Along the wave: short acts, one after the other. up +1 = toward the wave.
void Autopilot::ride_line(double dt) {
	Rng &r = rand; const Line &l = R.ln; if (!seg.on) { seg.on = true; seg.t = 1.2 + r(); seg.up = 0; seg.n = 0; seg.jump = false; } auto &g = seg; g.t -= dt;
	if (g.t <= 0) { g.n++; bool tube = R.mode == Mode::tube || R.s.b > 0.5; double w = r(); g.jump = false; if (tube) { g.up = w < 0.25 ? 1 : 0; g.t = 1 + r(); } else if (l.t > 19 && w < 0.35) { g.up = 1; g.t = 3; } else if (g.up == 0 && w < 0.35 && !l.soft && l.t > 2.5) { g.jump = true; g.t = 0.45; } else if (g.up == 0) { g.up = w < 0.7 ? 1 : -1; g.t = 0.55 + r() * 0.5; } else { g.up = r() < 0.45 ? -g.up : 0; g.t = 0.6 + r() * 1.3; } }
	I.x = -l.side * g.up; I.jump = g.jump;
}
void Autopilot::in_air() {
	Rng &r = rand; double left = R.landOn ? R.land.in : 0; if (R.airT < 0.05 || !at.on) { at.on = true; at.yawOn = false; at.done = 0; at.wait = 0.1 + r() * 0.12; }
	if (!R.lineAir) { if (!at.yawOn) { at.yawOn = true; at.yaw = R.front ? R.psi : sea_((r() - 0.5) * 1.2); } I.x = -clamp(wrap_angle(at.yaw - R.psi) * 1.2, -0.55, 0.55); }
	if (!R.trickOn && !R.pendOn && R.airT > at.wait && at.done < 2 && left > (at.done != 0 ? 1.45 : 0.9)) {
		std::vector<const Trick *> ok; for (const Trick &q : TRICKS) if (needs(q) < left - 0.1 && !has(recent, q.id)) ok.push_back(&q); std::stable_sort(ok.begin(), ok.end(), [](const Trick *a, const Trick *b) { return a->points > b->points; });
		if (!ok.empty()) { const Trick *q = ok[(size_t)js::floor(r() * std::min((int)ok.size(), 6))]; recent.push_back(q->id); if (recent.size() > 5) recent.erase(recent.begin()); I.trick.def = q; I.trick.dir = r() < 0.5 ? -1 : 1; at.done++; at.wait = R.airT + 0.1; } else at.done = 9; }
}
}
