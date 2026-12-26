// Camera. Three simple rigs, one stabiliser.
//   crane  on open water and over a wave: behind him, turns slowly, low and close on calm water, high and wide when a real wave comes. It rises BEFORE the wave, because it looks ahead.
//   rail   along a wave (line.cpp): the camera moves with the wave, not with each small move of the surfer. He goes up and down in a calm picture.
//   tube   inside the wave, behind him, with the opening in front.
// The rigs only say where the camera wants to be. steady() moves it there with mass and limited force, so nothing can make a jolt. No rule may write to G.cam directly.
#include "game.h"
namespace surf {
static const double TURN = 62 * DEG, BODY = 0.85;
static Spr S_(double x) { return { x, 0 }; }
/// The same direction, but as an angle that is reached on the shore side: on a wave the camera must never turn through the water behind him.
static double shore_way(double from, double to) { auto m = [](double a) { return a - 2 * PI * js::floor(a / (2 * PI)); }; double a = m(from); return a > 0.9 && a < 5.38 ? from + clamp(m(to) - a, -3.1, 3.1) : to; }
/// Angle that follows a target with limited speed and limited force.
static double swing(Spr &s, double target, double w, double maxV, double maxA, double dt) { int n = (int)fmax2(1, js::ceil(dt * 120)); double h = dt / n; for (int k = 0; k < n; k++) { double e = wrap_angle(target - s.x), brake = js::sqrt(2 * maxA * 0.7 * js::abs(e)), lim = fmin2(maxV, brake), want = clamp(w * 0.5 * e, -lim, lim); s.v += clamp((want - s.v) * w * 2 * h, -maxA * h, maxA * h); s.x += s.v * h; } return s.x; }
static double soft_max(double a, double b, double k) { double d = (a - b) / k; return d > 30 ? a : d < -30 ? b : b + k * js::log(1 + js::exp(d)); }
static double soft_clamp(double x, double a, double b, double k) { return -soft_max(-soft_max(x, a, k), -b, k); }

static const bool OVER_CREST = false;   // half done: the camera goes over the crest together with him (point 4 of round "control")
static const double FLY = 1.8;   // s, from the crane to the rail
static const double RISE = 3.1;   // m/s, how fast the crane may climb before a wave
/// A height that goes to its goal with limited speed and soft start and stop.
static void glideTo(Spr &s, double goal, double dt) { int n = (int)fmax2(1, js::ceil(dt * 120)); double h = dt / n; for (int k = 0; k < n; k++) { const double want = clamp(2.2 * (goal - s.x), -3.2, 3.4); s.v += clamp((want - s.v) * 10 * h, -9 * h, 9 * h); s.x += s.v * h; } }

Camera::Camera(Game &g, Rider &r) : G(g), R(r), surf(g.field) { cut(); }
void Camera::on_event(const Event &e) {
	if (e.is("land")) { if (e.num("time") > 0.6) { hit += clamp(e.num("impact") / 22, 0.2, 1); if (e.str("quality") == "rough") shake = fmax2(shake, 0.4); } }
	else if (e.is("wipeout")) shake = 0.8; else if (e.is("respawn")) { if (e.num("far") > 12) { cut(); why = "respawn"; } }
}
/// The ride along a wave, also in the air beside it. Not when he has gone over its back.
Camera::Own Camera::owns(double pz) {
	Own o; if (R.line) return { true, R.ln.side, R.ln.i, R.ln.id, false }; if (!R.lineAir && !R.lineAgain) return o; int i = R.lineAir ? R.la.i : railOn ? railI : -1;
	if (!G.exact && !R.lineAir && i >= 0 && (pz - R.surf.A[i * 4] - bend(G.player.pos.x) > 15 || R.v.x * R.lg.side < -2)) return o;   // better: after a jump he left the wave to the front or goes the other way: do not wait for him at the wave, he would leave the picture
	if (i >= 0 && pz - R.surf.A[i * 4] - bend(G.player.pos.x) > -2.5) return R.lineAir ? Own{ true, R.la.side, R.la.i, R.la.id, false } : Own{ true, R.lg.side, -1, R.lg.id, true }; return o;
}
/// Direction he goes, as an angle. false = keep the last one.
bool Camera::heading(double &out) {
	const Player &P = G.player; Own own = owns(P.pos.z); if (own.on) { out = js::atan2(own.side, 0.12); return true; } if (P.mode == Mode::wipeout) return false; if (P.mode == Mode::air) { out = R.psi; return true; }
	V2 u = unroll(R.fwd, R.s.n); double a = js::atan2(u.x, u.y); const Sample &s = R.s; if (js::hypot(u.x, u.y) < 0.3) return false;
	// with a wave close behind him the camera cannot stand on its side: it looks along the crest until he has left it
	if (s.wave >= 0 && s.H > 2.3 && s.rel > -12 && s.rel < 46) { double least = 98 * DEG * (1 - smoothstep(28, 46, s.rel)); if ((s.b > 0.15 || (!G.exact && wB.x > 0.08)) /* also when he has just left his ride along the wave */ && js::abs(a) < least) { double g = js::sign(a); out = (g != 0 ? g : 1) * least; return true; } } out = a; return true;
}
void Camera::cut() {
	const Player &P = G.player; double a; if (!heading(a)) a = PI; psi = S_(a); f = P.pos; fv = { P.vel.x, 0, P.vel.z }; vs = fv; y = S_(P.pos.y + 3); mood = S_(R.alert); wB = S_(!G.exact && R.line ? 1 : 0); fly.on = false; fly.was = R.line; wT = S_(0); tz = S_(0); ty = S_(2); fy = S_(P.pos.y); py = P.pos.y; vy = 0; ride = S_(0); fov = 58 * DEG; railZOn = false; air = S_(0); dist = S_(9); away = S_(0); calm = S_(R.still > 0.4 ? 1 : 0); look = S_(a); planI = -1; across = S_(0); swell = P.pos.y; closing = C; vyS = 0; G.cam.cut = G.frame;
	if (!R.gas && R.mode == Mode::ride) for (int i = 0; i < 260; i++) update(1.0 / 60);   // he rests: the picture stands still from the first moment
}
/// 0..1: a wave is about to lift him and carry him back. The camera steps back before that, because he will come toward it at 13 m/s.
double Camera::wave_near(double x, double z) { double k = 0; for (int i = 0; i < 8; i++) { double d = z - surf.A[i * 4] - bend(x), H = surf.A[i * 4 + 1] * (1 - G.field.quiet); if (H > 2.3 && d > -2) k = fmax2(k, smoothstep(34, 14, d) * smoothstep(-2, 3, d) * smoothstep(1.4, 3.6, H)); } return k; }
/// His height without shakes and without delay: the spring also knows his smooth vertical speed.
double Camera::lift_(double p, double dt) { double v = clamp((p - py) / dt, -25, 25); py = p; vy += (v - vy) * (1 - js::exp(-dt * 9)); return spring(fy, p + vy * 2 / 7 * 0.85, 7, dt); }
/// The biggest hollow of the wave near him at X: its height in m and its place.
double Camera::hollow(double X, double pz, double &Z) { double best = 0; Z = pz; for (int k = 0; k < 9; k++) { const double z = pz - 1.5 + k * 0.8; Column c = surf.column(X, z); if (c.n >= 3 && c[1].y - c.last().y > best) { best = c[1].y - c.last().y; Z = z; } } return best; }
/// Is there a way for the camera from its place into the hollow, below the edge of the lip? low = height that is free on the whole way.
bool Camera::free_way(double X, double pz, double &low) {
	double Z; if (hollow(X, pz, Z) < 1.8) return false; double lip = 9, floor = -9;
	for (int k = 0; k <= 24; k++) { const double t = k / 24.0; Column c = surf.column(lerp(o.p.x, X, t), lerp(o.p.z, Z, t)); if (c.n >= 3) { lip = fmin2(lip, c[1].y); floor = fmax2(floor, c.last().y); } else floor = fmax2(floor, c[0].y); } low = lip - 0.45; return lip - floor > 1.25 && floor < 2.5;
}
void Camera::update(double dt) {
	const Player &P = G.player; const Sample &s = R.s; Surf &W = surf; const bool wipe = P.mode == Mode::wipeout, inAir = P.mode == Mode::air; const double px = P.pos.x, ppy = P.pos.y, pz = P.pos.z; W.at(0); const Own own = owns(pz); const bool railOk = railOn && G.field.waves[railI].id == railId;
	// the follow point: his place without the small shakes, and his smooth speed
	// better: a big wave carries him back and then throws him forward. The camera does not go to and fro with him, it follows the mean way
	if (!G.exact) { spring(wall, !own.on && !inAir && !wipe && s.wave >= 0 && s.H > 4 && s.b > 0.62 && s.rel > -12 && s.rel < 16 ? 1 : 0, 6, dt); double k = 0; room = 0; double high_ = 0; crossD = 99; if (!own.on && !wipe) for (int i = 0; i < 8; i++) { const double d = pz - W.A[i * 4] - bend(px), H = W.A[i * 4 + 1] * (1 - G.field.quiet); { const double q = smoothstep(3, 7, H) * smoothstep(22, 10, d) * smoothstep(-36, -22, d); if (q > k) { k = q; crossD = d; } } if (H > 2.3 && d > -14 && d < 80) { room = fmax2(room, smoothstep(2.3, 6, H) * smoothstep(100, 45, d)); high_ = fmax2(high_, clamp((G.field.waves[i].plan.on && !G.field.waves[i].plan.calm ? fmax2(H, G.field.waves[i].plan.goal) : H) - 5, 0, G.field.waves[i].plan.on ? 7 : 3) * smoothstep(100, 45, d)); } } k *= (1 - sat(wall.x)) * (overOn || over.x > 0.1 ? 0 : 1); /* a breaking wave takes him along: he does not go over it */ far = high_; /* a wave on command may be high: more room, so he never passes below the camera when he takes it */ spring(across, k, k < across.x && wall.x > 0.3 ? 8 : k > across.x ? 6 : 2.5, dt); }
	if (!G.exact && R.line && railS != 0 && R.ln.side != railS && R.ln.t < 0.3 && fly.was) { fly.on = fly.was = false; wB = S_(0); }   // he turned round to the other side: the camera goes round him again
	const bool quick = !G.exact && R.line && R.ln.t < 1.6; const double turning = G.exact || own.on || inAir ? 5.5 : lerp(5.5, 4, smoothstep(0.5, 1.4, js::abs(R.omega)));
	for (int i : { 0, 2 }) { const double ac = G.exact || i == 0 ? 0 : sat(across.x); const double mean = i == 2 && R.gas && R.fwd.z < -0.3 ? lerp(-1, -16, smoothstep(6, -2, crossD)) : P.vel[i]; vs[i] += (lerp(P.vel[i], mean, ac) - vs[i]) * (1 - js::exp(-dt * (quick ? 12 : lerp(6, 3, ac)))); const double w = quick ? 8 : lerp(turning, 2.2, ac); int n = (int)fmax2(1, js::ceil(dt * 120)); double h = dt / n; for (int k = 1; k <= n; k++) { fv[i] += (w * w * (P.pos[i] - P.vel[i] * dt * (1 - (double)k / n) - f[i]) + 2 * w * (vs[i] - fv[i])) * h; f[i] += fv[i] * h; } }
	const double fx = f.x, fz = f.z, bodyY = lift_(ppy, dt); double h; bool hOn = heading(h);
	// a wave comes and the camera stands on the sea side of him: it goes to the shore side by one way, also when he turns in circles
	const bool soon = s.wave >= 0 && s.H > 2.3 && ((s.b > 0.15 && s.rel > -4) || (!G.exact && wB.x > 0.08 && s.rel > -12)) && s.rel < 44; double pm = wrap_angle(psi.x); if (!own.on && !inAir && !wipe && soon && js::abs(pm) < 0.95) { if (lock == 0) lock = js::sign(js::abs(pm) > 0.17 ? pm : wrap_angle(hOn ? h : 1)); if (lock == 0) lock = 1; h = lock * 98 * DEG; hOn = true; } else lock = 0;
	if (!G.exact && !own.on && !inAir && !wipe && soon && s.y01 > 0.05 && R.gas && js::abs(R.want) > 0.5 && js::abs(R.fwd.z) > 0.3) { h = js::atan2(-js::sign(R.fwd.z) * js::sign(R.want), 0.12); hOn = true; lock = 0; }   // better: he presses the key on the face: he will go along the wave, so the camera starts at once
	double orbit = h; if (!G.exact) {   // better: he may turn faster than the camera, but the camera is never far behind. It knows his turn, and before a big wave it goes a little to the middle, so that both sides are near
		if (hOn && !own.on && !inAir) { h = h - R.omega * 0.35; orbit = h; { double near = 0; for (int i = 0; i < 8; i++) { const double d = pz - W.A[i * 4] - bend(px); near = fmax2(near, smoothstep(3, 5, W.A[i * 4 + 1] * (1 - G.field.quiet)) * smoothstep(95, 45, d) * smoothstep(-25, -8, d)); } if (js::abs(wrap_angle(PI - h)) < 75 * DEG) orbit = h + wrap_angle(PI - h) * near * 0.65; } }
		const double to = hOn ? (own.on || soon ? shore_way(psi.x, orbit) : orbit) : psi.x; const bool wait = R.line && !fly.was && wB.x < 0.3 && (R.ln.entry.x < -4 || R.ln.g.x > 0.62);   // he is still high or behind the crest: the camera does not go round him yet
		if (wait) { psi.v *= js::exp(-dt * 5); psi.x += psi.v * dt; } else swing(psi, to, own.on ? 5 : 4.4, own.on ? 85 * DEG : 80 * DEG, own.on ? 4 : 3.6, dt); swing(look, hOn ? h : look.x, 8, 150 * DEG, 14, dt);
	}
	else if (hOn) swing(psi, own.on || soon ? shore_way(psi.x, h) : h, own.on ? 4.4 : 3.4, own.on ? 74 * DEG : TURN, own.on ? 3 : 2.4, dt); else swing(psi, psi.x, 3, TURN, 2.4, dt);
	double md = spring(mood, wipe ? 0.8 : R.alert, 1.5, dt), back = inAir || wipe ? 0 : own.on ? (1 - smoothstep(0, 0.6, wB.x)) * wave_near(px, pz) : P.vel.z < -4 ? wave_near(px, pz) : 0, cm = spring(calm, !R.gas && !own.on && !inAir && !wipe && js::abs(R.f) < 6 ? 1 : 0, 2, dt), D = spring(dist, !G.exact && !wipe ? lerp(lerp(lerp(7.8, 9, md), 12.5 + far, room), 5.4, cm) : wipe ? (G.exact ? 10.5 : 6.2) : 4.6 * back + lerp(lerp(7.8, 5.4, cm), 11.4 + 0.18 * clamp(s.H - 8, 0, 6), md), !G.exact ? (wipe ? 2.2 : 1.6) + 1.2 * cm : back > 0.02 ? 3 : 1.6 + cm, dt), wA = spring(air, inAir ? 1 : 0, 3, dt), sn = js::sin(psi.x), cs = js::cos(psi.x);
	// ---- crane
	double x = fx - sn * D, z = fz - cs * D; const double yNow = y.x, high = lerp(lerp(lerp(2.3, 1.5, cm), 3.9, md), 2.6, wA);
	if (!G.exact && !own.on && !wipe) {   // better: a calm crane. It knows each big wave some seconds before, climbs with an even 3 m/s, is over the crest when the crest comes, and sinks slowly. It does not follow his climb: he moves up and down in the picture
		const int c0 = W.cell(x, z); const double Hc = c0 >= 0 ? W.phase(x, c0).H : 0, water = W.column(x, z)[0].y; swell += (water * smoothstep(2.3, 1, Hc) - swell) * (1 - js::exp(-dt * 2.5)); double goal = swell + high; closing += (C - o.v.z - closing) * (1 - js::exp(-dt * 1.2));
		int now = -1; for (int i = 0; i < 8; i++) { if (W.A[i * 4 + 1] * (1 - G.field.quiet) < 1.2 || (wall.x > 0.3 && i == s.wave)) continue; const double zc = W.A[i * 4] + bend(x), d = z - zc; if (d < -2 || d > 130) continue; const double top = fmax2(W.top(x, zc), W.phase(x, i).H * 0.8); double need = top + 1.3 - RISE * fmax2(0, d - 8) / clamp(closing + 2, 14, 34); if (d > 0 && d < 70 && planI == i) need = fmax2(need, fmin2(top + 1.3, plan + RISE * dt)); if (need > goal) { goal = need; plan = need; now = i; } }
		planI = now; glideTo(y, goal, dt);
	} else { // height: the place 0.45 s ahead decides, and the spring needs just that time. So it starts to rise before the wave and arrives on time, softly.
		double vx = fv.x, vz = fv.z, goal = bodyY + high * 0.55;
		for (double t : { 0.3, 0.45, 0.62 }) { W.at(t); double cx = x + vx * t, cz = z + vz * t; Column c = W.column(cx, cz); double w = c.n >= 3 && yNow < c[1].y ? c.last().y : c[0].y; goal = fmax2(goal, w + lerp(high, 2.1, smoothstep(2, 6, w)));
			if (!own.on) { double bx = fx + vx * t, bz = fz + vz * t, by = (inAir ? ppy + P.vel.y * t - 7 * t * t : W.column(bx, bz)[0].y) + BODY; for (double q : { 0.35, 0.6, 0.82 }) { Column d = W.column(lerp(bx, cx, q), lerp(bz, cz, q)); if (d.n < 3) goal = fmax2(goal, fmin2(by + (d[0].y + 0.4 - by) / q, by + 5)); } } }   // a free line to him, also over a crest
		W.at(0); spring(y, fmin2(goal, bodyY + 4.6), 4.4, dt);
	}
	double yy = y.x; V3 aim{ fx + sn * 3, bodyY + BODY, fz + cs * 3 }; if (!G.exact) aim = { fx, bodyY + BODY, fz }; const double rs = railS != 0 ? railS : 1;
	// is he in the tube, and is the tube still open where the camera would stand?
	double holZ; const bool under = own.on && !inAir && (G.exact || wT.x >= 0.3 || ((R.line || P.mode == Mode::tube) && s.b > 0.545 && hollow(fx - rs * 6.2, pz, holZ) > 1.8)) && s.b > (wT.x > 0.3 ? 0.5 : 0.545) && s.b < 0.93 && s.rel < (wT.x > 0.3 ? 6 : 4.5) && !(railOn && W.phase(fx - rs * 6.2, railI).b > (wT.x > 0.3 ? 0.86 : 0.8));
	bool jump = false; { int i = railOk ? railI : -1; double want = i < 0 || under || !own.on ? 0 : smoothstep(0.6, 0.78, W.phase(fx - rs * 9, i).b); if (under && away.x > 0.35 && wT.x < 0.3 && diving <= 0) {
			if (G.exact) { jump = true; away = S_(0); wT = S_(1); wB = S_(1); }
			else if (free_way(fx - rs * 6.2, pz, clearY)) { diving = 1.8; dived = false; shutT = 0; }   // better: no cut. The camera dives in under the edge of the lip
			else if ((shutT += dt) > 1.2) { diving = 1.8; dived = true; clearY = 2.4; shutT = 0; }      // the lip is down: the wave opens a little (openAsk). If that does not help, the camera goes through the falling water, with drops on the lens
		} else if (!under) shutT = 0; R.openAsk = shutT > 0 || diving > 0;
		if (diving > 0) { diving -= dt; want = 0; double c; if (!dived && free_way(fx - rs * 6.2, pz, c)) clearY = c; if (o.p.y + o.up < clearY + 0.12) dived = true; if (!under || wT.x > 0.97) diving = 0; } spring(away, want, 4, dt); }   // he fell back into a deep tube and the lip comes down between him and the camera: one clean cut to the inside
	// on a wave the crane may not swing into the wall
	if (own.on && !inAir && railOk) { double c = W.pos(x, face_at(W, railI, x, 0.5), railI).z; z = lerp(z, soft_max(z, c + 3.2, 0.8), smoothstep(0.5, 0, cs)); }
	// better: a wave breaks over him and he does not ride along it: the camera stays before the wall, or the lip would lift it over the wave and he would be far below the picture
	if (!G.exact) { if (wall.x > 0.01 && s.wave >= 0) { const double c = W.pos(x, face_at(W, s.wave, x, 0.5), s.wave).z + 4.5; z = lerp(z, soft_max(z, c, 0.8), sat(wall.x)); } }
	// ---- rail: in the frame of the wave
	double turned = own.on ? js::abs(wrap_angle(h - psi.x)) : 9, B = spring(wB, own.on && !(!G.exact && R.line && !fly.was && (R.ln.entry.x < -4 || R.ln.g.x > 0.62)) && (turned < 40 * DEG || wB.x > 0.4 || (R.line && R.ln.t > 1.1)) ? 1 : 0, wipe && !G.exact ? 3 : 1.9, dt); if (own.on) railS = own.side; const bool w0 = own.on && (R.line || R.lineAir);   // first the crane goes round him, then the rail takes over
	if (w0) { railOn = true; railI = own.i; railId = own.id; } const bool rl = railOn, rlOk = rl && G.field.waves[railI].id == railId;
	if (B > 0.003 && rl && railOOn && (!own.on || !rlOk)) { double k = smoothstep(0, 1, B); x = lerp(x, fx + railO.x, k); yy = lerp(yy, bodyY + railO.y, k); z = lerp(z, fz + railO.z, k); }   // the wave is gone: keep the last place beside him and let the crane take over
	else if (B > 0.003 && rl && own.on) {
		double sd = railS, cx = fx - sd * 9, zc = W.A[railI * 4] + bend(cx), H = W.phase(cx, railI).H, zr = face_at(W, railI, cx, 0.5), wall = W.pos(cx, zr, railI).z - zc; if (!railZOn) { railZOn = true; railZ = S_(wall); } spring(railZ, wall, 2.2, dt); double k = smoothstep(0, 1, B);
		double rx = cx, rz = zc + railZ.x + 3.4 + 7 * away.x, ry = 1.7 + 0.36 * H + lerp(0.28, 0.62, wA) * (bodyY - 0.36 * H) + 2.2 * wA + (G.exact || !R.line ? 0 : 3 * smoothstep(0.3, 1.5, R.ln.coast) * smoothstep(0.55, 0.45, s.b)); /* W is up: he will go over the top, the camera starts to rise */ x = lerp(x, rx, k); z = lerp(z, rz, k); yy = lerp(yy, ry, k); railO = { rx - fx, ry - bodyY, rz - fz }; railOOn = true; if (k > 0.6) { y.x = yy; y.v = 0; }
		double F = tune.follow, mid = zc + railZ.x + 0.4; aim.x = lerp(aim.x, fx + sd * 5, k); aim.z = lerp(aim.z, lerp(mid, fz, F) + 0.8, k);
	} else if (!own.on) railZOn = false;
	// better: the way from behind him to the rail. The core knows where he and the wave will be, so the camera takes one smooth way (least jerk) that ends beside the wave with the speed of the wave
	if (!G.exact) {
		const bool late = R.line && !fly.was && (R.ln.entry.x < -4 || R.ln.g.x > 0.62);   // he took it from behind the crest: the camera waits until he has come back over it
		if (late && wB.x < 0.3) { if (!waitOn) { waitX = o.p.x - px; waitZ = fmax2(o.p.z - pz, 11); } waitOn = true; const double m = js::hypot(waitX, waitZ), k = m > 11.5 ? 1 - (1 - 11.5 / m) * (1 - js::exp(-dt * 1.5)) : 1; waitX *= k; waitZ *= k; x = px + waitX; z = pz + waitZ; } else waitOn = false;   // until then it keeps its place beside him
		if (R.line && !late && !fly.was && wB.x < 0.3 && wT.x < 0.1) { fly.on = true; fly.t = fly.all = FLY; fly.x = { o.p.x, o.v.x }; fly.z = { o.p.z, o.v.z }; fly.ax = o.a.x; fly.az = o.a.z; const double ox = o.p.x - px, oz = o.p.z - pz; fly.round = ox * own.side > 4 || oz < 1; fly.a0 = js::atan2(ox, oz); fly.r0 = js::hypot(ox, oz); if (fly.round) fly.t = fly.all = 2.5; } fly.was = R.line && !late; if (!R.line || !rlOk || wT.x > 0.3) fly.on = false;
		if (!fly.on && fly.was && fly.t < 0.1 && R.line && rlOk && wT.x < 0.1) { const double age = R.ln.t - 1.8, qx = o.p.x + o.v.x * 0.2, k = smoothstep(4, 2, age); if (k > 0) z = lerp(z, soft_max(z, W.pos(qx, face_at(W, railI, qx, 0.5), railI).z + 4.6, 1), k); }   // also in the first seconds beside the wave
		if (fly.on) {
			const double sd = own.side, T0 = fly.t; double qx = px, v = R.ln.v.x, a = R.ln.v.v; const double goal = (R.ln.soft ? 11.5 : 15); for (int k = 0; k < 40; k++) { const double hh = T0 / 40; a += (4.84 * (goal - v) - 4.4 * a) * hh; v += a * hh; qx += sd * v * hh; }   // where the line will take him
			const double tx = qx - sd * 9, tvx = sd * v, tz1 = W.A[railI * 4] + bend(tx) + (railZOn ? railZ.x : 1) + 3.4 + 5 * T0 / fly.all + C * T0; /* first more room on the shore side, because he comes toward the camera and must not pass below it */ int n = (int)fmax2(1, js::ceil(dt * 120)); const double hs = dt / n;
			for (int k = 0; k < n; k++) { const double T = fmax2(0.3, fly.t); auto go = [&](Spr &q, double &ac, double to, double vt) { const double j = 60 * (to - q.x) / (T * T * T) - (36 * q.v + 24 * vt) / (T * T) - 9 * ac / T; ac = clamp(ac + j * hs, -45, 45); q.v += ac * hs; q.x += q.v * hs; }; go(fly.x, fly.ax, tx, tvx); go(fly.z, fly.az, tz1, C); fly.t -= hs; }
			x = fly.x.x; z = fly.z.x;
			if (fly.round) {   // he turns back toward the camera, so it stands on the wrong side: it goes round him on the shore side, never through him
				const double u = sat(1 - fly.t / fly.all), q = u * u * u * (10 - 15 * u + 6 * u * u), z1 = W.A[railI * 4] + bend(px - sd * 9) + (railZOn ? railZ.x : 1) + 3.4 - pz, a1 = js::atan2(-sd * 9, fmax2(1, z1)), a = lerp(fly.a0, a1, q), rr = lerp(clamp(fly.r0, 7.5, 14), js::hypot(9, z1), q); x = px + js::sin(a) * rr; z = pz + js::cos(a) * rr; fly.x.x = x; fly.z.x = z; }
			{ const double qx = o.p.x + o.v.x * 0.2; z = soft_max(z, W.pos(qx, face_at(W, railI, qx, 0.5), railI).z + 4.5, 1); }   // never so near to the wall that the water must push it up
			wB.x = fmax2(wB.x, smoothstep(0, 1, 1 - fly.t / fly.all)); if (fly.t <= 0.02) { fly.on = false; wB = S_(1); }
		}
	}
	// he goes over the back: the camera must follow over the crest, so it does not sink before that
	if (B > 0.003 && rlOk && !wipe) { double cr = W.A[railI * 4], k = smoothstep(0, -1.5, pz - cr - bend(px)) * smoothstep(-4, -1, z - cr - bend(x)) * smoothstep(0, 0.2, B) * smoothstep(0.54, 0.47, W.phase(px, railI).b); if (k > 0) yy = lerp(yy, fmax2(yy, W.top(x, cr + bend(x)) + 1.4), k); }
	// ---- tube: 6 m behind him, in the middle of the hollow
	// better: he falls in the tube. The camera stays in the hollow as long as there is one. When it closes, the fall is over (R.shut) and the camera is with him on the board again
	{ const bool was = cave; cave = !G.exact && wipe && R.mt < 5 && (was || (R.mt < 0.1 && wT.x > 0.6)); if (cave && was && W.column(o.p.x, o.p.z).n < 3) R.shut = true; if (cave && was && R.shut && R.mt < 2) cave = false; }
	double tw = spring(wT, (under && !(diving > 0 && !dived)) || cave ? 1 : 0, diving > 0 ? 5 : 2.8, dt);
	if (tw > 0.003) {
		int ri = railOn ? railI : 0; double sd = railS != 0 ? railS : 1, X = fx - sd * 6.2, sw = 0, sz = 0, sy = 0, zc = W.A[ri * 4] + bend(X); for (int k = 0; k < 9; k++) { double Z = pz - 1.5 + k * 0.8; Column c = W.column(X, Z); int n = c.n; if (n < 3) continue; double g = c[1].y - c[n - 1].y, w = js::pow(fmax2(0, g - 0.8), 3); sw += w; sz += w * (Z - zc); sy += w * (c[n - 1].y + clamp(g * 0.45, 0.6, 2.5)); }
		if (sw > 1) { if (tw < 0.05 || jump || (diving > 0 && !dived)) { tz = S_(sz / sw); ty = S_(sy / sw); } double shut = railZOn ? smoothstep(0.66, 0.55, W.phase(X, ri).b) : 0; spring(tz, lerp(sz / sw, (railZOn ? railZ.x : 0) + 3, shut), lerp(2.6, 5, shut), dt); spring(ty, sy / sw, 2.6, dt); } double k = smoothstep(0, 1, tw);
		x = lerp(x, X, k); z = lerp(z, zc + tz.x, k); yy = lerp(yy, ty.x, k); aim.x = lerp(aim.x, px + sd * 5, k); aim.z = lerp(aim.z, pz + 1, k);
	}
	// better: he leaves his wave over the crest. The camera goes over it together with him: it climbs as soon as this is known, and stays 9 m behind him
	if (!G.exact) {
		int i = -1; for (int k = 0; k < NWAVES; k++) if (railOn && G.field.waves[k].id == railId) i = k; const bool up = R.line && (R.ln.over || R.ln.coast > 0.12) && R.ln.g.x > 0.56, gone = !R.line && !wipe && i >= 0 && !own.on && pz < W.pos(px, W.A[i * 4] + bend(px) - 8, i).z;
		const double cz = i >= 0 ? W.pos(o.p.x, W.A[i * 4] + bend(o.p.x) - 11, i).z : 0; const bool before = i >= 0 && W.phase(o.p.x, i).H > 2.5 && o.p.z > cz - 4;
		if (OVER_CREST && !overOn && overId != railId && before && (up || gone)) { overOn = true; overT = 0; overId = railId; overSide = railS; } overT += dt; if (R.line && !up && R.ln.t < 0.5) overId = -1; if (overOn && (!before || overT > 4 || wipe || (R.line && !up))) { overOn = false; if (R.line) overId = -1; }
		spring(over, overOn ? 1 : 0, overOn ? 7 : 3.5, dt); const double k = sat(over.x); if (k > 0.001) { const double H = i >= 0 ? W.phase(o.p.x, i).H : 0; x = lerp(x, fx - overSide * 7, k); z = lerp(z, fz + 5.5, k); const double top = overOn ? fmax2(H * 1.02 + 1.4, bodyY + 1.5) : bodyY + 3.5; yy = lerp(yy, top, k); y.x = lerp(y.x, yy, k); y.v *= 1 - k; aim = lerp3(aim, { fx, bodyY + BODY, fz }, k); }
	}
	if (diving > 0) yy = fmin2(yy, clearY);
	if (jump) { G.cam.cut = G.frame; why = "lip between"; }
	if (wipe && !G.exact) aim = { fx, fmax2(bodyY, R.s.pos.y) + 0.5, fz };   // better: a fall: look at him, not at the way that he had
	// ---- view: he stands a little under the middle; the picture tilts softly
	const double over = G.exact || own.on || wipe ? 0 : fmax2(0, yy - swell - 4); double base = -clamp(over * 1.8, 0, 12) * DEG + lerp(lerp(lerp(-5, -4, cm), -8, md), -5, fmax2(B, wA)) * DEG * (1 - tw) - 2 * DEG * tw;
	if (!G.exact && R.line) base -= 4 * DEG * smoothstep(0.24, 0.13, R.ln.g.x) * (1 - tw) * sat(wB.x);   // very low on the face: look down a little, so his feet stay in the picture
	hit *= js::exp(-dt * 7); spring(dip, hit, 9, dt); yy -= dip.x * 0.28;
	double amp = (shake *= js::exp(-dt * 4)) * G.shake * 0.35 * DEG, T = G.time;
	steady({ x, yy, z }, aim, base, amp * js::sin(T * 17 + 2), amp * js::sin(T * 21), (!G.exact && wipe ? 52 : lerp(54, 63, md) + 3 * B * (1 - tw) + 9 * tw + 2 * wA) * DEG, clamp(P.lean * 1.8, -2, 2) * DEG * (1 - 0.6 * tw), dt, tw, wipe);
}
/// Mass, limited force, and the way of the water 0.3 s ahead as the last safety.
void Camera::steady(V3 want, V3 aim, double base, double shake0, double shake1, double fov, double roll, double dt, double tw, bool wipe) {
	const Player &P = G.player; CamOut &cam = G.cam; Surf &W = surf; auto E = tune; const double kB = G.exact || wipe ? 1 : smoothstep(0, 1, fmax2(wB.x, tw)); if (!G.exact && !wipe) E.w = R.line && R.ln.t < 1.6 ? 8.5 : lerp(6.2, 8.5, fmax2(kB, sat(air.x))); int n = (int)fmax2(1, js::ceil(dt * 120)); double h = dt / n; bool fresh = o.cut != cam.cut; V3 eye = fresh ? want : V3{ o.p.x + o.v.x * dt, o.p.y + o.up + o.v.y * dt, o.p.z + o.v.z * dt };
	// it aims from the place where it really is. The horizon stays calm: the view tilts only as far as he needs it
	double ax = aim.x - eye.x, az = aim.z - eye.z, el = js::atan2(aim.y - eye.y, fmax2(2, js::hypot(ax, az))), side = G.exact ? 0 : 20 * DEG * ::tanh(wrap_angle(look.x - js::atan2(ax, az)) / (20 * DEG)) * (1 - kB), yaw = js::atan2(ax, az) + side + shake0, pitch = clamp(soft_clamp(base, el - (G.exact ? 10 : wipe ? 6 : 15) * DEG, el + (G.exact ? 14 : wipe ? 7 : 16) * DEG, 3 * DEG), -38 * DEG, 18 * DEG) + shake1;
	if (fresh) { o.cut = cam.cut; o.p = o.from = want; o.v = o.u = { P.vel.x, 0, P.vel.z }; o.a = {}; o.yaw = yaw; o.wy = 0; o.ay = 0; o.gy = yaw; o.gwy = 0; o.pit = pitch; o.wp = 0; o.ap = 0; o.gp = pitch; o.gwp = 0; o.fov = fov; o.vf = 0; o.roll = roll; o.vr = 0; o.up = 0; o.vu = 0; vyS = 0; }
	const double lost = G.exact || wipe ? 0 : smoothstep(37 * DEG, 47 * DEG, fmax2(js::abs(wrap_angle(js::atan2(P.pos.x - eye.x, P.pos.z - eye.z) - o.yaw)), (js::abs(js::atan2(P.pos.y + 0.8 - eye.y, fmax2(2, js::hypot(P.pos.x - eye.x, P.pos.z - eye.z))) - o.pit) - 31 * DEG) * 2 + 37 * DEG));   // he comes near the edge of the picture: then the camera may use more force
	V3 wv; for (int i = 0; i < 3; i++) wv[i] = clamp((want[i] - o.from[i]) / dt, -45, 45); double kg = 1 - js::exp(-dt * 12); o.gwy += (clamp(wrap_angle(yaw - o.gy) / dt, -1.6, 1.6) - o.gwy) * kg; o.gwp += (clamp((pitch - o.gp) / dt, -0.9, 0.9) - o.gwp) * kg; o.gy = yaw; o.gp = pitch;
	for (int k = 1; k <= n; k++) {
		double t = (double)k / n, w = E.w, ku = 1 - js::exp(-h * 12), ka = 1 - js::exp(-h * 24); V3 f; for (int i = 0; i < 3; i++) { o.u[i] += (wv[i] - o.u[i]) * ku; f[i] = w * w * (lerp(o.from[i], want[i], t) - o.p[i]) + 2 * w * (o.u[i] - o.v[i]); }
		double push = 0; if (!G.exact && tw < 0.5) {   // he may come toward the camera faster than it can go away. It gives way to the side, so he never goes through it
			const double q = dt * (1 - t), rx = o.p.x - (P.pos.x - P.vel.x * q), rz = o.p.z - (P.pos.z - P.vel.z * q), d = fmax2(0.5, js::hypot(rx, rz)), vc = -((o.v.x - P.vel.x) * rx + (o.v.z - P.vel.z) * rz) / d; if (vc > 0 && d < 14) { push = fmin2(75, vc * vc / (2 * fmax2(0.6, d - 4))) * smoothstep(9, 24, vc * vc / (2 * fmax2(0.6, d - 4))); f.x += rx / d * push; f.z += rz / d * push; } }
		double l = js::hypot(f.x, f.y, f.z), amax = fmax2(G.exact || wipe ? E.amax : lerp(38, E.amax, fmax2(sat(air.x * 1.6), lost)), fmin2(70, push)), m = l > amax ? amax / l : 1; for (int i = 0; i < 3; i++) { o.a[i] += (f[i] * m - o.a[i]) * ka; o.v[i] += o.a[i] * h; } if (!G.exact) { const double sp = js::hypot(o.v.x, o.v.y + o.vu, o.v.z), most = 25.5; if (sp > most) o.v = mul(o.v, most / sp); } if (!G.exact && !wipe) { const double fly = sat(air.x * 1.6), go = sat(over.x), most = diving > 0 ? 8 : fmax2(lerp(3.4, 14, fly), lerp(3.4, 8, go)), up = clamp(4.5 * (lerp(o.from.y, want.y, t) - o.p.y) + clamp(o.u.y, -most, most), -most, most); vyS += clamp((up - vyS) * 14 * h, -fmax2(lerp(11, 45, fly), lerp(11, 24, go)) * h, fmax2(lerp(11, 45, fly), lerp(11, 24, go)) * h); o.v.y = vyS; } else vyS = o.v.y; for (int i = 0; i < 3; i++) o.p[i] += o.v[i] * h;   // better: up and down with 3.4 m/s at most; never more than 0.43 m from picture to picture
		
		double q = !G.exact && wipe ? 10 : E.wy, ey = wrap_angle(yaw - o.gwy * dt * (1 - t) - o.yaw), ay = E.ay * (G.exact ? 1 + 2.5 * smoothstep(0.45, 1.1, js::abs(ey)) : 1 + 3.5 * smoothstep(0.25, 0.7, js::abs(ey))), fy = clamp(q * q * ey + 2 * q * (o.gwy - o.wy), -ay, ay), fp = clamp(q * q * (pitch - o.pit) + 2 * q * (o.gwp - o.wp), !G.exact && wipe ? -11 : -E.ap, !G.exact && wipe ? 11 : E.ap); o.ay += (fy - o.ay) * ka; o.wy += o.ay * h; if (!G.exact) { const double most = lerp(1.85, 2.05, lost) + 0.35 * smoothstep(0.85, 1.2, js::abs(ey)); o.wy = clamp(o.wy, -most, most); } o.yaw += o.wy * h; o.ap += (fp - o.ap) * ka; o.wp += o.ap * h; if (!G.exact) { const double most = cave ? 0.4 : wipe ? 1.3 : lerp(0.31, 0.9, fmax2(sat(air.x * 1.6), lost)); o.wp = clamp(o.wp, -most, most); } o.pit += o.wp * h;
		o.vf += (9 * (fov - o.fov) - 6 * o.vf) * h; o.fov += o.vf * h; o.vr += (12 * (roll - o.roll) - 7 * o.vr) * h; o.roll += o.vr * h;
	}
	// where the springs will take it, and the water there. A place ahead may ask only for what the water can really rise until then: a steep wall beside the way is not a danger
	o.from = want; double need = 0, least = 0, most = 99, floor = 0; bool top = false; auto way = [&](int j, double t) { double e = o.p[j] - want[j], ev = o.v[j] - o.u[j], w = E.w; return want[j] + o.u[j] * t + (e + (ev + w * e) * t) * js::exp(-w * t); };
	for (double t : { 0.0, 0.1, 0.2, 0.32 }) {
		W.at(t); Column c = W.column(way(0, t), way(2, t)); double y = way(1, t); int k = c.n; bool roof = k >= 3 && y + o.up < (t != 0 ? (c[0].y + c[1].y) / 2 : c[1].y - 0.05); if (!G.exact && k >= 3 && (tw > 0.5 || diving > 0) && (!wipe || cave)) roof = true; double w = roof ? c[k - 1].y : c[0].y, q = w + (roof ? 0.45 : 0.95) - y;
		if (t == 0) { least = w + (roof ? 0.2 : 0.25) - y; most = roof ? fmax2(least, c[1].y - 0.12 - y) : 99; floor = c[k - 1].y + 0.45 - y; top = tw > 0.6 && k >= 3 && !roof && y < c[1].y - 0.5; } need = fmax2(need, t != 0 ? fmin2(q, least + 0.8 + 13 * t) : q);
	} W.at(0);
	// a crest that runs under the camera from behind (he went over the back): the climb starts in time, about 10 m/s, and ends 1 m over it
	double rv = o.u.z - C, fast = G.exact ? smoothstep(-4, -9, rv) : 0; if (fast > 0) for (int i = 0; i < 8; i++) { double zc = W.A[i * 4] + bend(o.p.x), d = o.p.z - zc; if (W.A[i * 4 + 1] < 1 || d < -1.5 || d > 45) continue; double open = smoothstep(0.56, 0.49, W.phase(o.p.x, i).b), tc = fmax2(0, (d - 0.5) / -rv - 0.2), q = W.top(o.p.x, zc) + 1.1 - o.p.y - 8 * tc; if (q > need) need = lerp(need, q, fast * open); }
	{ double f = clamp(150 * (need - o.up) - 24 * o.vu, -26, 120); o.vu += f * dt; o.up = fmax2(0, o.up + o.vu * dt); if (o.up == 0 && o.vu < 0) o.vu = 0; if (G.exact) { o.top = top ? o.top + dt : 0; bool inside = o.top > 0.5; if (inside) { need = least = floor; o.up = fmax2(0, floor); o.vu = 0; o.top = 0; } if (inside || (least - o.up > 0.3 && !wipe)) { G.cam.cut = o.cut = G.frame; why = inside ? "inside the lip" : "under water"; } if (o.up < least) { o.vu = fmax2(o.vu, fmin2(8, (least - o.up) / dt)); o.up = least; } else if (o.up > most) { o.up = most; o.vu = fmin2(o.vu, 0); } }
		else {   // better: no cut. When a lip falls on the camera it comes up through the water in some pictures, with drops on the lens
			riseV = o.up < least || o.up > most ? fmin2(18, fmax2(riseV, js::abs(o.vu)) + 170 * dt) : 0; const double step = riseV * dt; if (least - o.up > 0.25 && wetT <= 0 && !wipe) { wetT = 1.5; G.emit("lens", { { "amount", 0.9 } }); } wetT -= dt;
			if (o.up < least) { o.vu = fmax2(o.vu, fmin2(8, (least - o.up) / dt)); o.up = fmin2(least, o.up + step); } else if (o.up > most) { o.up = fmax2(most, o.up - step); o.vu = fmin2(o.vu, 0); }
		} }   // the last line: never into the water, and not up through the roof of the tube
	if (!G.exact && !fresh && cam.cut != G.frame) { const double most = 26.5 * dt, flat = js::hypot(o.p.x - cam.pos.x, o.p.z - cam.pos.z), dy = js::sqrt(fmax2(0, most * most - flat * flat)), y = o.p.y + o.up; o.up = clamp(y, cam.pos.y - dy, cam.pos.y + dy) - o.p.y; }   // better: together never more than 0.44 m in a picture
	cam.pos = { o.p.x, o.p.y + o.up, o.p.z }; double c = js::cos(o.pit); V3 f{ js::sin(o.yaw) * c, js::sin(o.pit), js::cos(o.yaw) * c }, r = norm({ -f.z, 0, f.x }); cam.fwd = f; cam.up = norm({ r.x * js::sin(o.roll), js::cos(o.roll), r.z * js::sin(o.roll) }); cam.fov = o.fov; cam.yaw = o.yaw; cam.pitch = o.pit; cam.roll = o.roll;
}
}
