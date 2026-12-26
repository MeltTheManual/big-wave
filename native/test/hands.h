// Simple, late, imperfect human players and the measures of the picture. Port of test/sim.mjs of the HTML game: the same random numbers give the same presses.
#pragma once
#include "tests.h"
#include <memory>
namespace surf {
enum { KW = 1, KS = 2, KA = 4, KD = 8, SP = 16 };
struct Sim {
	Game g; int down = 0, tap = 0; Sim(int seed, State mode, bool drive = true, bool autopilot = false, bool exact = false) : g(seed, exact, autopilot, mode) { if (drive && !autopilot) key(KW, true); }
	void key(int b, bool on) { if (((down & b) != 0) == on) return; if (on) { down |= b; tap |= b; } else down &= ~b; }
	bool step(double dt) { int k = down | tap | (tap & SP ? K_TAP : 0); tap = 0; return g.step(dt, k); }
	void flat() { g.field.flat = 0; for (Wave &w : g.field.waves) w.h = 0; }
	int count(const char *type) const { int n = 0; for (const Event &e : g.events) n += e.is(type); return n; }
	const Event *last(const char *type) const { for (size_t i = g.events.size(); i-- > 0;) if (g.events[i].is(type)) return &g.events[i]; return nullptr; }
	bool scored(const char *part) const { for (const Event &e : g.events) if (e.is("score") && e.str("name").find(part) != std::string::npos) return true; return false; }
};
typedef std::function<void(Sim &, double)> Hand;
Hand hand(const std::string &name, uint32_t seed);
struct Pic { double x, y, out, under, cover, d; };
Pic look_at(Sim &s);
inline double hyp(V3 a, V3 b) { return ::sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y) + (a.z - b.z) * (a.z - b.z)); }
inline double flat_d(V3 a, V3 b) { return ::hypot(a.x - b.x, a.z - b.z); }
}
