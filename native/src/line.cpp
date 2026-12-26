// The ride along a wave ("line"). A or D on the face of a wave turns the surfer along it. He then stays in the wave:
//   W must stay down  without it he lets the wave go: the break falls back, he gets slower and the wave runs under him
//   W alone           the wave slowly closes over him: he rides inside the tube, comes out again, and so on
//   key to the wave   up the face. Hold it at the top: over the back, to calm water. In the tube: deeper, more points, more risk
//   key to the shore  down the face and faster. In the tube: out of it
//   Space             jump from the face, with tricks, and land on the same wave
// The surfer is not pushed by forces here. His place on the wave is (x along the crest, g = height on the face 0..1), both moved by critically damped springs, so the ride is always smooth.
// The break of the wave (the place where the lip falls) follows him: this file moves it (WaveField::take), not the other way round.
#include "game.h"
namespace surf {
static const double LATE = 22;                                        // rest metres behind the middle of the wave where he can still take it. The crest is at about 11
static const double HALF = SECTION / 2, CRUISE = 15, MOUTH = 18, LONG = 26, LONG_SOFT = 15;     // m/s along the crest, m, seconds
double face_at(const Surf &S, int i, double x, double g) {
	const float *T = S.f.T0; double zc = S.A[i * 4] + bend(x), b = S.phase(x, i).b, a = 34, c = a; auto y = [&](double q) { return table(T, q / L + 0.5, b, 1); }; while (c > -13.5 && y(c) < g) { a = c; c -= 1; }
	for (int k = 0; k < 14; k++) { double m = (a + c) / 2; if (y(m) < g) a = m; else c = m; } return zc + (a + c) / 2;
}
/// Metres of open face behind him (q measured along his way) and in front of him.
static void room(const Surf &S, int i, double x, double side, double &behind, double &ahead) { double q = side * (x - S.A[i * 4 + 2]); q -= js::round(q / SECTION) * SECTION; double R = S.A[i * 4 + 3]; behind = q + HALF - R; ahead = HALF - q - R; }
static double climb_rate(V3 v, V3 n) { double l = js::hypot(n.y, n.z); if (l == 0) l = 1; return (v.y * n.z - (v.z - C) * n.y) / l; }
/// May he take the wave of sample s now? side = +1 / -1 along x.
bool Rider::can_catch(const Sample &s, double side) {
	if (!(s.wave >= 0 && s.H > 2.3 && s.rel > -13 && s.rel < 24 && s.n.z > 0.04 && s.y01 > 0.1 && s.y01 < (lineAgain ? 0.97 : s.b < 0.56 ? 0.88 : 0.55) && s.b < 0.86 && !(noLine > 0))) return false; double b, a; room(surf, s.wave, s.x, side, b, a); return a > 14;
}
/// Better: a little too late still works. He is at the top or just behind the crest: he comes back over it, and down the face.
bool Rider::can_late(const Sample &s, double side) { if (exact || !(s.wave >= 0 && s.H > 4 && s.rel > -LATE && s.rel < -4 && s.b < 0.5 && !(noLine > 0))) return false; double b, a; room(surf, s.wave, s.x, side, b, a); return a > 20; }
void Rider::start_line(const Sample &s, double side) {
	if (lineAgain && lg.id != F.waves[s.wave].id) stop_line("jump");
	Wave &w = F.take(s.wave); double v = this->v.x * side; bool again = lineAgain && lg.id == w.id; double up = climb_rate(this->v, s.n), tl = js::hypot(s.n.y, s.n.z); if (tl == 0) tl = 1; double bh, ah; room(surf, s.wave, s.x, side, bh, ah);
	Line l; l.id = w.id; l.i = s.wave; l.side = side; l.t = again ? lg.t : 0; l.armed = js::abs(want) < 0.3; if (again && !exact) l.armT = 0.2; l.x = s.x; l.v = { clamp(v, 0, 24), 0 }; l.g = { s.y01, clamp(up * fmax2(0, s.n.z) / tl / s.H, -0.9, 1.4) }; l.roll = { roll, exact ? 0 : rollV }; l.nose = { 0.3, 0 }; l.q = bh - HALF + surf.A[s.wave * 4 + 3]; l.clock = again ? 1.5 : 0; l.soft = w.soft; l.max = w.plan.on && w.plan.len > 0 ? fmax2(8, w.plan.len - 6) /* then the wave gets low in about 6 s */ : w.soft ? LONG_SOFT : LONG; if (dashNow > 0) l.v.x = fmax2(0, l.v.x - dashNow); l.last = p; l.tubes = again ? lg.tubes : 0;
	if (s.b > (exact ? 0.56 : 0.66)) { l.tube = true; l.deep = 5; }   // he is already under the lip. better: under its edge he comes out first, and the wave closes over him later
	if (!exact && (s.n.z < 0.04 || s.y01 > 0.86)) { l.g = { 0.8, 0 }; l.entry = { s.zr - face_at(surf, s.wave, s.x, 0.8), clamp(this->v.z - s.w.z - C, -15, 0) }; }
	l.lift = lift; ln = l; line = true; ybSet = false; lineAgain = false; w.ride.free = false; if (!again) G.emit("line", { { "side", side }, { "soft", w.soft } });
}
/// why: 'let go' W is up, 'top' over the back, 'end' the wave is gone, 'jump', 'fall'
void Rider::end_line(const char *why) {
	if (!line) return; line = false; Wave *w = F.find(ln.id); stall = 0;
	if (!strcmp(why, "jump")) { lineAgain = true; lg = { ln.id, ln.side, ln.t, ln.max + 4, ln.tubes, 3.2 }; return; }
	if (w && w->taken) { Ride &r = w->ride; r.free = true; if (!strcmp(why, "top") || (!exact && !strcmp(why, "let go"))) { if (*why == 'l') leaving = ln.id; r.hold = 2.5; r.Rv = -16; w->offV = ln.side * 12; } } noLine = !strcmp(why, "end") ? 2.5 : 1.6; G.emit("lineEnd", { { "time", ln.t }, { "why", why }, { "soft", ln.soft } });
}
/// Better: the tube answers. Up = deeper, down = out, S = brakes him deeper, W alone holds the middle. deep = 0 at the mouth .. 16 m, 40 % of it in 1.5 s.
void Rider::tube_keys(Line &l, double key, double h) {
	const bool in = mode == Mode::tube, on = key > 0.5 || brakeKey; if (l.warned && !on) l.ease = true; if (on || !in || l.deep < 8.5) l.ease = false;   // from the warning on it is enough to let go
	const double go = !in ? 0 : brakeKey ? 6.8 : key > 0.5 ? 6.4 : key < -0.5 ? -7 : 0, v = l.shove ? -5.5 : l.ease && key >= -0.5 ? -6 : openAsk ? -3 : go != 0 ? go : l.held > 0 ? clamp((7 - l.deep) * 0.25, -0.7, 0.7) : clamp((7 - l.deep) * 1.1, -8, 8);
	if (in && go != 0) l.held = 1; if (!in) l.held = 0; l.deepV += (v - l.deepV) * (1 - js::exp(-h * 9)); l.deep = clamp(l.deep + l.deepV * h, 0, 16); if (l.deep >= 16 && l.deepV > 0) l.deepV = 0; if (in && l.deep < 0.4 && go < 0) l.drop = 1;
}
/// Better: with assist he takes a wave by himself. A key up to 0.9 s later still says to which side: he turns round on the face.
void Rider::other_side(Line &l) {
	const double sd = -l.side; double b, a; room(surf, l.i, l.x, sd, b, a); if (a < 14) return; Wave &w = F.waves[l.i]; Line n = l; n.side = sd; n.v = { -l.v.x, -l.v.v }; n.roll = l.roll; n.nose = { -l.nose.x, 0 }; n.t = 0; n.q = b - HALF + surf.A[l.i * 4 + 3]; n.armed = false; n.self = false; n.clock = 0; n.tube = false; n.dm = 0; l = n; (void)w; G.emit("line", { { "side", sd }, { "soft", w.soft } });
}
/// Moves the break of the wave. Runs also while he is in the air above his wave.
void Rider::steer_break(Line &l, double h) {
	Wave *w = F.find(l.id); if (!w || !w->taken) return; Ride &r = w->ride; const Surf &S = surf; { double q = l.side * (l.x - S.A[l.i * 4 + 2]); q -= js::round((q - l.q) / SECTION) * SECTION; l.q = q; } const double behind = l.q + HALF - S.A[l.i * 4 + 3], in_front = HALF - l.q - S.A[l.i * 4 + 3], v = l.v.x, key = l.key; const bool tube = mode == Mode::tube;
	l.clock += h; double want;
	// the director has asked for tubes at certain seconds of the ride: the wave starts to close so early that he is inside at that time
	WavePlan &pl = w->plan; const bool planned = !exact && pl.on && pl.tubes >= 0; int now = -1; if (planned) for (int i = 0; i < pl.tubes; i++) if (!pl.done[i] && l.t > pl.at[i] - fmax2(0, behind + 16) / 7.2 - 0.5) { if (l.t > pl.at[i] + pl.dur[i] - 1.6) pl.done[i] = true; else now = i; }
	if (planned && now >= 0 && (l.shoot > 0 || l.coast > 0.12) && mode == Mode::tube) { pl.done[now] = true; now = -1; }   // he goes out by himself: this tube does not close again
	if (planned && l.tube && now < 0 && !l.end) { l.tube = false; l.clock = 0; l.deep = 0; l.tubes++; }
	if (!l.tube) { want = l.end ? 95 : 20; if (!l.end && !l.soft && (planned ? now >= 0 && l.coast <= 0.12 : l.clock > (l.tubes ? 3.4 : 1.6)) && behind < 34) { l.tube = true; l.clock = 0; } }
	else if (exact) { l.deep += ((key > 0.5 ? 15 : 7) - l.deep) * (1 - js::exp(-h * 1.1)); want = -MOUTH - l.deep; l.drop = key < -0.5 && tube ? l.drop + h : 0; if ((tubeT > 6.5 && tube && key <= 0.5) || tubeT > 11 || l.drop > 0.3 || l.end) { l.tube = false; l.clock = 0; l.deep = 0; l.tubes++; } }
	else { tube_keys(l, key, h); want = -MOUTH - l.deep; if ((!planned && ((tubeT > 6.5 && tube && key <= 0.5) || tubeT > 11)) || l.drop > 0 || l.end) { if (now >= 0) pl.done[now] = true; l.tube = false; l.clock = 0; l.deep = 0; l.drop = 0; l.tubes++; } }
	// speed at which the break comes to him (+) or falls back (-). Soft limits, so that the lip never jumps.
	double e = want - behind, dm = clamp(e * 1.4 - (!exact && l.tube && tube ? l.deepV : 0), l.tube ? -12 : (!exact && l.coast > 0 ? -26 : -14) - 0.3 * clamp(behind - 40, 0, 80), 15); l.dm = l.dm + (dm - l.dm) * (1 - js::exp(-h * (!exact && l.coast > 0 ? 4 : 2.2)));
	if (!exact && l.coast <= 0) { const double most = lerp(20, 7, smoothstep(0.465, 0.505, s.b) * smoothstep(0.61, 0.57, s.b)); l.dm = clamp(l.dm, -most, lerp(20, 9, smoothstep(0.465, 0.505, s.b) * smoothstep(0.61, 0.57, s.b))); }   // better: while the face at his place becomes steep it moves under him. Slowly, or he slips to the side without a key
	 r.Rv = clamp((62 - r.R) * 0.5, -5, 24);
	// the break in front of him may not run away in plain sight: while it is near it goes back only a little faster than he comes. The break behind him then grows instead.
	{ double far = lerp(4, 45, smoothstep(110, 170, in_front)); if (-2 * r.Rv - l.dm > far) { r.Rv = -(l.dm + far) / 2; if (r.R > 135 && r.Rv > 0) { r.Rv = 0; l.dm = fmax2(l.dm, -far); } } }
	w->offV = l.side * (v - r.Rv - l.dm); l.behind = behind;
}
void Rider::line_step(double h) {
	Line &l = ln; const Surf &S = surf; if (F.waves[l.i].id != l.id) return end_line("end"); Wave &w = F.waves[l.i]; l.t += h;
	if (js::abs(want) < 0.3 || (l.armT -= h) < 0) l.armed = true;   // a key that he holds through a landing counts again after 0.2 s
	 const double key = l.key = l.armed ? -clamp(want, -1, 1) * l.side : 0; const bool tube = mode == Mode::tube; const double cover = smoothstep(0.52, 0.64, s.b);   // key +1 = to the wave (up), -1 = to the shore (down)
	if (!exact && l.self && l.t < 0.95 && js::abs(want) > 0.5) { if (js::sign(want) != l.side) return other_side(l); l.self = false; l.armed = false; }   // the same side: the key says what he does already, it is not "down"
	// with assist he does not lose the wave when the up key is held: he stays under the lip. A second press within 0.4 s takes him over the top, but only high on the face. assist 2 (a fight, quick turns are the spray): never
	const bool upNow = key > 0.5; if (!exact && assist == 1 && upNow && !l.upWas && l.upOff < 0.4 && l.g.x > 0.6 && !tube) l.over = true; l.upOff = upNow ? 0 : l.upOff + h; l.upWas = upNow; const bool stay = !exact && assist > 0 && !l.over;
	// W is up: let the wave go. First out of the tube, then off the wave
	l.coast = gas || (!exact && brakeKey && (tube || l.v.x > 7)) ? 0 /* S: first he gets slower, then he leaves the wave */ : l.coast + h; const bool off = l.coast > 0.12; if (off) { if (l.tube) { l.tube = false; l.deep = 0; l.tubes++; } l.clock = 0; }
	// height on the face and speed along it
	const double low = !exact && off ? smoothstep(0.46, 0.54, fmax2(s.b, S.phase(l.x - l.side * 11, l.i).b)) : cover;   // the lip must also be away from the camera behind him
	double goal = lerp(!exact && off ? 0.84 : l.over ? 0.92 : key > 0.3 ? (stay ? 0.76 : 0.8) : key < -0.3 ? 0.13 : l.soft ? 0.5 : 0.36, 0.2 + 0.05 * key, low); const double g0 = l.g.x; spring(l.g, goal, cover > 0.5 ? 3.6 : !exact && off ? 3.5 : 2.7, h); l.g.x = clamp(l.g.x, 0.07, lerp(0.93, 0.4, cover)); if (!exact && brakeKey && !tube) { l.v.v += (-9.5 * smoothstep(3.5, 6, l.v.x) - l.v.v) * (1 - js::exp(-h * 14)); l.v.x += l.v.v * h; } /* S: at once and evenly */ else spring(l.v, (l.soft ? 11.5 : CRUISE) + (key < 0 ? 4 : key > 0 ? -2 : 0) + (tube ? 1 : 0) - (off ? (cover > 0.05 ? -3 : exact ? 7 : 11) : 0), !exact && off ? 3 : 2.2, h); l.x += l.side * (l.v.x + dashNow) * h; steer_break(l, h);
	// the wave gets tired: first the break falls back, then the wave becomes a low soft swell
	if (!l.end && l.t > l.max && !tube) { l.end = true; l.tube = false; l.clock = 0; } if (l.end && (l.behind > 40 || l.soft)) { w.ride.sizeV += (-0.2 - w.ride.sizeV) * (1 - js::exp(-h * 1.5)); w.ride.baseV = -0.06; }
	// place, velocity and attitude from the wave
	double zr = face_at(S, l.i, l.x, l.g.x);
	if (!exact) {   // better: the shape of the face changes under him, up to 1.3 m to the side in 0.3 s. He does not slip with it: he keeps his place on the wave and gives way slowly. His own way up and down is not late
		const double zc = S.A[l.i * 4] + bend(l.x), zb = (js::abs(l.g.x - g0) < 1e-6 ? zr : face_at(S, l.i, l.x, g0)) - zc; if (!l.first) l.off.x -= zb - l.zr; l.zr = zr - zc; const double most = 1.5; l.off.x = clamp(l.off.x, -most, most); spring(l.off, 0, 2.2, h); zr += l.off.x; if (l.entry.x != 0) { spring(l.entry, 0, 1.7, h); if (js::abs(l.entry.x) < 0.02 && js::abs(l.entry.v) < 0.1) l.entry = {}; zr += l.entry.x; }
	}
	s = S.sample(l.x, zr); V3 v = l.first ? this->v : mul(sub(s.pos, l.last), 1 / h); l.first = false; l.last = s.pos; rest = { l.x, zr }; lift = l.lift *= js::exp(-h * 6); p = s.pos; p.y += lift; { const double k = l.entry.x != 0 ? 0.5 : 0.2; this->v = { lerp(this->v.x, v.x, k), lerp(this->v.y, v.y, k), lerp(this->v.z, v.z, k) }; }
	{ double k = 1 - js::exp(-h * 11); nS = norm({ nS.x + (s.n.x - nS.x) * k, nS.y + (s.n.y - nS.y) * k, nS.z + (s.n.z - nS.z) * k }); } double climb = l.g.v * s.H * 1.5; spring(l.nose, clamp(0.3 - js::atan2(climb, l.v.x) * 1.05, -0.95, 1), 7, h);   // the nose points a little down the face, as on a real board, and follows the way he carves
	V3 n = nS, down = norm(reject(s.tz, n)), along = norm(reject({ l.side, s.tx.y * l.side, s.tx.z * l.side }, n)); fwd = norm(add(mul(along, js::cos(l.nose.x)), mul(down, js::sin(l.nose.x))));
	double turn = clamp((goal - l.g.x) * 1.9 - l.g.v * 0.35, -1, 1) * (1 - 0.6 * cover); spring(l.roll, -l.side * turn * 0.75, 7, h); roll = l.roll.x; rollV = l.roll.v; latA = js::tan(clamp(roll, -1, 1)) * 13; steer += (-l.side * clamp(turn * 1.2, -1, 1) - steer) * (1 - js::exp(-h * 7)); f = js::hypot(l.v.x, climb) + 4; this->l = 0; vr = mul(fwd, f); withWave = 1; wob = fmax2(0, wob); if (exact) revert *= js::exp(-h * 9); idle = 0; omega = 0;
	// over the top: hold the key to the wave
	l.topT = (l.over || (key > 0.5 && !stay)) && l.g.x > 0.7 && cover < 0.15 ? l.topT + h : 0; if (l.topT > 0.35) { release(6); return end_line("top"); }
	if (s.H < 2.1 || (l.g.x > 1 && l.entry.x == 0)) { release(0); return end_line("end"); }
	if (!exact && off && low < 0.1 && mode == Mode::ride && (l.g.x > 0.66 || l.coast > 4)) { const double tl = js::hypot(s.n.y, s.n.z), U = tl > 0 ? (v.y * s.n.z - (v.z - C) * s.n.y) / tl : 0; release(clamp(7.5 - U, 0, 6)); return end_line("let go"); }   // better: W is up: he goes up and rolls out over the top, as a real surfer leaves a wave
	if (exact && off && l.coast > 0.35 && cover < 0.04 && mode == Mode::ride) { release(0); return end_line("let go"); }
	l.shoot = fmax2(0, l.shoot - h); if (mode != Mode::tube) { l.deepT = 0; l.warned = l.soon = false; l.spit = -1; }
	tube_state(s, h);
}
/// Back to the free board with the same speed and direction.
void Rider::release(double up) { double tl = js::hypot(s.n.y, s.n.z); if (tl == 0) tl = 1; V3 q = add(v, mul({ 0, s.n.z / tl, -s.n.y / tl }, up)), rel = reject(sub(q, s.w), s.n); vr = len(rel) > 6 ? rel : mul(fwd, 12); fwd = norm(vr); v = add(vr, s.w); f = len(vr); l = 0; steer *= 0.3; }
/// Better: how long he may stay deep, and when the wave spits him out. Too deep too long: a warning of 1 s, then the white water takes him.
void Rider::tube_time(double h) {
	Line &l = ln; wob = fmax2(0, wob - 0.3 * h); const double most = assist > 0 ? 2.5 : 5, W = warnTime(); const bool deep = l.tube && l.deep > (l.warned ? 11.5 : 12.8); l.deepT = deep ? l.deepT + (l.warned && (l.ease || l.key < -0.5) ? 0 : h) : l.warned ? most * 0.5 : fmax2(0, l.deepT - 1.5 * h);
	if (l.deepT > most && !l.warned) { l.warned = true; G.emit("tubeDanger", { { "time", W } }); } if (!deep) l.warned = false; if (l.warned) wob = fmax2(wob, 0.5 + 0.4 * (l.deepT - most) / W);   // the warning stays until he is out of the deep part, or falls
	if (l.shove && l.deep < 7.5) l.shove = false; if (l.deepT > most + W && !l.shove) { if (tube_safe) { l.shove = true; l.deepT = most * 0.5; l.warned = false; wob = 0.4; } else { end_line("fall"); return wipeout("too deep"); } }
	l.spit = l.tube ? -1 : fmax2(0, (-13.5 - l.behind) / fmax2(4, l.dm) + 0.1 - tubeGone); if (l.spit >= 0 && l.spit < 0.8 && !l.soon) { l.soon = true; G.emit("spitSoon", { { "time", l.spit } }); } if (l.tube) l.soon = false;
}
void Rider::tube_state(const Sample &s, double h) {
	auto &T = tube; T = { 0, 99, 0 }; if (safe > 0) wob = 0;
	if (s.b > 0.45 && s.b < 1.02) { Column c = surf.column(p.x, p.z); double roof = 99; if (c.n >= 3) for (int i = 0; i < c.n; i++) if (c[i].y > p.y + 0.35) roof = c[i].y - p.y; if (roof < 13) { T.inside = smoothstep(0.6, 0.68, s.b) * (1 - smoothstep(0.93, 0.99, s.b)) * smoothstep(0.4, 1.1, roof); T.roof = roof; T.depth = fmax2(0, -s.ahead - MOUTH); } }
	if (mode != Mode::tube && T.inside > 0.4) { if ((tubeWait = tubeWait + h) > 0.12) { set_mode(Mode::tube); tubeT = 0; tubeBest = 0; G.emit("tubeIn", { { "pos", p } }); } } else tubeWait = 0;
	if (mode == Mode::tube) { tubeT += h; tubeBest = fmax2(tubeBest, T.depth); if (exact) wob += h * (T.depth > 13 ? 0.12 + 0.05 * (T.depth - 13) : -0.3); else { tube_time(h); if (mode != Mode::tube) return; } if (T.inside < 0.15) { if ((tubeGone = tubeGone + h) > 0.25) { leave_tube(); if (!exact && ln.shoot > 0) { ln.shoot = 0; return line_jump(0.8); } } } else tubeGone = 0; if (wob >= 1) { end_line("fall"); wipeout("lip"); } } else wob = fmax2(0, wob - h * 0.5);
}
/// Space on the line: up and out over the face, and back to the same wave.
void Rider::line_jump(double power) {
	Line &l = ln; if (mode == Mode::tube) { if (!exact) { l.shoot = 2.5; if (!l.tube) return; } l.tube = false; l.clock = 0; l.deep = 0; l.tubes++; l.v.v += 6; return; }                       // in the tube: shoot out of it
	const Sample s = this->s; V3 v{ l.side * (l.v.x + 1 + dashNow), 7 + 0.32 * s.H + 3 * power + 1.5 * sat(l.g.v), C + 0.8 + 1.6 * l.g.x }; end_line("jump"); takeoff(s, v, true, 12); pop = 0; front = true; la = ln; lineAir = true; lipFree = 0.5; lipZ = s.zr + 1; psi = js::atan2(l.side * 0.95, 0.3); landOn = false;
}
/// While he is in the air above his wave: the break goes on beside him.
void Rider::line_air(double h) {
	Line &l = la; if (F.waves[l.i].id != l.id) { lineAir = false; return; } Wave &w = F.waves[l.i]; l.t += h; if (lineAgain) lg.t = l.t; if (l.t > l.max && !l.end) l.end = true; if (l.end) w.ride.sizeV += (-0.12 - w.ride.sizeV) * (1 - js::exp(-h)); l.x = p.x; l.tube = false; l.clock = 0; l.key = 0; steer_break(l, h); l.clock = 0;
}
}
