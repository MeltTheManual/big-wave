// Ties the parts together: input, waves, board, tricks, score, camera, game states.
#include "game.h"
namespace surf {
static const char *STATE[] = { "demo", "free", "heat", "over" };
Game::Game(uint32_t sd, bool ex, bool automatic, State mode, uint32_t bot_seed) : exact(ex), autopilot(automatic), seed(sd), field(sd), rider(*this), bot(rider, bot_seed), probe(field) { score.G = this; start(mode); }
void Game::emit(const char *type, std::vector<std::pair<const char *, Val>> data) {
	Event e{ type, time, frame, std::move(data) }; events.push_back(e); score.on_event(e); if (camera) camera->on_event(e); if (on_event) on_event(e);
}
void Game::start(State mode) {
	bool first = !camera;
	if (!exact && !first && state == State::demo && mode != State::demo && !autopilot && rider.mode == Mode::ride) {   // better: from the title he starts where he sits. Same sea, same place, same camera; only the state and the points are new
		state = mode; run_time = 0; time_left = HEAT; result = Result(); late = 0; score.reset(); score.on = true; set_paused(false); spent = last_jump; bot.plan.on = false; emit("state", { { "name", STATE[(int)mode] } }); return;
	}
	if (!exact && !first && js::abs(rider.p.x) + js::abs(rider.p.z) > 3000) {   // better: a new ride starts near the middle of the world again, because the numbers of the graphics card get coarse far away
		if (rider.line || rider.lineAir || rider.lineAgain) rider.stop_line("fall"); const double T = field.time; field = WaveField(++seed); field.time = field.prev_time = T; rider.p = {}; rider.nextOn = false; rider.leaving = -1; camera->railOn = camera->railOOn = false; first = true;
	}
	state = mode; run_time = 0; time_left = HEAT; result = Result(); late = 0; score.reset(); score.on = mode != State::demo; set_paused(false); spent = last_jump;   // Space that chose a menu entry does not jump
	Rider::Place q = rider.good_place(rider.p.x, first ? field.zone - 40 : rider.p.z); if (!exact && !autopilot && state == State::demo) q.side = -1; /* better: the title always looks to the sun */ rider.reset(q.x, q.z, q.side); rider.goSide = js::sign(rider.fwd.x); if (rider.goSide == 0) rider.goSide = 1; if (!autopilot) { field.quiet = 1; field.quietX = rider.rest.x; qv = 0; } if (camera) camera->cut(); else { Camera *c = new Camera(*this, rider); camera = c; } bot.plan.on = false; emit("state", { { "name", STATE[(int)mode] } });
}
void Game::set_paused(bool on) { on = on && state != State::demo; if (on == paused) return; paused = on; if (!on) { spent = last_jump; rider.held = false; rider.charge = 0; } emit("pause", { { "on", on } }); }
void Game::finish() {
	rider.stop_line("end"); score.bank(); Result &r = result; r.on = true; r.prev = record; r.comboBest = score.comboBest; r.new_record = score.total > record; r.record = fmax2(record, score.total); r.total = score.total; r.jumps = score.jumps; r.clean = score.clean; r.rough = score.rough; r.wipeouts = score.wipeouts; r.tube = score.tube; r.tubeBest = score.tubeBest; r.airBest = score.airBest; r.tricks = score.tricks; r.bestName = score.bestName; r.bestPoints = score.bestPoints; record = r.record;
	score.on = false; state = State::over; bot.plan.on = false; emit("state", { { "name", "over" } });
}
/// Space alone = a grab or a board trick. Space with A or D = a spin or a flip to that side. It takes the one he did longest ago, so each press shows a new one, and never one that he cannot land.
static const Trick *pick(double x, double left, const int *used) {
	static const char *BOARD[] = { "kickflip", "holdout", "method", "superman", "stalefish" }, *TURN[] = { "spin360", "rodeo", "tailgrab", "spin720", "layback" }; const Trick *best = nullptr; for (const char *id : x != 0 ? TURN : BOARD) { const Trick *t = trick_by_id(id); if (needs(*t) <= left && (!best || used[t - TRICKS] < used[best - TRICKS])) best = t; } return best;
}
void Game::poll(int keys, double axis) {
	const bool jump = keys & K_JUMP, press = jump && (!last_jump || (keys & K_TAP)), left = keys & K_LEFT, right = keys & K_RIGHT; last_jump = jump; bool live = state == State::heat || state == State::free; hand.x = (right ? 1 : 0) - (left ? 1 : 0); if (axis != 0) hand.x = clamp(axis, -1, 1); hand.gas = keys & K_GO; hand.brake = keys & K_BACK; hand.trick.def = nullptr; if (!jump) spent = false;
	// A and D held together: pause. Both must be up again before the next pause.
	if (!(left && right)) { both = -1; both_used = false; } else if (live && !paused && !both_used) { if (both < 0) both = time; if (time - both > PAUSE_HOLD) { both_used = true; set_paused(true); } } pause_hold = both >= 0 && !both_used ? fmin2(1, (time - both) / PAUSE_HOLD) : 0;
	// Space on the water: hold and let go = jump. A new press in the air = trick. That press is used up: it does not load the next jump.
	if (press && live && !paused && rider.mode == Mode::air && rider.landOn) {
		double busy = rider.trickOn ? (1 - rider.trick.t) * rider.trick.def->dur / rider.trick.rate : 0, air = rider.land.in - fmax2(fmax2(busy, 0.12 - rider.airT), 0);
		if (busy > 0.3 || rider.pendOn) spent = true; else { const Trick *t = pick(hand.x, air, used); if (!t && !exact && air > 0.45) t = trick_by_id(hand.x != 0 ? "spin360" : "stalefish"); /* better: too late is a risk. He starts the shortest one: with 0.6 to 1 s of air it is a rough landing, with less he falls. Under 0.45 s Space only loads the next jump */ if (t) { hand.trick = { t, hand.x < 0 ? -1.0 : 1.0 }; used[t - TRICKS] = ++count; spent = true; } else if (air > 0.6) spent = true; }   // too low for a trick: just before the landing it loads the next jump
	}
	hand.jump = jump && !spent;
}
/// The field moves its break zone after the rider. Two corrections: catch up when he goes straight out to sea, and when he rides along a face keep the zone nearly still, so the break runs beside him at a speed he can match. White water in front of which he waits gets old faster.
void Game::guide_zone(double dt) {
	WaveField &F = field; const Rider &R = rider; F.rate_set = true; if (R.line || R.lineAir || R.lineAgain) { double v = clamp(C + (player.pos.z + 12 - F.zone) * 0.25, 4, 17); F.zoneV = fmin2(F.zoneV + 12 * dt, 7); F.zone += fmax2(0, v - F.zoneV) * dt; F.zoneRate = v; return; }   // he moves with his wave: the zone moves too
	const Sample &s = R.s; double lag = player.pos.z - F.zone, m = R.withWave, extra = 0; bool tube = R.mode == Mode::tube, caught = (lag < 60 || s.rel < 10) && s.wave >= 0 && s.rel > -14 && s.rel < 40 && R.mode == Mode::ride && s.b > (s.rel > 8 ? 0.62 : 0.9);
	if (lag < -30 && m < 0.5) extra = fmax2(-9, (lag + 30) * 0.5) * (1 - m); else if (!caught) extra = (tube ? 3 : m > 0.5 ? 6 * (1 - R.stall) : 9) * smoothstep(5, 42, lag);
	F.zoneV = fmin2(F.zoneV, 5); F.zoneV += (5 - 11 * R.stall * smoothstep(-16, 6, s.ahead) - (caught ? 8 : 0) - F.zoneV) * (1 - js::exp(-dt * 5 * m)); extra = fmin2(extra, 11.5 - F.zoneV); F.zone += extra * dt; F.zoneRate = F.zoneV + extra;
}
/// He rests: the water around him gets quiet, so no wave takes him away. Waves still break far to his left and right. With W the waves come back slowly.
void Game::quiet_water(double dt) {
	WaveField &F = field; const Rider &R = rider; double want = !R.gas && !R.line && R.mode != Mode::air && !autopilot ? smoothstep(0.1, 0.5, R.noGas) : 0, up = 3;
	if (!exact) {   // better: the wave that he lets go runs through under him and away, it does not melt under the board (that also dragged him back). Only then the water gets quiet, more slowly
		const Sample &s = rider.s; const bool real = s.wave >= 0 && s.H > 2.3; const int id = real ? F.waves[s.wave].id : -1; if (R.gas) rider.leaving = -1; else if (rider.leaving < 0 && real && R.noGas < 4 && wet(R.mode) && !R.line && s.b < 0.5 && s.rel > -34 && (s.rel < 0 || (s.rel < 14 && R.climbU < 12))) rider.leaving = id;
		if (rider.leaving >= 0 && id == rider.leaving && s.rel > -34 && R.noGas < 6) want = 0; else if (rider.leaving >= 0) up = 1.35;
	}
	double w = want > F.quiet ? up : 0.55; qv += (w * w * (want - F.quiet) - 2 * w * qv) * dt; F.quiet = clamp(F.quiet + qv * dt, 0, 1);
	if (F.quiet < 0.03) F.quietX = player.rest.x; else F.quietX += (player.rest.x - F.quietX) * (1 - js::exp(-dt * 0.8));
}
void Game::update(double d) {
	static const Input REST; run_time += d; bool rest = state == State::demo || state == State::over; Rider &R = rider;   // behind the menus he sits still on the water
	if (!exact) R.special = score.specialOn > 0;   // better: the special gives higher jumps. In the HTML game this line was lost in a comment
	quiet_water(d); R.update(d, autopilot ? bot.update(d) : rest ? REST : hand); hand.trick.def = nullptr; score.update(d, player);
	if (state == State::heat) { time_left = fmax2(0, time_left - d); if (time_left == 0 && ((late += d) > 4 || (R.mode != Mode::air && R.mode != Mode::tube))) finish(); }
	// short slow motion at the top of the best jumps: a big one with a trick, or with the special on. The picture runs at 45 % speed for about a second.
	{ bool best = R.mode == Mode::air && R.trickOn && R.apex > (R.special ? 3 : 4.4) && js::abs(R.v.y) < 4 && slowRest <= 0; if (best && slow == 0) { slow = 0.42; slowRest = 14; } slow = fmax2(0, slow - d); slowRest -= d; double want = slow > 0 && R.mode == Mode::air ? 0.45 : 1; time_scale = time_scale + (want - time_scale) * (1 - js::exp(-d / time_scale * 9)); if (time_scale > 0.995) time_scale = 1; }
	guide_zone(d); camera->update(d); fl.update(*this, d);
}
// ---- questions of the action modules
/// A point on the front face of his wave, `along` metres ahead of him (- = behind), at height g 0..1. If he is not on a wave: the next real wave in front of him. False = there is none.
bool Game::face_point(double along, double g, Sample &out) {
	const Rider &R = rider; Surf &S = probe.at(0); int i = R.line ? R.ln.i : R.lineAir ? R.la.i : -1; const double x0 = player.pos.x, z0 = player.pos.z; double side = R.line ? R.ln.side : R.lineAir ? R.la.side : R.fwd.x < 0 ? -1 : 1;
	if (i < 0) { double best = 140; for (int k = 0; k < NWAVES; k++) { const double d = z0 - S.A[k * 4] - bend(x0); if (S.A[k * 4 + 1] * (1 - field.quiet) > 2.3 && d > -12 && d < best) { best = d; i = k; } } } if (i < 0) return false;
	const double x = x0 + side * along; out = S.sample(x, face_at(S, i, x, clamp(g, 0.02, 0.98))); return true;
}
/// Is there water (a face, a lip, the roof of a tube, a crest) on the straight line from a to b? The last half metre at each end does not count, so a point on the water is not hidden by itself.
bool Game::water_between(V3 a, V3 b) {
	Surf &S = probe.at(0); const V3 d = sub(b, a); const double l = len(d); if (l < 1.2) return false; const int n = (int)clamp(js::ceil((l - 1) / 1.1), 1, 60);
	enum { AIR, WATER, ROOF }; auto at = [&](double t) {   // ROOF: under a lip, in the hollow of the wave
		const V3 p = mad(a, d, t); if (p.y < -1.5) return WATER; bool may = false; for (int i = 0; i < NWAVES && !may; i++) { const double q = p.z - S.A[i * 4] - bend(p.x); may = js::abs(q) < L / 2 + 2 && p.y < S.A[i * 4 + 1] * 1.25 * (q > 24 || q < -34 ? 0.35 : 1) + 0.7; } if (!may) return AIR;   // cheap first: only near a wave that is high enough can water be there
		const Column c = S.column(p.x, p.z); if (p.y < c.last().y - 0.1) return WATER; if (c.n < 3 || p.y >= c[0].y - 0.1) return AIR; return p.y > c[1].y + 0.05 ? WATER : ROOF; };
	auto was = AIR; double t0 = 0;
	for (int k = 0; k <= n; k++) {
		const double t = (0.5 + (l - 1) * k / n) / l; auto now = at(t); if (now == WATER) return true;
		if (k && now != was) { double x = t0, y = t; auto u = was; bool wet = false; for (int j = 0; j < 4 && !wet; j++) { const double m = (x + y) / 2; const auto v = at(m); wet = v == WATER; if (v == u) x = m; else y = m; } if (wet) return true;   // from the air to the place under the lip: through the thin lip, or round its edge?
			const V3 p = mad(a, d, x), q = mad(a, d, y); const Column c = S.column(p.x, p.z), e = S.column(q.x, q.z); if (c.n >= 3 && e.n >= 3) return true; } was = now; t0 = t;
	} return false;
}
/// The wave that he rides closes over him now, and opens again after he was inside for `seconds`.
bool Game::tube_now(double seconds) {
	Rider &R = rider; if (!R.line && !R.lineAir) return false; Wave *w = field.find(R.line ? R.ln.id : R.la.id); if (!w || w->soft) return false; const double t = R.line ? R.ln.t : R.la.t; WavePlan &q = w->plan; if (!q.on) { q.on = true; q.goal = w->h; q.hard = 1; } if (q.tubes < 0) q.tubes = 0;
	int i = 0; if (q.tubes < 4) i = q.tubes++; else for (int k = 0; k < 4; k++) if (q.done[k]) i = k; q.at[i] = t + 5; q.dur[i] = seconds; q.done[i] = false; return true;
}
/// The wave that he rides stays good for at least `seconds` more (a fight is not over yet). Also in a jump from it. False = he rides none, or it dies already.
bool Game::keep_wave(double seconds) {
	Rider &R = rider; const double most = clamp(seconds, 0, 60) + 6; if (R.line) { if (R.ln.end) return false; R.ln.max = fmax2(R.ln.max, R.ln.t + most - 6); if (Wave *w = field.find(R.ln.id)) if (w->plan.on) w->plan.len = fmax2(w->plan.len, R.ln.t + most); return true; }
	if (!R.lineAir && !R.lineAgain) return false; if (R.lineAir && R.la.end) return false; const double t = R.lineAir ? R.la.t : R.lg.t; if (R.lineAir) R.la.max = fmax2(R.la.max, t + most - 6); R.lg.max = fmax2(R.lg.max, t + most - 2); if (Wave *w = field.find(R.lineAir ? R.la.id : R.lg.id)) { if (!w->plan.on) return false; w->plan.len = fmax2(w->plan.len, t + most); } return true;
}
bool Game::step(double d, int keys, double axis) { poll(keys, axis); if (paused) return false; if (stop > 1e-6) { stop -= d; d *= stopScale; } d *= time_scale; dt = d; time += d; frame++; field.update(d, player.pos); update(d); return true; }
}
