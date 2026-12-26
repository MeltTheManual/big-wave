// Score, risk-and-bank combo, special meter. Points of each landing, tube and lip hit go into a pot with a multiplier. The pot is safe only when it is banked:
// by itself when the combo is complete (multiplier x5, about four good landings), or when the combo timer ends on the water. A wipeout keeps only half of the plain points and loses the multiplier.
#include "game.h"
#include <cstdio>
namespace surf {
static const double HOLD = 5, FULL = 5;
const Trick TRICKS[10] = {
	{ "spin360", "Air 360", 1.10, TAU, 0, 400, false }, { "spin720", "Air 720", 1.40, TAU * 2, 0, 1000, false }, { "rodeo", "Rodeo Flip", 1.45, 0, TAU, 1100, false }, { "tailgrab", "Tail Grab", 1.25, TAU, 0, 700, false }, { "superman", "Superman", 1.50, 0, 0, 900, true },
	{ "holdout", "Hold-Out", 1.60, 0, 0, 950, true }, { "kickflip", "Kickflip", 1.15, 0, 0, 850, true }, { "layback", "Layback Air", 1.10, TAU / 2, 0, 600, false }, { "stalefish", "Stalefish", 1.10, 0, 0, 500, false }, { "method", "Method Air", 1.15, 0, 0, 550, false } };
const Trick *trick_by_id(const char *id) { for (const Trick &t : TRICKS) if (!strcmp(t.id, id)) return &t; return nullptr; }
/// Number with fixed decimals; a tie goes up, as in JavaScript.
static std::string fixed(double x, int d) { char b[40]; snprintf(b, sizeof b, "%.*f", d, __builtin_nextafter(x, 1e300)); return b; }
void Score::reset() { total = pot = timer = special = specialOn = tube = tubeBest = airBest = live = comboBest = 0; jumps = wipeouts = clean = rough = tricks = 0; mult = 1; hold = HOLD; bestOn = false; bestPoints = 0; bestName.clear(); recent.clear(); full = false; }
void Score::on_event(const Event &e) {
	if (!on) return; if (e.is("land")) land(e); else if (e.is("tubeOut")) tube_out(e); else if (e.is("wipeout")) lose(); else if (e.is("lipHit")) add_points("Lip hit", 150 * e.num("power"), 0.5);
	else if (e.is("lineEnd")) { double t = e.num("time"); if (e.str("why") != "fall" && t > 3) add_points("Long ride " + fixed(t, 0) + " s", t * 70, 0.5 + 0.5 * js::floor(t / 8)); }
}
void Score::add_points(const std::string &name, double pts, double m) {
	pts = js::round(pts * (specialOn > 0 ? 2 : 1) / 10) * 10; pot += pts; mult = fmin2(12, mult + m); bool was = full; full = mult >= FULL; timer = full ? (was ? fmin2(timer, 1) : 1) : HOLD;   // a complete combo is safe after one second on the water. More points do not start that second again
	if (!bestOn || pts > bestPoints) { bestOn = true; bestName = name; bestPoints = pts; } G->emit("score", { { "name", name }, { "points", pts }, { "total", total } }); G->emit("combo", { { "points", pot }, { "mult", mult } });
}
void Score::land(const Event &e) {
	const Val *list = e.get("tricks"); const auto &T = list->list; double time = e.num("time"); bool cl = e.str("quality") == "clean"; if (time < 0.7 && T.empty()) return; jumps++; (cl ? clean : rough)++; airBest = fmax2(airBest, time); double q = cl ? 1 : 0.5, sum = 0; std::string names; int fresh = 0;
	for (const std::string &id : T) { const Trick *t = trick_by_id(id.c_str()); int n = 0; for (const char *r : recent) if (!strcmp(r, t->id)) n++; sum += t->points * js::pow(0.6, n); if (!names.empty()) names += " + "; names += t->name; if (!n) fresh++; recent.push_back(t->id); if (recent.size() > 7) recent.erase(recent.begin()); tricks++; }
	sum += fmax2(0, time - 0.8) * 90 + e.num("height") * 12; if (T.size() > 1) sum *= 1.3; std::string name = !names.empty() ? names : time > 1.9 ? "Big air" : "Air";
	add_points(cl ? name : name + " (rough)", sum * q, q * (0.5 + 0.5 * fresh)); if (specialOn <= 0) { special = sat(special + q * (0.06 + 0.1 * fresh)); if (special >= 1) { specialOn = 12; G->emit("special", { { "on", true } }); } }
}
void Score::tube_out(const Event &e) { double t = e.num("time"); if (t < 0.5) return; tube += t; tubeBest = fmax2(tubeBest, t); add_points("Tube " + fixed(t, 1) + " s", t * 260 * (1 + e.num("depth") / 15), 1 + js::floor(t / 2)); if (specialOn <= 0) special = fmin2(0.99, special + 0.08 * t); }
void Score::lose() { wipeouts++; double kept = js::round(pot / 20) * 10, lost = pot * mult - kept; total += kept; pot = 0; mult = 1; timer = 0; full = false; if (specialOn > 0) { specialOn = 0; special = 0; G->emit("special", { { "on", false } }); } else special *= 0.5; if (lost > 0) G->emit("combo", { { "points", 0.0 }, { "mult", 1.0 }, { "lost", js::round(lost) }, { "kept", kept } }); }
double Score::bank() { if (pot == 0) return 0; double p = js::round(pot * mult / 10) * 10; bool f = full; total += p; comboBest = fmax2(comboBest, p); pot = 0; mult = 1; timer = 0; full = false; G->emit("bank", { { "points", p }, { "total", total }, { "full", f } }); return p; }
void Score::update(double dt, const Player &P) {
	if (!on) return; live = P.mode == Mode::tube ? js::round(P.tube_time * 26 * (1 + P.tube_depth / 15)) * 10 : 0;
	if (specialOn > 0) { specialOn = fmax2(0, specialOn - dt); special = specialOn / 12; if (specialOn == 0) G->emit("special", { { "on", false } }); }
	if (pot != 0 && P.mode == Mode::ride && (timer -= dt) <= 0) bank();
}
}
