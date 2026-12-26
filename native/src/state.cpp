#include "state.h"
namespace surf {
void fill_state(const Game &G, double *d) {
	const Player &P = G.player; const SurfaceState &s = P.surf; const WaveField &f = G.field; const Hull &H = G.hull; const CamOut &c = G.cam; const Score &Z = G.score; double *o = d; auto put = [&](double x) { *o++ = x; }; auto put3 = [&](V3 v) { put(v.x); put(v.y); put(v.z); };
	put(G.time); put((int)P.mode);                                                                                                                         // 0 time, 1 mode (ride, air, tube, wipeout)
	put3(P.pos); put3(P.vel); put(P.q.x); put(P.q.y); put(P.q.z); put(P.q.w); put(P.rest.x); put(P.rest.y);                                                // 2 pos, 5 vel, 8 q, 12 rest
	put(P.mode_time); put(P.speed); put(P.steer); put(P.lean); put(P.carve); put(P.slip); put(P.crouch); put(P.pump); put(P.stall); put(P.sit); put(P.draft); put(P.wobble); put(P.alert);   // 14 .. 26
	put(P.air_time); put(P.air_height); put(P.air_vy); put(P.air_spin); put(P.air_flip); put(P.land_in);                                                   // 27 .. 32
	put(P.trick ? (double)(P.trick - TRICKS) : -1); put(P.trick ? P.trick_t : 0);                                                                          // 33 trick number or -1, 34 progress
	put(P.tube_inside); put(P.tube_roof); put(P.tube_depth); put(P.tube_time);                                                                             // 35 .. 38
	put(P.line ? P.line_side : 0); put(P.line ? P.line_time : 0); put(P.line ? P.line_height : 0);                                                         // 39 side or 0, 40 time, 41 height
	put3(s.pos); put3(s.n); put3(s.vel); put(s.b); put(s.H); put(s.ahead); put(s.y01); put(s.foam); put(s.lip); put(s.sky);                                // 42 water pos, 45 normal, 48 velocity, 51 b, 52 H, 53 ahead, 54 y01, 55 foam, 56 lip, 57 sky
	put3(c.pos); put3(c.fwd); put3(c.up); put(c.fov); put(c.cut == G.frame ? 1 : 0);                                                                       // 58 camera pos, 61 forward, 64 up, 67 fov (rad), 68 cut
	for (float x : f.A.a) put(x); for (float x : f.B.a) put(x);                                                                                            // 69 waves A (32), 101 waves B (32)
	put(f.quiet); put(f.quietX); put(f.zone);                                                                                                              // 133 .. 135
	put(H.rest.x); put(H.rest.y); put(H.dir.x); put(H.dir.y); put(H.y); put(H.sx); put(H.sz); put(H.on); put3(H.water);                                    // 136 rest, 138 dir, 140 y, 141 sx, 142 sz, 143 on, 144 water
	put(G.time_scale); put(Z.total); put(Z.pot); put(Z.mult); put(Z.special); put(Z.timer); put(Z.live); put(G.time_left); put(G.pause_hold); put(G.paused);   // 147 .. 156
	put(P.trick_dir); put(P.trick ? P.trick->spin * P.trick_dir : 0); put(P.trick ? P.trick->flip : 0); put((int)G.state); put(G.dt); put(Z.specialOn); put(P.line_key); put(P.line && P.line_soft); put(P.trick ? P.trick_time : 0); put(G.run_time);   // 157 .. 166, not in the parity files
	const Rider &R = G.rider; const bool fall = P.mode == Mode::wipeout; put(fall && R.washHit ? R.mt - R.washT : -1); put(fall ? R.washDepth : 0); put(fall ? R.washWhite : 0); put(fall ? R.mt : 0); put(fall ? R.washRoll : 0); put(R.dashNow > 0 ? R.dashNow / R.dashV : 0); put(R.safe); put(R.line ? fmax2(0, R.ln.max - R.ln.t) : 0); { const bool in = R.line && P.mode == Mode::tube; put(in ? clamp((-18 - R.ln.behind) / 16, 0, 1) : 0); put(in ? R.ln.spit : -1); put(in && R.ln.warned ? clamp(0.02 + (R.ln.deepT - (R.assist > 0 ? 2.5 : 5)) / R.warnTime(), 0, 1) : 0); }   // 167 seconds since he hit the water or -1, 168 depth, 169 white water, 170 time, 171 rad that he has rolled over since the hit, 172 dash 0..1, 173 seconds of protection, 174 seconds left on this wave, 175 how deep in the tube 0..1, 176 seconds until the spit or -1, 177 danger 0..1
}
}
