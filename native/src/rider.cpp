// Board physics on the wave, 120 Hz, output interpolated to the frame time.
// On the water the state is the rest point plus vr, the board velocity relative to the water. The world velocity is vr + w, where w is the water velocity from the wave field.
// World velocity is kept from step to step, so water that rises up the face carries the board up, and the wave gives speed without a hidden motor. Drag, rail grip and gravity act on vr.
// Like a car: W (gas) makes him go, without it he gets slower and stops, S brakes and goes slowly back. At rest nothing moves him: `park` holds the place.
#include "game.h"
namespace surf {
static const double STEP = 1.0 / 120, G0 = 9.81, GAIR = 15.5, RIDE = 21, CALM = 13.5, MOUTH = 18; static const V3 UP{ 0, 1, 0 };   // MOUTH: the roof covers the rider from about 18 m behind the point where the lip starts to throw
static const double LATE_ = 22;
static double hop_low(double v) { return v > 8 ? 99 : v; }                    // a hop from rest stays a hop from rest; from about 8 m/s on the flight has its full length
static double toward(double a, double b, double d) { return a + clamp(b - a, -d, d); }
static double turn_ease(double t) { return t - 0.8 * js::sin(TAU * t) / TAU; }  // trick progress to turn angle: soft start and stop, steady middle

Rider::Rider(Game &game) : G(game), F(game.field), surf(game.field), look(game.field), P(game.player), exact(game.exact) { t = F.time; reset(0, -60, 1); }
void Rider::reset(double x, double zr, double side, double f0) {
	if (line || lineAir || lineAgain) stop_line("fall");
	t = F.time; surf.at(0); rest = { x, zr }; s = surf.sample(x, zr); mode = Mode::ride; mt = 0; fwd = norm(reject({ 0.62 * side, 0, -0.78 }, s.n)); vr = mul(fwd, f0); v = add(vr, s.w); p = s.pos; nS = s.n; withWave = 0; steer = 0; roll = 0; omega = 0; omegaV = rollV = slam = 0; leaving = -1; revertV = 0;
	f = f0; l = 0; gas = f0 > 0; brake = false; noGas = 9; still = f0 != 0 ? 0 : 9; air0 = f0; wob = 0; charge = 0; held = false; relT = 9; pumpV = 0; arc = 0; idle = 1; trimY = 0.4; line = lineAir = lineAgain = false; noLine = 0; want = 0; lift = 0; ybSet = false; go = 0; keyT = 0; alert = 0; tubeT = 0; tubeOutT = 9; lipT = 0; stall = 0; airT = 0; lipFree = 0; revert = 0; white = 0;
	dashT = -1; dashNow = 0; safe = 0; rescueT = -1; spin = 0; flip = 0; spinV = 0; trickOn = false; pendOn = false; done.clear(); boost = 0; under = false; latA = 0; qb = qlook(fwd, s.n); tumble = {}; psi = js::atan2(fwd.x, fwd.z); landOn = false; tube = { 0, 99, 0 }; glide(STEP, true); save(); P.q = qb; output(1, 1.0 / 60, true);
}
/// Find open water with a good wave coming.
Rider::Place Rider::good_place(double x, double z) {
	surf.at(0); bool have = false; double best = 0, bX = 0, bZ = 0;
	for (int k = 0; k < 15; k++) { double dx = ((k + 1) >> 1) * 22 * (k & 1 ? 1 : -1), X = x + dx; NextWave n = surf.next(X, z, -38); double Z = clamp(z, n.zc + 50, n.zc + 60), T = 55.0 / 27, a = n.ahead - 17 * T; Sample here = surf.sample(X, Z - 0); double cost = js::abs(dx) + js::abs(Z - z) + 4 * fmax2(0, 75 - a) + (here.b > 0.9 && here.foam > 0.2 ? 60 : 0); if (!have || cost < best) { have = true; best = cost; bX = X; bZ = Z; } }
	double sd = open_side(bX, bZ); return { bX, bZ, sd };
}
/// Direction along the crest (+1 / -1) with more open face on the next wave.
double Rider::open_side(double x, double z, int w) { int i = w >= 0 ? w : surf.next(x, z, 8).i; if (i < 0) return goSide != 0 ? goSide : 1; double a = surf.phase(x + 12, i).ahead, b = surf.phase(x - 12, i).ahead; return a == b ? (fwd.x < 0 ? -1 : 1) : a > b ? 1 : -1; }
/// The ride along a wave is over, also when he is in the air above it. The wave is free again.
void Rider::stop_line(const char *why) {
	if (line) end_line(why);
	else if (lineAgain || lineAir) { int id = lineAgain ? lg.id : la.id; double lt = lineAgain ? lg.t : la.t, lm = lineAgain ? lg.max : la.max; Wave *w = F.find(id); if (w && w->taken) { w->ride.free = true; if (lt > lm) w->ride.tired = true; } noLine = 2; G.emit("lineEnd", { { "time", lt }, { "why", why } }); }
	lineAir = lineAgain = false;
}
void Rider::save() { g0 = g; prev = { mode, p, rest, fwd, nS, qb, lift, spin, flip, roll, steer, f, l, trickOn ? trick.t : 0, v }; }

// ---------------------------------------------------------------- frame
void Rider::update(double dt, const Input &I) {
	double T = F.time; if (T - t > 0.1 || t - T > 0.02) t = T - dt;
	if (I.jump && !held) { held = true; charge = 0; } else if (!I.jump && held) { held = false; relT = 0; relC = fmax2(0.35, charge); on_release(); }
	if (I.trick.def) { pendOn = true; pend = { I.trick.def, I.trick.dir, 0 }; }
	int n = 0; while (t < T - 1e-7 && n++ < 12) { save(); t += STEP; surf.at(t - T); step(STEP, I); } output(clamp(1 - (t - T) / STEP, 0, 1), dt);
}
void Rider::step(double h, const Input &I) {
	mt += h; relT += h; if (held) charge = fmin2(1, charge + h / 0.4); if (pendOn && (pend.age += h) > 0.35) pendOn = false;
	brakeKey = I.brake; gas = I.gas; brake = I.brake && !gas; noGas = gas ? 0 : noGas + h; still = !gas && mode == Mode::ride && js::abs(f) < 1.2 ? still + h : 0;
	double w = clamp(I.x, -1, 1); idle = js::abs(w) > 0.12 ? 0 : idle + h; steer = toward(steer, w, h * (js::abs(w) < js::abs(steer) || w * steer < 0 ? 9 : 6)); stall = toward(stall, fmax2(I.stall, -I.y > 0.5 ? 0.7 : 0), h * 6); trimIn = I.y;
	safe = fmax2(0, safe - h); if (dashT >= 0) dash_step(h);
	if (!exact) {   // better: a turn key that goes down up to 1.5 s before the face, or is held, counts as "this way along the wave"
		const bool on = js::abs(w) > 0.5; if (on && (!keyWas || w * askW < 0)) { const double right = js::abs(fwd.z) > 0.3 ? -js::sign(fwd.z) : 0; askSide = right != 0 ? js::sign(w) * right : js::sign(fwd.x); askW = w; } askT = on ? 1.5 : fmax2(0, askT - h); keyWas = on;
		bigD = 99; bigSide = 0; if (mode == Mode::ride && !line) for (int i = 0; i < NWAVES; i++) { const double d = p.z - surf.A[i * 4] - bend(p.x); if (surf.A[i * 4 + 1] * (1 - F.quiet) > 5.5 && d > -LATE_ && d < bigD) { bigD = d; bigSide = F.waves[i].plan.side ? F.waves[i].plan.side : open_side(p.x, p.z, i); } }
	}
	want = w; keyT = js::abs(w) > 0.5 ? keyT + h : 0; noLine = fmax2(0, noLine - h); if (lineAgain && mode == Mode::ride && ((lg.until -= h) < 0 || (lg.t += h) > lg.max)) stop_line("jump");
	if (!exact && lineAgain && wet(mode) && noGas > 0.12) { const double sd = lg.side; const int id = lg.id; stop_line("let go"); if (Wave *w = F.find(id)) if (w->taken) { w->ride.hold = 2.5; w->ride.Rv = -16; w->offV = sd * 12; leaving = id; } }   // better: he lands on his wave without W: it does not close over him
	if (!exact && revert != 0) { Spr o{ revert, revertV }; spring(o, 0, 7, h); revert = js::abs(o.x) < 1e-4 ? 0 : o.x; revertV = o.v; }
	if (!line) wob = fmax2(0, wob - 0.55 * h); tubeOutT += h; lipFree -= h; pumpV = fmax2(0, pumpV - h * 2.2);
	if (mode == Mode::air) air(h); else if (mode == Mode::wipeout) wash(h); else if (line) { line_step(h); if (line && mode == Mode::ride) mt = fmax2(mt, 0.36); } else ride(h);
	glide(h); if (spy) spy(); if (!(finite(p) && finite(v) && rest.y + fwd.y - (rest.y + fwd.y) == 0)) { double x = prev.p.x == prev.p.x ? prev.p.x : 0, z = prev.p.z == prev.p.z && prev.p.z != 0 ? prev.p.z : F.zone; Place q = good_place(x, z); reset(q.x, q.z, q.side); }
}

/// The physics may turn his speed in one step: at a jump, a landing, the lip, the start and the end of the ride along a wave. The board that everybody sees has mass: what is over a normal force
/// goes into the offset `d`, which a critically damped spring brings back to zero in about a third of a second. In normal motion d is zero, so nothing is late.
void Rider::glide(double h, bool fresh) {
	if (exact) return; if (fresh) { g = Glide(); g.raw = p; g.v = this->s.w; return; }
	const V3 v = mul(sub(p, g.raw), 1 / h), a = sub(v, g.v); g.raw = p; g.v = v; const double j = len(a), free = 0.5; if (j > free) g.dv = mad(g.dv, a, -(1 - free / j));
	const double W = wet(mode) ? 12 : 9, e = js::exp(-W * h); for (int i = 0; i < 3; i++) { double q = (g.dv[i] + W * g.d[i]) * h; g.dv[i] = (g.dv[i] - W * q) * e; g.d[i] = (g.d[i] + q) * e; }
	double m = len(g.d); if (m > 2.6) g.d = mul(g.d, 2.6 / m); g.dip = 0; if (wet(mode)) { slam *= js::exp(-h * 3); const double in = dot(g.d, this->s.n), deep = 0.04 + clamp(slam * 0.006, 0, 0.12); if (in < -deep) g.dv = mad(g.dv, this->s.n, (700 * (-deep - in) - 52 * fmin2(0, dot(g.dv, this->s.n))) * h); g.dip = fmin2(0, dot(g.d, this->s.n)); }   // a hard landing pushes the board under for a moment
}

// ---------------------------------------------------------------- on the water
/// better: without W he sits back on the tail and brakes: about 10 m and 2 to 3 s from full speed. The first moment and the last metre are soft.
double Rider::coast_drag(double f) const { const double v = js::abs(f); return -js::sign(f) * fmin2(fmax2(14.5, v * v / 9.5), 4 * v + 0.12 * fmin2(1, v * 20)) * lerp(0.35, 1, smoothstep(0, 0.18, noGas)); }
void Rider::ride(double h) {
	const Sample s = this->s; V3 n = s.n, fwd = norm(reject(this->fwd, n)), side = cross(fwd, n), vr = this->vr; double f = dot(vr, fwd);
	peel = VPEEL * (C - (F.rate_set ? F.zoneRate : F.zoneV)) / C; const bool front = s.wave >= 0 && s.H > 2.3 && s.rel > -15 && n.z > 0.08 && s.y01 > 0.03; double tl = js::hypot(n.y, n.z); if (tl == 0) tl = 1; const V3 tu{ 0, n.z / tl, -n.y / tl }; const double uw = dot(s.w, tu) - C * tu.z, U = dot(v, tu) - C * tu.z, up = dot(fwd, tu); const bool inTube = mode == Mode::tube; this->uw = uw;
	// take the wave: A or D on the face, or he already goes along it. After a jump from the wave he finds it again by himself.
	if (front && gas) { double right = js::abs(fwd.z) > 0.3 ? -js::sign(fwd.z) : 0, sd = lineAgain ? (!exact && fwd.x * lg.side < -0.35 ? js::sign(fwd.x) : lg.side) /* better: he landed the other way round: no half turn on the spot */ /* he asked for this side a moment before */ : !exact && askT > 0 && askSide != 0 ? askSide : assist > 0 && idle > 0.5 && s.H > 5.5 && s.y01 > 0.76 && bigSide != 0 ? bigSide : keyT > 0.07 ? (right != 0 ? js::sign(want) * right : js::sign(fwd.x)) : (js::abs(fwd.x) > 0.8 && (s.rel > 0 || inTube)) || (s.b > 0.56 && js::abs(fwd.x) > 0.4) ? js::sign(fwd.x) : 0; if (sd != 0 && can_catch(s, sd)) { const bool self = !exact && assist > 0 && !lineAgain && askT <= 0 && keyT <= 0.07; start_line(s, sd); ln.self = self; return line_step(h); } }
	if (!exact && gas && askT > 0 && askSide != 0 && s.wave >= 0 && s.rel < -4 && (n.z < 0.08 || s.y01 > 0.86) && can_late(s, askSide)) { start_line(s, askSide); return line_step(h); }
	{ double near = 0; for (int i = 0; i < 8; i++) { double dz = p.z - surf.A[i * 4] - 5, Hq = surf.A[i * 4 + 1] * (1 - F.quiet); if (Hq > 2.3 && dz > -12) near = fmax2(near, (Hq > 5.5 ? 1 : 0.45) * (1 - smoothstep(65, 120, dz))); } alert += (near - alert) * (1 - js::exp(-h * 0.8)); }   // 0 = calm water, 1 = a real wave is near
	{ double along = s.wave >= 0 && s.H > 2.3 && s.b < 1 && s.rel > -14 && s.rel < 18 && fwd.z > -0.45 && up < 0.35 ? 1 : 0; withWave += ((inTube ? 1 : along) - withWave) * (1 - js::exp(-h * 5)); }
	// turn: the arc radius is speed / rate, about 9 m at low speed and 13-18 m at full speed
	double wMax = fmin2(2.5, 30 / fmax2(f, 7)) * (1 + 0.3 * stall) * (inTube ? 0.55 : 1) * lerp(0.36, 1, smoothstep(0, 5, js::abs(f))), om = steer * wMax;   // at rest he turns on the spot, slowly
	if (gas && idle > 0.05) om += steer_help(h, s, fwd, side, tu, up, uw, f, front, inTube);
	// better: a big wave is near and he asks for a side: he does not turn in circles until it comes, he waits for it in a long turn, half along the crest, half out to sea
	if (!exact && gas && askT > 0 && askSide != 0 && !front && !inTube && bigD < 40 && bigD > 0 && noLine <= 0) { const double a = js::atan2(fwd.x, -fwd.z), e = wrap_angle(askSide * 62 * DEG - a); om = lerp(om, clamp(2.2 * e, -1.6, 1.6), smoothstep(40, 30, bigD)); }
	if (assist > 0 && gas && idle > 0.3 && !inTube && fwd.z > -0.6 && (!front || s.b > 0.95)) { const double a = js::atan2(fwd.x, -fwd.z); om += clamp(-1.6 * a, -1.2, 1.2) * smoothstep(0.3, 0.8, idle); }   // only with the action: the wave is over, he comes round to the sea by himself
	if (exact) omega += (om - omega) * (1 - js::exp(-h * 14));
	else { Spr o{ omega, omegaV }; spring(o, om, lerp(19, 13, smoothstep(6, 22, js::abs(f))), h); omega = o.x; omegaV = o.v; }   // better: the board has weight. The turn starts and ends softly, a little slower at high speed, and never with a corner
	double a = omega * h; fwd = norm(add(mul(fwd, js::cos(a)), mul(side, js::sin(a)))); side = cross(fwd, n); f = dot(vr, fwd); double l = dot(vr, side);
	// forces along the surface
	double gap = front ? 20 : nextOn ? nextWave.dist : 50, close = s.wave >= 0 && s.H > 2.3 && s.rel > 0 ? 1 - smoothstep(10, 45, s.rel) : 0, shoreward = s.y01 < 0.12 ? sat(fwd.z) * (1 - withWave) : 0;
	double vc = lerp(CALM, RIDE - 11 * close * (1 - go), alert) - 1.5 * alert * smoothstep(48, 80, gap) + 1.6 * fmax2(0, trimIn) - 10 * stall; vc *= 1 - 0.42 * shoreward; if (inTube) { double hold = js::exp(-tubeT / 9); vc = js::hypot(peel, C) + 0.3 * (tube.depth - 11) * hold - 1.3 * (1 - hold) + 5 * fmax2(0, trimIn) - 6 * stall; } if (boost > 0) { boost -= h; vc += 3; }
	// better: behind a wave the water runs back out to sea at up to 14 m/s. A resting board must not be pulled along: there it holds its place over the ground. fs, ls = speed against that hold
	double fs = 0, ls = 0; V3 hold; if (!exact && !gas && s.wave >= 0) { double k = fmax2(smoothstep(-9, -16, s.rel) * lerp(0.92, 0.5, smoothstep(0.4, 0.65, s.y01)) /* high on its back he glides seaward, so the wave leaves him sooner */, smoothstep(2, 1, s.H)); hold = reject({ -s.w.x * k, 0, -s.w.z * k }, n); }
	fs = f - dot(hold, fwd); ls = l - dot(hold, side);
	const double fe = f - dashNow;   // the dash is over by itself: the water does not brake it
	const double park = gas || dashNow > 0 ? 0 : 1 - smoothstep(0.4, 2.6, js::hypot(fs, ls));
	double af = !gas ? (brake ? (f > 0.2 ? -1.1 * f - 7 : 2.4 * (-1.7 - f)) : exact ? -(0.85 * f + 1.7 * clamp(f / 0.6, -1, 1)) : coast_drag(fs - dashNow) * (!front && s.wave >= 0 && s.H > 2.3 && s.rel > 2 && s.rel < 32 && s.b < 0.5 && fwd.z > 0 ? 1 + 0.7 * fwd.z : 1)) : fe < vc ? fmin2(lerp(13, 6, smoothstep(4, 12, fe)) * lerp(0.5, 1, smoothstep(0, 6, fe)), 1.3 * (vc - fe)) : -0.0085 * (fe * fe - vc * vc); if (gas) af -= (0.0065 + 0.008 * stall) * steer * steer * f * js::abs(f) + 0.02 * stall * f * js::abs(f) + white * 4.5 + 4.5 * stall;
	if (!exact && gas && close > 0 && fwd.z < 0 && fe > vc) af -= close * clamp(2 * (fe - vc), 0, 10) * (1 - go);
	if (front && gas && s.ahead > -4 && s.ahead < 26 && s.b < 0.6) af += 3 * (1 - stall);          // pocket: the steep part near the break pushes
	if (fe > 27) af -= 1.6 * (fe - 27);
	double grip = lerp(40, 22, stall), al = -clamp(10 * ls, -grip, grip); latA = omega * f;
	V3 acc = add(add(mul(fwd, af + (gas ? pumpV * 4 : 0)), mul(side, al)), mul(add({ 0, -G0, 0 }, mul(n, G0 * n.y)), 1 - park));
	climbU = U; if (!exact && !gas && front && !inTube && !brake && U < 12) {   // better: W is up on the face, and he moves with the wave. The wave runs on under him: he rolls softly over the top instead of being pushed to the shore
		go += -go * (1 - js::exp(-h * 9)); double cap = lerp(16, 6.2, smoothstep(0, 0.75, s.y01)), k = U > cap ? -fmin2(30, 4 * (U - cap)) : U < 8.5 ? fmin2(22, 4 * (8.5 - U)) : 0; acc = add(acc, mul(tu, k * (1 - park) * smoothstep(12, 10, U)));
	}
	if (front && gas && !inTube) {                                                                   // the climb costs speed near the top, so launches stay in range
		// without Space he gives his speed to the climb and rolls softly over the top. With Space he keeps it for the jump.
		double g1 = held || relT < 0.3 ? 1 : 0; go += (g1 - go) * (1 - js::exp(-h * 9)); double soft = lerp(16, 6.2, smoothstep(0, 0.75, s.y01)); if (!exact) { soft = fmax2(soft, uw + lerp(9, 7.6, smoothstep(0, 0.6, s.y01)) * fmax2(up, 0)); }   // better: W = go, also over a wave. The climb slows him down softly, but he always keeps more than 6 m/s through the water
		double fast = lerp(28, lerp(s.b > 0.41 ? 13.5 : 15.5, 2, smoothstep(0.58, 0.68, s.b) * (1 - smoothstep(0.9, 1, s.b))), smoothstep(0.02, 0.7, s.y01)), cap = lerp(soft, fast, go) + dashNow * fmax2(up, 0), low = up > 0.2 && stall < 0.3 ? lerp(5.8, 14.5, go) * fmin2(1, up * 1.3) : -99;
		double k = U > cap ? -fmin2(lerp(75, 30, go), lerp(7, 4, go) * (U - cap)) : U < low ? fmin2(22, 4 * (low - U)) : 0; acc.x += tu.x * k; acc.y += tu.y * k; acc.z += tu.z * k;
	}
	vr = mad(vr, acc, h); if (!gas && !brake && park > 0.98 && len(sub(vr, hold)) < 0.05) vr = hold; pump_work(h, f, s);
	// move through the water: vr = tx * dx + tz * dzr
	V3 tx = s.tx, tz = s.tz; double g11 = dot(tx, tx), g12 = dot(tx, tz), g22 = dot(tz, tz), b1 = dot(vr, tx), b2 = dot(vr, tz), det = fmax2(1e-3, g11 * g22 - g12 * g12), rx = (b1 * g22 - b2 * g12) / det, rz = (b2 * g11 - b1 * g12) / det; rz = clamp(rz, -50, 50);
	// inside a closing barrel the water would carry him round over the falls: the rail holds the wall, and only a rider who keeps climbing loses it
	double wall = front && s.b < 1 ? smoothstep(0.56, 0.64, s.b) * (1 - smoothstep(0.92, 1, s.b)) * smoothstep(0.34, 0.58, s.y01) : 0; if (wall > 0) { rz = fmax2(rz, lerp(rz, C + 3, wall)); vr = add(mul(tx, rx), mul(tz, rz)); wob += h * 1.3 * smoothstep(0.45, 0.62, s.y01) * smoothstep(0.6, 0.66, s.b); }
	rest.x += rx * h; rest.y += rz * h; Sample s2 = surf.sample(rest.x, rest.y); V3 v = add(vr, s.w), r2 = sub(v, s2.w); double vn = dot(r2, s2.n); this->v = v; this->f = f; this->l = l; if (!exact) { this->f = fs; this->l = ls; }
	// leave the water?
	bool top = s2.wave >= 0 && s2.H > 2.3 && s2.y01 > 0.7 && s2.rel > -17 && s2.rel < 1; double pull = vn / h - G0 * s2.n.y; bool rel = relT < 0.17;
	if (top && s2.b < 0.95) {
		bool over = s2.n.y < 0.1 && s2.b > 0.4, jump = held || rel;                                       // only Space makes a jump. Without it he rolls over the wave
		if (over && (jump || s2.b > 0.54) && dot(v, UP) > 3) return off_lip(s2, v, jump);
		double vy = fmin2(6.4, 2.2 + s2.H * 0.6) + (jump ? 1.2 + 2.6 * (rel ? relC * timing() : charge * 0.7) : 0) + (special ? 1 : 0), after = v.y - s2.n.y * vn; double tn = js::hypot(s2.n.y, s2.n.z); if (tn == 0) tn = 1; double rise = (v.y * s2.n.z - (v.z - C) * s2.n.y) / tn;
		if (jump && pull > 0 && after <= vy && v.y > 2 && rise > 4) { double q = v.y > vy ? (v.y - vy) / fmax2(1e-3, v.y - after) : 0; return takeoff(s2, mad(v, s2.n, -vn * q), jump, vy); }   // the path bends over the crest and leaves it when the climb rate is right
	}
	this->s = s2; V3 nf = reject(fwd, s2.n); double vl = len(vr); this->fwd = norm(nf); vr = mad(r2, s2.n, -vn); double k = len(vr); this->vr = k > 1 ? mul(vr, lerp(k, fmax2(k, fmin2(vl, k * 1.02)), 0.5) / k) : vr; p = s2.pos; this->v = add(this->vr, s2.w);
	nS = norm(lerp3(nS, s2.n, 1 - js::exp(-h * lerp(9, 24, s2.H > 2.3 ? smoothstep(0.02, 0.25, s2.y01) : 0)))); double lean = clamp(js::atan(latA / 11), -1.12, 1.12);
	if (exact) roll += (lean - roll) * (1 - js::exp(-h * 11));
	else { lean = clamp(js::atan(lerp(latA, om * f, 0.5) / 11), -1.12, 1.12); Spr o{ roll, rollV }; spring(o, lean, 12, h); roll = o.x; rollV = o.v; }   // better: the rail goes in first, then the board turns
	if (exact) revert *= js::exp(-h * 9);
	cushion(h, s2, rx, rz); if ((nw = nw + 1) % 6 == 0) { nextWave = surf.next(p.x, p.z, -6); nextOn = true; } hazards(h, s2);
}
/// Soft suspension: the height of the board is not the water itself. It falls only with a soft gravity, so it floats over a sharp crest, and it looks a quarter of a second ahead, so it rises early and gently before a steep part. lift = metres above the water.
void Rider::cushion(double h, const Sample &s, double rx, double rz) {
	double Y = s.pos.y, off = t - F.time; if (!ybSet) { ybSet = true; yb = Y; vb = 0; yw = Y; } double v = vb - (13 + 16 * lift) * h, need = -99; const double now = v;
	if (s.H > 2.3 || lift > 0.02) for (double q : { 0.07, 0.14, 0.21, 0.28 }) { look.at(off + q); double x = rest.x + rx * q, z = rest.y + rz * q; need = fmax2(need, (look.pos(x, z, look.cell(x, z)).y - yb) / q - 21 * q); }
	double vw = (Y - yw) / h; yw = Y; if (!exact) { vf += (clamp(vw, -30, 30) - vf) * (1 - js::exp(-h * 30)); if (lift < 3 && v < vf && s.H > 2.3) v += (vf - v) * (1 - js::exp(-h * 40 * (1 - lift / 3))); }   // better: he comes back to the water behind the crest softly
	if (need > v) v = fmin2(need, now + 58 * h); yb += v * h; if (yb <= Y) { yb = Y; v = fmax2(v, fmin2(vw, 30)); if (vw < v && lift == 0) v = vw; } yb = fmin2(yb, Y + (exact ? 2.5 : 2.6)); vb = v; lift = yb - Y; p.y += lift;
}
/// Angle below the crest line that keeps the board at height goal (0..1 of the wave): the board must run down as fast as the water runs up.
double Rider::slant(double goal, double uw, double f) { double rise = clamp((goal - s.y01) * s.H * 1.6, -5, 5); return js::asin(clamp((uw - rise) / fmax2(f, 8), -0.1, 0.95)); }
/// Small, slow help on the face of a wave when the player does not steer: hold the line. On open water he goes straight on, like a car.
double Rider::steer_help(double h, const Sample &s, V3 fwd, V3 side, V3 tu, double up, double uw, double f, bool front, bool inTube) {
	if (front && js::abs(fwd.x) > 0.35 && (inTube || (s.y01 > 0.1 && up < -0.02 && s.n.y < 0.96))) { if (idle < 0.1) trimY = clamp(s.y01, 0.22, 0.62); double ph = slant(lerp(trimY, 0.15, smoothstep(0.48, 0.62, s.b)), uw, f), cur = js::asin(clamp(-up, -1, 1)), rate = clamp((ph - cur) * 4, -1.4, 1.4); return -rate * js::sign(dot(side, tu)) * (inTube ? 1.4 : 0.9) * sat(idle * 3); }
	if (lineAgain) { double d = wrap_angle(js::atan2(lg.side, 0.25) - js::atan2(fwd.x, fwd.z)); return -clamp(d * 2, -1, 1); }   // after a jump from his wave: stay beside it
	return 0;
}
/// Linked turns give speed. A turn counts from about 20 to 110 degrees; long circles and stalls give nothing.
void Rider::pump_work(double h, double f, const Sample &s) {
	double w = omega; if (w * arc < 0 || js::abs(w) < 0.15) { double a = js::abs(arc); if (a > 0.35 && a < 2 && w * arc < 0 && stall < 0.3) { double near = s.wave >= 0 && s.y01 > 0.05 ? 1 : 0.55, p = near * smoothstep(0.35, 0.8, a) * (1 - smoothstep(1.4, 2, a)); if (p > 0.1) { pumpV = fmax2(pumpV, p); G.emit("pump", { { "power", p } }); } } if (w * arc < 0 || js::abs(w) < 0.03) arc = 0; } arc += w * h;
}
void Rider::hazards(double h, const Sample &s) {
	V3 n = s.n; double y = s.y01; tube = { 0, 99, 0 }; white = s.foam > 0.3 && s.b > 0.86 && y > 0.06 ? sat(s.foam * 1.3) * (1 - smoothstep(1.4, 1.95, s.b)) : 0;
	if (white > 0) wob += h * white * (gas ? 1 : 0.15) * (n.z > 0.1 ? (s.b > 1.05 ? 0.8 : 1.4) : 0.6) * (held && s.b > 0.98 ? 0.22 : 1);
	if (s.b > 0.45 && s.b < 1.02 && s.rel > -13 && s.rel < 16) {
		Column col = surf.column(p.x, p.z); double roof = 99; if (col.n >= 3) for (int i = 0; i < col.n; i++) if (col[i].y > p.y + 0.35) roof = col[i].y - p.y;
		if (roof < 12 && y < 0.75) { tube.inside = smoothstep(0.62, 0.7, s.b) * (1 - smoothstep(0.93, 0.99, s.b)) * smoothstep(0.4, 1.1, roof); tube.roof = roof; tube.depth = fmax2(0, -s.ahead - MOUTH); }
		double tall = mode == Mode::tube ? 1.0 : 1.35; V3 hd = mad(p, n, tall); Column hc = surf.column(hd.x, hd.z); bool hit = false; if (hc.n >= 3 && y < 0.8) hit = hd.y < hc[0].y + 0.3 && hd.y > hc[1].y;
		if (mode == Mode::tube && roof < tall + 0.5) wob += h * 1.6; lipT = hit ? lipT + h : 0; if (lipT > (mode == Mode::tube ? 0.22 : 0.16)) return wipeout("lip");
	} else lipT = 0;
	if (mode == Mode::ride && tube.inside > 0.4) { if ((tubeWait = tubeWait + h) > 0.12) { set_mode(Mode::tube); tubeT = 0; tubeBest = 0; G.emit("tubeIn", { { "pos", p } }); } } else tubeWait = 0;
	if (mode == Mode::tube) { tubeT += h; tubeBest = fmax2(tubeBest, tube.depth); if (tube.inside < 0.15) { tubeGone = tubeGone + h; if (tubeGone > 0.3) leave_tube(); } else tubeGone = 0; }
	if (wob >= 1) wipeout(white > 0 ? "whitewater" : mode == Mode::tube ? "lip" : "balance");
}
void Rider::leave_tube() { double time = tubeT; tubeGone = 0; set_mode(Mode::ride); tubeOutT = 0; boost = 2.2; wob *= 0.4; G.emit("tubeOut", { { "time", time }, { "depth", tubeBest }, { "spit", time > 1 } }); if (!exact && time > 1) G.emit("spit", { { "pos", p }, { "vel", v } }); if (time > 0.6) G.emit("lens", { { "amount", 0.6 } }); }

// ---------------------------------------------------------------- take-off
void Rider::on_release() {
	if (mode == Mode::air) { if (airT < 0.1 && !popped) { v.y += 1.8 * relC; popped = true; } return; }
	if (mode == Mode::wipeout) return; if (line) return line_jump(relC); const Sample s = this->s; bool near = s.wave >= 0 && s.b < 0.95 && s.y01 > 0.45 && s.n.z > 0.1 && v.y > 3; if (near || (s.wave >= 0 && s.b > 0.42 && s.b < 1 && s.y01 > 0.08 && s.n.z > 0.1)) { pumpV = fmax2(pumpV, 0.6); return; }   // the crest is close: keep the jump for it. No hop into a lip.
	V3 w = v; w.y += 4 + 2.4 * relC; takeoff(s, w, true, 6, true);
}
void Rider::takeoff(const Sample &sIn, V3 v, bool jump, double vy, bool hop) {
	const Sample s = sIn; if (mode == Mode::tube) leave_tube(); set_mode(Mode::air); air0 = js::hypot(vr.x, vr.z); airT = 0; popped = jump; this->v = v; p = mad(s.pos, s.n, 0.03); p.y += lift; lift = 0; ybSet = false; this->s = s; held = false; charge = 0; relT = 9; spin = flip = spinV = 0; fresh = js::abs(steer) < 0.3;
	qb = qlook(fwd, nS); psi = hop ? js::atan2(fwd.x, fwd.z) : js::atan2(v.x, fmin2(-4, v.z - C)); front = false; y0 = s.pos.y; apex = 0; pop = hop ? 0 : clamp(4.4 - 0.45 * (v.y - 6.4), 1.4, 4.6); predict();
	double power = sat((v.y - 3) / 9); G.emit("takeoff", { { "pos", p }, { "vel", v }, { "power", power }, { "hop", hop }, { "line", lineAgain }, { "timing", jump ? timing() : 0.0 } }); if (!hop) G.emit("lens", { { "amount", 0.25 + 0.3 * power } });
}
/// The face is past vertical. Hit the lip on time and it throws you out in front of the wave; be late and it takes you down.
void Rider::off_lip(const Sample &s, V3 v, bool jump) {
	if (s.b > (jump ? 0.68 : 0.62)) return wipeout("lip");
	double k = jump ? 1 : 0.7; V3 out = mul(norm({ s.n.x, 0, fmax2(0.2, s.n.z) }), 5.5 * k), nv{ v.x + out.x, clamp(v.y * 0.85, 7, 9) + 2 * k, C + 5 + out.z }, pos = s.pos; double zr = s.zr; takeoff(s, nv, true, 10); front = true; lipFree = 0.9; lipZ = zr + 3; psi = js::atan2(nv.x, 12); G.emit("lipHit", { { "pos", pos }, { "power", k } }); G.emit("lens", { { "amount", 0.7 } });
}

// ---------------------------------------------------------------- in the air
/// Follow the fall in 0.07 s steps on the future wave.
void Rider::predict() {
	double vy = v.y + pop * fmax2(0, 1 - airT / 0.13), off0 = t - F.time, q = 0, prevGap = 1; landOn = false;
	for (int k = 1; k < 60; k++) {
		q = k * 0.07; double x = p.x + v.x * q, y = p.y + vy * q - 0.5 * GAIR * q * q, z = p.z + v.z * q; if (y > 18) continue; look.at(off0 + q); Column c = look.column(x, z); Hit g0 = c.n >= 3 && y < c[1].y ? c[2] : c[0]; double gap = y - g0.y;
		if (gap <= 0 && k > 2) { double back = 0.07 * clamp(-gap / fmax2(1e-3, prevGap - gap), 0, 1); q -= back; Sample s = look.sample(x, g0.zr); land = { fmax2(0, q), norm(lerp3(s.n, UP, 0.15)), s.w }; landOn = true; return; } prevGap = gap;
	}
	land = { q, UP, {} }; landOn = true;
}
void Rider::air(double h) {
	if (lineAir) line_air(h);
	withWave *= js::exp(-h * 3); airT += h; v.y -= GAIR * h;  if (pop > 0 && airT < 0.13) v.y += pop * h / 0.13; if ((pc = pc + 1) % 2 == 0 || !landOn) predict(); else land.in = fmax2(0, land.in - h);
	const Land L0 = land; if (js::abs(steer) < 0.15) fresh = true;
	// heading and flight path: steering bends the path, and the path is trimmed so that the board lands pointing where it goes
	double rate = -steer * 0.95; if (idle > 0.15) { double sx = js::sin(psi) < 0 ? -1 : 1, w = front ? js::atan2(0.75 * sx, 0.66) : js::atan2(0.55 * sx, -0.83); rate = clamp(wrap_angle(w - psi) * 1.5, -0.6, 0.6); } psi += rate * h * smoothstep(0.05, 0.4, airT);
	V3 d{ js::sin(psi), 0, js::cos(psi) }, rel{ v.x - L0.w.x, 0, v.z - L0.w.z }; double fd = dot(rel, d), sp = clamp(fd, fmin2(front ? 18 : 15, hop_low(air0)), 26); V3 dv{ d.x * sp - rel.x, 0, d.z * sp - rel.z }; double m = js::hypot(dv.x, dv.z), amax = 10 * h * smoothstep(0, 0.3, airT), kk = m > 1e-6 ? fmin2(1, amax / m) : 0; v.x += dv.x * kk; v.z += dv.z * kk;
	trick_step(h, L0.in);
	// attitude
	double k = 1 - smoothstep(0.12, 0.7, L0.in), hs = js::hypot(v.x, v.z - (front ? 0 : C)), pa = clamp(js::atan2(v.y, fmax2(hs, 6)) * 0.8 + 0.14, -0.5, 1), rl = steer * 0.35; V3 fw{ d.x * js::cos(pa), js::sin(pa), d.z * js::cos(pa) }, side = cross(fw, UP); Q4 q1 = qlook(fw, add(UP, mul(side, js::sin(rl)))), q2 = qlook(reject(d, L0.n), L0.n);
	qb = qslerp(qb, qslerp(q1, q2, k), 1 - js::exp(-h * lerp(5, 13, k) * smoothstep(0, 0.18, airT)));
	// move and touch
	p = mad(p, v, h); Column col = surf.column(p.x, p.z); bool hasHit = false; Hit hit{}; bool top0 = false; const bool was = under;
	if (col.n >= 3) { Hit a = col[0], b = col[1], c = col.last(); if (p.y <= c.y) { hit = c; hasHit = true; } else if (p.y < b.y) under = true; else if (p.y <= a.y) { if (was || p.y < a.y - 1.2) { if (lipFree <= 0) return wipeout("lip"); } else { hit = a; hasHit = top0 = true; } } else under = false; }
	else { under = p.y < 9 && front; if (p.y <= col[0].y) { hit = col[0]; hasHit = top0 = true; } }
	apex = fmax2(apex, p.y - y0); height = p.y - col[col.n >= 3 && under ? col.n - 1 : 0].y; rest = { p.x, (hasHit ? hit : col[under ? col.n - 1 : 0]).zr };
	if (lipFree > 0.3 && hasHit && top0 && !(col.n < 3 && hit.zr > lipZ)) hasHit = false;
	if (hasHit && (airT > 0.12 || hit.y > p.y + 0.3) && !(lipFree > 0.5 && hit.y > p.y + 1)) touch(hit);
}
void Rider::start_trick(const Trick *def, double dir) { trickOn = true; trick = { def, dir != 0 ? dir : 1, 0, 0, 1 }; spinV = 0; spin0 = spin; G.emit("trick", { { "name", def->name }, { "id", def->id }, { "dir", dir } }); }
void Rider::trick_step(double h, double left) {
	if (trickOn) {
		auto &T = trick; double need = (1 - T.t) * T.def->dur; T.rate = toward(T.rate, clamp(need / fmax2(0.1, left - 0.22), 1, 1.6), h * 3); T.time += h; T.t = fmin2(1, T.t + h * T.rate / T.def->dur); double e = turn_ease(T.t); spin = spin0 + T.dir * T.def->spin * e; flip = T.def->flip * e;
		if (T.t >= 1) { spin = spin0 + T.dir * T.def->spin; flip = 0; done.push_back(T.def); trickOn = false; }
	} else {
		if (pendOn && airT > 0.12) { pendOn = false; if (left > (exact ? pend.def->dur * 0.72 : 0.4)) return start_trick(pend.def, pend.dir); G.emit("tooLow", { { "name", pend.def->name } }); }   // no trick that cannot be finished
		// free spin with left / right held; it stops on the nearest good heading when the key is free. Near the water, tail first is a good heading too: no half turn just before the landing
		bool hold = fresh && js::abs(steer) > 0.6 && left > 0.72 && airT > 0.2 && (spinHold = spinHold + h) > 0.25; if (!(js::abs(steer) > 0.6)) spinHold = 0;
		if (hold) spinV = toward(spinV, js::sign(steer) * 6.4, 16 * h); else if (spinV != 0 || js::abs(wrap_angle(spin)) > 1e-3) { double turn = left < 0.8 ? PI : TAU, tgt = js::round((spin + spinV * 0.22) / turn) * turn, e = tgt - spin; spinV += (clamp(e * 9, -9, 9) - spinV) * (1 - js::exp(-h * 14)); if (js::abs(e) < 0.01 && js::abs(spinV) < 0.1) { spin = tgt; spinV = 0; } }
		double b = spin; spin += spinV * h; double full = js::floor((js::abs(spin) + 0.6) / TAU); if (full > js::floor((js::abs(b) + 0.6) / TAU)) { const Trick *d = trick_by_id(full >= 2 ? "spin720" : "spin360"); done.push_back(d); G.emit("trick", { { "name", d->name }, { "id", d->id } }); }
	}
}
void Rider::touch(Hit hit) {
	const Sample s = surf.sample(p.x, hit.zr); V3 rel = sub(v, s.w); double vn = -dot(rel, s.n); bool T = trickOn; Q4 nq = full_q(qb, spin, flip); V3 u = qrot(nq, UP); double tilt = js::acos(clamp(u.y * s.n.y + dot({ u.x, 0, u.z }, { s.n.x, 0, s.n.z }), -1, 1)), e = js::abs(wrap_angle(spin)); bool fakie = e > PI / 2; if (fakie) e = PI - e;
	bool rough = false; const char *why = nullptr; if (airT < (T ? 0.5 : 0.35)) why = nullptr; else if (T && trick.t < 0.72) why = "trick"; else if (e > 1.25) why = "sideways"; else if (tilt > 1.3 && vn > 5) { if (lineAgain && s.wave >= 0 && s.b < 0.8) rough = true; else why = "angle"; } else if (vn > 32) why = "impact"; else if ((T && trick.t < 0.97) || e > 0.5 || tilt > 0.55 || vn > 26 || s.lip > 0.5 || (s.foam > 0.45 && s.b > 0.9)) rough = true;   // back on his own wave: the face catches him
	if (why && safe > 0) { why = nullptr; rough = true; }
	if (!exact) { const V3 hop = sub(p, s.pos); g.d = add(g.d, hop); g.raw = sub(g.raw, hop); }   // the step from his place in the air to the water, up to 1.4 m on the edge of a lip, is a step and not a speed
	p = s.pos; rest = { s.x, s.zr }; this->s = s; if (why) return wipeout(why, vn);
	slam = vn; if (T) done.push_back(trick.def); trickOn = false; V3 d{ js::sin(psi), 0, js::cos(psi) }; fwd = norm(reject(d, s.n)); V3 flat = mad(rel, s.n, vn); double f = clamp(dot(flat, fwd), fmin2(9, hop_low(air0)), 26) * (rough ? 0.72 : 1); V3 side = cross(fwd, s.n); double l = clamp(dot(flat, side), -7, 7); vr = add(mul(fwd, f), mul(side, l)); v = add(vr, s.w); nS = s.n; this->f = f; this->l = l; roll = 0; if (exact) revert = fakie ? PI : wrap_angle(spin); else { revert = wrap_angle(spin + revert); revertV = 0; }   // better: he turns out of a spin softly, from the angle that he really has
	if (rough) wob = fmax2(wob, 0.55); set_mode(Mode::ride); lineAir = false; double time = airT, height = apex; idle = fmin2(idle, 0.2);
	std::vector<std::string> ids; for (const Trick *q : done) ids.push_back(q->id); done.clear(); G.emit("land", { { "pos", p }, { "vel", v }, { "impact", fmax2(0, vn) }, { "quality", rough ? "rough" : "clean" }, { "time", time }, { "height", height }, { "tricks", ids }, { "front", front } }); if (time > 0.8) G.emit("lens", { { "amount", clamp(vn / 34, 0.2, 0.7) } });
}

// ---------------------------------------------------------------- wipeout
void Rider::wipeout(const char *reason, double impact) {
	if (mode == Mode::wipeout) return; if (safe > 0) { wob = 0; lipT = 0; return; } dashT = -1; dashNow = 0; rescueT = -1; fallWave = line ? ln.id : lineAgain ? lg.id : lineAir ? la.id : s.wave >= 0 && s.H > 2.3 ? F.waves[s.wave].id : -1; fallT = line ? ln.t : lineAgain ? lg.t : lineAir ? la.t : 0; fallSide = line ? ln.side : lineAgain ? lg.side : lineAir ? la.side : 0; double time = mode == Mode::tube ? tubeT : 0; stop_line("fall"); qb = mode == Mode::air ? full_q(qb, spin, flip) : board_q(fwd, nS, roll); if (!exact && s.wave >= 0 && s.H > 2.3) { Wave &w = F.take(s.wave); w.ride.free = true; w.ride.hold = 2.2; w.ride.Rv = clamp((s.ahead + 58) / 1.1, 12, 62); w.offV = 0; }   // better: the wave closes over him and its white water takes him along
	set_mode(Mode::wipeout); washHit = washUnder = washSet = shut = false; washWhite = washDepth = washT = 0; trickOn = false; pendOn = false; done.clear(); spin = flip = spinV = 0; wob = 1;
	double r = js::sin(t * 91.7); tumble = { 4 + 3 * r, 2.5 * js::cos(t * 53), 3.5 * r }; washKick = false; { const double m = js::hypot(v.x, v.z); washDir = m > 1 ? V3{ v.x / m, 0, v.z / m } : V3{ fwd.x, 0, fwd.z }; }
	washRoll = 0; washAxis = cross(UP, washDir);
	if (!exact) tumble = add(add(mul(cross(UP, washDir), 5 + 1.2 * r), mul(UP, 1.4 * js::cos(t * 53))), mul(washDir, 1.6 * r));   // better: he rolls forward over the nose of the board, the way he goes
	 G.emit("wipeout", { { "pos", p }, { "vel", v }, { "reason", reason }, { "impact", impact }, { "tube", time } }); G.emit("lens", { { "amount", 0.9 } });
}
/// better: a fall with weight. He flies on with his speed, hits the water, goes under (up to about 1.5 m), the wave and its white water carry him, and he comes up again.
void Rider::tumble_step(double h) {
	Column col = surf.column(p.x, p.z); const Hit w = col.n >= 3 && p.y < col[1].y ? col.last() : col[0]; s = surf.sample(p.x, w.zr); const double depth = w.y - p.y, in = clamp((depth + 0.25) / 0.5, 0, 1); v.y -= GAIR * (1 - in) * h; washWhite = s.wave >= 0 && s.b > 0.8 && s.foam > 0.2 ? sat(s.foam * 1.4) * smoothstep(0.02, 0.12, s.y01) : washWhite * js::exp(-h * 2);
	{ const double up = washSet ? clamp((w.y - washY) / h, -14, 14) : s.w.y; washRise = washSet ? washRise + (up - washRise) * (1 - js::exp(-h * 14)) : clamp(up, -14, 14); washY = w.y; washSet = true; }   // how fast the water rises at the place where he is
	if (in > 0) {
		if (!washHit) { washHit = true; washT = mt; const double sp = len(v); G.emit("wipeHit", { { "pos", p }, { "vel", v }, { "speed", sp }, { "power", sat(sp / 22) }, { "white", washWhite } }); }
		const double hs = js::hypot(s.w.x, s.w.z), k = hs > 13 ? 13 / hs : 1; const V3 g{ s.w.x * k, washRise, lerp(s.w.z * k, 0.93 * C, fmax2(washWhite, s.wave >= 0 && s.H > 2.3 ? smoothstep(-15, -10, s.rel) * smoothstep(24, 14, s.rel) * smoothstep(2.4, 1.8, mt) : 0)) };   // on the front of a wave the wave carries him
		V3 rel = sub(v, g); const double m = len(rel), dv = js::exp(-h * in * (2.6 + 0.35 * m)), vv = js::exp(-h * in * (3.2 + 1.2 * js::abs(rel.y)));
		v = { g.x + rel.x * dv, g.y + rel.y * vv, g.z + rel.z * dv }; const double late = smoothstep(0.7, 1.4, mt - washT); v.y += in * lerp(11, 24, late) * clamp(depth - lerp(0.35 + 0.45 * washWhite, -0.12 * washWhite, late), -0.5, 1) * h;   // first the water holds him down, then he comes up
		 if (depth > 1.5) v.y += (depth - 1.5) * 110 * h; if (depth > 0.7) washUnder = true; if (washUnder && depth < 0.4 && mt - washT > 0.5) { washUnder = false; G.emit("surface", { { "pos", p }, { "vel", v } }); }
	}
	// the white water takes him: one push up, then it rolls him round until he is behind it. At the end he comes up with his head first
	{ const double since = washHit ? mt - washT : 0, churn = in * washWhite * smoothstep(2.4, 1.8, mt); if (!washKick && in > 0 && washWhite > 0.3 && since < 1.2) { washKick = true; v.y += 3.4; washDir = { 0, 0, 1 }; }
		V3 want = add(add(mul(cross(UP, washDir), 6.8), mul(UP, 2.4 * js::sin(t * 6.1))), mul(washDir, 2.2 * js::cos(t * 4.7))); tumble = add(tumble, mul(sub(want, tumble), (1 - js::exp(-h * 5)) * churn));
		{ const double roll = 4.6 * smoothstep(1.7, 1.4, mt) * (1 - churn), a = len(tumble); if (a > 0.1 && a < roll) tumble = mul(tumble, 1 + fmin2(1, (roll / a - 1) * h * 8)); }   // he rolls on, he never hangs with his head down
		const double up = smoothstep(1.5, 2.1, mt) * (1 - churn); if (up > 0) { const V3 u = qrot(qb, UP); V3 rise = mul(cross(u, UP), 5); if (u.y < 0) { const double m = len(rise); rise = m > 0.3 ? mul(rise, 5 / m) : mul(cross(UP, washDir), 5); } tumble = add(tumble, mul(sub(rise, tumble), (1 - js::exp(-h * 6)) * up)); } if (washHit) washRoll = clamp(washRoll + fmax2(0, dot(tumble, washAxis)) * h * (1 - up) + (TAU - washRoll) * (1 - js::exp(-h * 6)) * up, 0, TAU); }
	washDepth = depth; p = mad(p, v, h); rest = { p.x, w.zr }; nS = norm(lerp3(nS, UP, 1 - js::exp(-h * 3))); tumble = mul(tumble, js::exp(-h * (washHit ? 1.6 : 0.3))); const double a = len(tumble); if (a > 1e-3) qb = qmul(qaxis(mul(tumble, 1 / a), a * h), qb); if (mt > (rescueT >= 0 ? rescueT : 2.8) || (shut && mt > 2)) { if (rescueT < 0 || !back_on_wave()) respawn(); }
}
void Rider::wash(double h) {
	if (!exact) return tumble_step(h);
	Column col = surf.column(this->p.x, this->p.z); Hit w = col.last(); v.y -= GAIR * h; v.x *= js::exp(-h * 0.8); v.z = lerp(v.z, -4, 1 - js::exp(-h * 1.4)); V3 p = mad(this->p, v, h);
	if (floating || p.y <= w.y - 0.35) { floating = true; col = surf.column(p.x, p.z); w = col.last(); s = surf.sample(p.x, w.zr); double y = w.y - 0.35, dy = clamp((y - this->p.y) * 9, -14, 14); p.y = this->p.y + dy * h; v.y = dy; v.x *= js::exp(-h * 1.6); nS = norm(lerp3(nS, UP, 1 - js::exp(-h * 3))); }
	this->p = p; rest = { p.x, w.zr }; double m = js::exp(-h * 1.1); tumble = mul(tumble, m); double a = len(tumble); if (a > 1e-3) qb = qmul(qaxis(mul(tumble, 1 / a), a * h), qb); if (mt > 1.6) respawn();
}
// ---------------------------------------------------------------- for the action modules (dash, bumps, falls, rescue)
static double dash_env(double t) { return smoothstep(0, 0.25, t) * smoothstep(0.62, 0.32, t); }
/// 0.6 s faster in the direction of the board. False = he falls, or one is on already.
bool Rider::dash() { if (exact || mode == Mode::wipeout || dashT >= 0) return false; dashT = 0; dashNow = 0; const double sp = line ? ln.v.x : mode == Mode::air ? js::hypot(v.x, v.z) : js::abs(f); dashV = clamp(0.6 * sp, 6, 13); G.emit("dash", { { "pos", p }, { "vel", v }, { "speed", dashV } }); return true; }
void Rider::dash_step(double h) {
	dashT += h; const double now = dashV * dash_env(dashT), d = now - dashNow; dashNow = now; if (dashT > 0.62) { dashT = -1; dashNow = 0; }
	if (line || mode == Mode::wipeout) return; if (mode == Mode::air) { v.x += js::sin(psi) * d; v.z += js::cos(psi) * d; if (d > 0) v.y += 3 * d / dashV; } else vr = mad(vr, fwd, d);
}
/// A bump: he and the board are pushed and wobble, but he stays on. dv in m/s.
bool Rider::push(V3 dv) {
	if (exact || mode == Mode::wipeout) return false; const double m = len(dv); if (m > 12) dv = mul(dv, 12 / m); const double hit = fmin2(m, 12) / 12; if (safe <= 0) wob = fmax2(wob, fmin2(0.85, 0.3 + 0.55 * hit));
	const V3 sideways = norm(V3{ -fwd.z, 0, fwd.x }); leanOff.v += dot(dv, sideways) * 0.35; if (mode == Mode::air) { v = mad(v, dv, 0.5); return true; }
	const V3 flat = reject(dv, nS); g.dv = mad(g.dv, flat, 0.9); if (line) ln.v.x = clamp(ln.v.x + dv.x * ln.side * 0.4, 6, 24); else vr = mad(vr, flat, 0.45); return true;
}
/// A real fall, thrown to `dir` (m/s). False = he is protected or falls already.
bool Rider::knock(V3 dir) { if (exact || mode == Mode::wipeout || safe > 0) return false; const double m = len(dir); if (m > 14) dir = mul(dir, 14 / m); v = add(v, dir); v.y = fmax2(v.y, 3); wipeout("hit", m); return true; }
/// After a fall: back on the board in `seconds`, on the same wave if it is still good, or before the next one. 2 s nothing can hurt him.
bool Rider::rescue(double seconds) {
	if (exact || mode != Mode::wipeout) return false; rescueT = mt + clamp(seconds, 1, 8); Wave *w = F.find(fallWave); if (w && w->taken) { w->ride.free = true; w->ride.hold = seconds + 1; w->ride.Rv = 5; w->offV = 0; } return true;   // the break stays about where he fell, so there is open face beside it
}
bool Rider::back_on_wave() {
	int i = -1; for (int k = 0; k < NWAVES; k++) if (F.waves[k].id == fallWave) i = k; if (i < 0) return false; surf.at(0); const Wave &w = F.waves[i]; const double most = w.plan.on && w.plan.len > 0 ? w.plan.len - 6 : 26; if (fallT > most - 5 || w.soft || surf.phase(p.x, i).H < 4 || js::abs(p.z - surf.A[i * 4] - bend(p.x)) > 45) return false;
	double sd = fallSide != 0 ? fallSide : open_side(p.x, p.z, i), X = 0; bool ok = false;
	for (double q : { sd, -sd }) { for (double d = 0; d <= 110 && !ok; d += 4) { const double x = p.x + q * d; const Phase a = surf.phase(x, i), c = surf.phase(x + q * 40, i); if (a.b < 0.44 && a.ahead > 22 && c.b < 0.5) { X = x; ok = true; } } if (ok) { sd = q; break; } } if (!ok) return false;
	const double T = fallT; reset(X, face_at(surf, i, X, 0.42), sd, 13); goSide = sd; Sample q = s; v = { sd * 13, 0, C }; start_line(q, sd); if (!line) return false; ln.t = T; ln.v.x = 13; ln.coast = -2; ln.clock = 1; safe = 2; G.emit("respawn", { { "pos", p }, { "far", 99.0 } }); return true;
}
double Rider::respawn() { floating = false; const bool saved = rescueT >= 0; Place q = good_place(p.x, p.z); double far = js::hypot(q.x - p.x, q.z - p.z); reset(q.x, q.z, q.side, gas ? 9 : 0); goSide = q.side; idle = 1; if (saved) safe = 2; G.emit("respawn", { { "pos", p }, { "far", far } }); return far; }

// ---------------------------------------------------------------- output
Q4 Rider::board_q(V3 fwd, V3 n, double roll) { double r = roll * 0.42; V3 side = cross(fwd, n); return qlook(fwd, add(mul(n, js::cos(r)), mul(side, js::sin(r)))); }
/// Turn and flip of the whole surfer on top of the base attitude. Positive spin = to the right.
Q4 Rider::full_q(Q4 qb, double spin, double flip) { Q4 q = qb; if (spin != 0) q = qmul(q, qaxis(UP, -spin)); if (flip != 0) q = qmul(q, qaxis({ 0.94, 0, 0.34 }, -flip)); return q; }
static V3 rot_vec(Q4 q) { if (q.w < 0) q = { -q.x, -q.y, -q.z, -q.w }; double s = js::hypot(q.x, q.y, q.z); if (s < 1e-9) return { 2 * q.x, 2 * q.y, 2 * q.z }; double k = 2 * js::atan2(s, q.w) / s; return { q.x * k, q.y * k, q.z * k }; }
static Q4 conj(Q4 q) { return { -q.x, -q.y, -q.z, q.w }; }
/// The same idea as glide(), but for the turning of the board: it follows its attitude with mass and a limited turn rate, and it knows the turn rate of the goal, so tricks and turns are not late. A sudden new attitude
/// (start of a ride along a wave, take-off, landing) is not taken as a rate: the board swings there in about a quarter of a second.
Q4 Rider::soft_turn(Q4 q, double dt, bool snap) {
	if (snap || !turn.on || dt <= 0) { turn = {}; turn.raw = turn.out = q; turn.on = true; return q; }
	const V3 w = mul(rot_vec(qmul(q, conj(turn.raw))), 1 / dt); if (len(sub(w, turn.w)) < 5 || ++turn.odd > 2) { turn.w = len(w) > 20 ? mul(w, 20 / len(w)) : w; turn.odd = 0; } else turn.w = mul(turn.w, 0.6); turn.raw = q;
	const double W = 15; double most = len(turn.w) + 7.5; if (wet(mode)) most = !exact && line && ln.t < 2.5 ? fmax2(4.0, fmin2(len(turn.w) + 1, len(turn.v) - 60 * dt)) /* he takes the wave: one long turn */ : fmax2(9.5, fmin2(most, len(turn.v) - 160 * dt)); const int n = (int)fmax2(1, js::ceil(dt * 240)); const double h = dt / n;
	for (int i = 1; i <= n; i++) { const double left = dt * (n - i) / n; const V3 e = sub(rot_vec(qmul(q, conj(turn.out))), mul(turn.w, left)); V3 v = mad(mad(turn.v, e, W * W * h), sub(turn.w, turn.v), 2 * W * h); const double m = len(v); if (m > most) v = mul(v, most / m); turn.v = v; const double k = len(v); if (k > 1e-9) turn.out = qnorm(qmul(qaxis(mul(v, 1 / k), k * h), turn.out)); }
	return turn.out;
}
void Rider::output(double a, double dt, bool snap) {
	const Prev &A = prev; V3 pos; Q4 qT; V2 rest{ lerp(A.rest.x, this->rest.x, a), lerp(A.rest.y, this->rest.y, a) };
	if (wet(mode) && wet(A.mode)) { pos = F.position(rest.x, rest.y, F.cell(rest.x, rest.y)); pos.y += lerp(A.lift, lift, a); V3 f = norm(lerp3(A.fwd, fwd, a)), n = norm(lerp3(A.n, nS, a)); qT = board_q(f, n, lerp(A.roll, roll, a)); if (js::abs(revert) > 0.002) qT = qmul(qT, qaxis(UP, -revert)); }
	else { pos = lerp3(A.p, p, a); Q4 q = qslerp(A.qb, qb, a); bool same = A.mode == mode; qT = mode == Mode::air ? full_q(q, (same ? lerp(A.spin, spin, a) : spin) + (exact ? 0 : revert), same ? lerp(A.flip, flip, a) : flip) : wet(mode) ? board_q(fwd, nS, roll) : q; if (!exact && wet(mode) && revert != 0) qT = qmul(qT, qaxis(UP, -revert)); }
	const bool wetNow = wet(mode), air = mode == Mode::air; P.vel = v;
	if (!exact) { pos = add(pos, lerp3(g0.d, g.d, a)); P.dip = lerp(g0.dip, g.dip, a); }
	P.pos = pos; P.rest = rest; P.surf = F.eval(rest.x, rest.y); if (!exact) qT = soft_turn(qT, dt, snap); P.q = q0 = snap || !q0Set || !exact ? qT : qslerp(q0, qT, 1 - js::exp(-dt * (mode == Mode::air ? 45 : 26))); q0Set = true; P.mode = mode; P.mode_time = mt; P.line = line; if (line) { P.line_side = ln.side; P.line_time = ln.t; P.line_height = ln.g.x; P.line_key = ln.key; P.line_soft = ln.soft; } P.alert = alert;
	P.speed = wetNow ? js::hypot(f, l) : len(v); P.steer = steer; { const double was = P.lean, now = wetNow ? (exact || !wet(A.mode) ? roll : lerp(A.roll, roll, a)) : steer * 0.3; if (!exact) { if (wetNow != leanWet) leanOff.x = was - now; leanWet = wetNow; if (snap) leanOff = {}; else spring(leanOff, 0, 9, dt); } P.lean = now + leanOff.x; } P.slip = wetNow ? l : 0; P.carve = wetNow ? sat(js::abs(latA) / 32 + js::abs(l) / 14) : 0; P.stall = stall; P.pump = pumpV; P.wobble = sat(wob);
	double climb = wetNow && s.n.z > 0.3 && v.y > 3 ? 0.8 : 0.42, cr = held ? fmax2(0.75, charge) : mode == Mode::tube ? 0.85 : wetNow && mt < 0.35 ? 0.95 : climb; P.crouch += (cr - P.crouch) * (1 - js::exp(-dt * 9));
	P.air_time = air ? airT : 0; P.air_height = air ? height : 0; P.air_vy = air ? v.y : 0; P.air_spin = spin; P.air_flip = flip; P.land_in = air && landOn ? land.in : 0; P.trick = trickOn ? trick.def : nullptr; if (trickOn) { P.trick_t = trick.t; P.trick_time = trick.time; P.trick_dir = trick.dir; }
	if (!exact) {   // better: these numbers are also taken between two physics steps. At 75 pictures per second they shook before
		P.steer = lerp(A.steer, steer, a); if (A.mode == mode) { P.vel = lerp3(A.v, v, a); P.air_spin = lerp(A.spin, spin, a); P.air_flip = lerp(A.flip, flip, a); if (wetNow) { const double sf = lerp(A.f, f, a), sl = lerp(A.l, l, a); P.speed = js::hypot(sf, sl); P.slip = sl; } else P.speed = len(P.vel); if (trickOn && A.trick_t > 0 && A.trick_t < trick.t) P.trick_t = lerp(A.trick_t, trick.t, a); }
	}
	if (!exact) {   // better: the speed of the water under the board is rough behind a wave. The speed that sound, spray and picture use has no steps
		if (snap || dt <= 0) speedOut = P.speed; else { const double most = dashT >= 0 ? 60 : mode == Mode::ride && mt > 0.35 ? 17 : 45, n = js::ceil(dt * 120), h = dt / n; for (int i = 0; i < (int)n; i++) speedOut += clamp((P.speed - speedOut) * 12, -most, most) * h; } P.speed = speedOut;
	}
	P.tube_inside = tube.inside; P.tube_roof = tube.roof; P.tube_depth = tube.depth; P.tube_time = mode == Mode::tube ? tubeT : 0;
}
}
