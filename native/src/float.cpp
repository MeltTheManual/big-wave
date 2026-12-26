// The board floats on the real surface. rider.cpp moves him on the smooth water; this file adds the wind waves of sea.cpp under the board, after the camera has been placed.
#include "game.h"
namespace surf {
static double bounce(Spr &s, double goal, double w, double z, double dt) { int n = (int)fmax2(1, js::ceil(dt * 120)); double h = dt / n; for (int i = 0; i < n; i++) { s.v += ((goal - s.x) * w * w - 2 * z * w * s.v) * h; s.x += s.v * h; } return s.x; }
void Float::update(Game &G, double dt) {
	Player &P = G.player; Rider &R = G.rider; Hull &H = G.hull; const SurfaceState &S = P.surf; bool w = wet(P.mode); double slow = 1 - smoothstep(1, 9, js::abs(P.speed));
	const V3 &pv = P.vel; rest = js::hypot(pv.x, pv.z) < (sit > 0.5 ? 2.4 : 1.1) && js::abs(pv.y) < (sit > 0.5 ? 2 : 0.9) ? rest + dt : 0; const bool calm = G.exact || rest > 0.2;   // better: he stands until he is nearly still, he never sits down while a wave still moves him
	sit += ((w && calm && R.still > 0.45 && !R.gas && !R.held ? 1 : 0) - sit) * (1 - js::exp(-dt * (R.gas || R.held || !w ? 7 : 2.6))); if (!w) sit = fmin2(sit, 0.0); P.sit = sit < 0.002 ? 0 : sit > 0.998 ? 1 : sit;
	sea.at(G.field.time); V3 nose = qrot(P.q, { 0, 0, 1 }); double l = js::hypot(nose.x, nose.z); if (l == 0) l = 1; double dx = nose.x / l, dz = nose.z / l, sx = -dz, sz = dx, x = P.rest.x, z = P.rest.y, face = lerp(1, 0.2, smoothstep(0.15, 0.6, S.y01)) * (1 - S.lip); auto h = [&](double a, double b) { return sea.height(x + dx * a + sx * b, z + dz * a + sz * b); };
	// the hull rests on the water under its whole length; when it planes it cuts the tops and flies over the hollows
	double hn = h(0.8, 0), ht = h(-0.8, 0), hm = h(0, 0), hr = h(0, 0.45), hl = h(0, -0.45), a = lerp(0.55, 1, slow) * face, mean = (hn + ht + 2 * hm + hr + hl) / 6 * a, pitch = (hn - ht) / 1.6 * a * lerp(0.5, 0.85, slow), roll = (hr - hl) / 0.9 * a * lerp(0.35, 0.7, slow);
	if (!G.exact) {   // better: no steps at take-off and landing. In the air the offset fades out and comes back just before the touch, and the board dips a little under the water at a hard landing (Rider::glide).
		double near = w ? 1 : R.landOn ? 1 - smoothstep(0, 0.45, R.land.in) : 0; if (w && air != 0) { air = 0; y.v = 0; tl.v = tr.v = 0; } if (!w) air += dt; double k = w ? 1 : js::exp(-dt * 9);
		if (w) { bounce(y, mean, lerp(17, 8, slow), 0.75, dt); bounce(tl, pitch, lerp(13, 6.5, slow), 0.8, dt); bounce(tr, roll, lerp(13, 6, slow), 0.8, dt); } else { y.x += (mean * near - y.x) * (1 - js::exp(-dt * 14)); y.v = 0; tl.x *= k; tl.v = 0; tr.x *= k; tr.v = 0; }
		double deep = lerp(lerp(0.028, 0.055, slow), 0.085, P.sit); P.draft = w ? clamp(lerp(deep, 0.05, P.sit) + (mean - y.x) * 1.4, 0, 0.3) : 0; double to = (y.x - deep) * near; off = w && js::abs(to - off) < 0.02 ? to : off + (to - off) * (1 - js::exp(-dt * 30)); if (P.mode == Mode::wipeout) off *= js::exp(-dt * 6);
		H.water = { P.pos.x, P.pos.y + (w ? y.x : -P.air_height), P.pos.z }; P.pos.y += off; double up = (w ? P.sit * 0.045 : 0) + tl.x * 0.9;   // sitting: the tail is 12 cm under the water, not 22
		 V3 side = cross(nose, { 0, 1, 0 }); if (len(side) > 0.05) { Q4 q = qmul(qaxis(norm(side), js::atan(up)), P.q); P.q = qmul(qaxis(norm(nose), js::atan(tr.x) * -1), q); }
		H.rest = P.rest; H.dir = { dx, dz }; H.y = y.x + (w ? P.dip : 0); H.sx = dx * tl.x + sx * tr.x; H.sz = dz * tl.x + sz * tr.x; H.on = w ? 1 : 0; H.deep = deep; return;
	}
	if (!w) { air += dt; double k = js::exp(-dt * 9); y.x *= k; y.v = 0; tl.x *= k; tl.v = 0; tr.x *= k; tr.v = 0; } else { if (air != 0) { y.x = mean; tl.x = pitch; tr.x = roll; air = 0; } bounce(y, mean, lerp(17, 8, slow), 0.75, dt); bounce(tl, pitch, lerp(13, 6.5, slow), 0.8, dt); bounce(tr, roll, lerp(13, 6, slow), 0.8, dt); }
	// sitting: the weight is far back, so the tail goes down and the nose comes up
	double deep = lerp(lerp(0.028, 0.055, slow), 0.135, P.sit); P.draft = w ? clamp(lerp(deep, 0.05, P.sit) + (mean - y.x) * 1.4, 0, 0.3) : 0; H.water = { P.pos.x, P.pos.y + (w ? y.x : -P.air_height), P.pos.z };
	if (w) { P.pos.y += y.x - deep; double up = P.sit * 0.10 + tl.x * 0.9; V3 side = cross(nose, { 0, 1, 0 }); Q4 q = P.q; q = qmul(qaxis(norm(side), js::atan(up)), q); q = qmul(qaxis(norm(nose), js::atan(tr.x) * -1), q); P.q = q; }
	H.rest = P.rest; H.dir = { dx, dz }; H.y = y.x; H.sx = dx * tl.x + sx * tr.x; H.sz = dz * tl.x + sz * tr.x; H.on = w ? 1 : 0; H.deep = deep;
}
}
