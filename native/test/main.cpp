// surftest: checks of the game core without engine and graphics. core/tests/run.py starts it.
#include "hands.h"
#include <chrono>
#include <cstdio>
#include <algorithm>
int THREADS = 4; using namespace surf;
static double now() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static int bench() {
	double t0 = now(); tables(); double t1 = now(); spectrum(); double t2 = now(); printf("wave tables %.0f ms, sea spectrum %.0f ms\n", t1 - t0, t2 - t1); int bad = 0;
	for (int seed : { 7, 3, 11 }) { double a = 0, b = 0; std::vector<double> T(9000, 1e9); for (int k = 0; k < 4; k++) { a = now(); Game G(seed, false, true, State::free); b = now(); for (int i = 0; i < 9000; i++) { double x = now(); G.step(1.0 / 60, 0); T[i] = std::min(T[i], now() - x); } }   // the same ride four times: other programs disturb a picture once, not each time
		std::sort(T.begin(), T.end()); double s = 0; for (double x : T) s += x; bool ok = s / 9000 < 0.5 && T[T.size() - 9] < 2; bad += !ok; printf("%s seed %2d, autopilot 150 s at 60 Hz: start %.1f ms, step average %.3f ms, 99 %% %.3f ms, 99.9 %% %.3f ms, worst %.3f ms\n", ok ? "ok  " : "FAIL", seed, b - a, s / 9000, T[8910], T[8991], T.back()); } return bad;
}
/// Half an hour of riding, then a new ride: finite numbers, no growth, back near the middle of the world.
static int longrun() {
	Sim s(7, State::free, true, false, false); Hand h = hand("driver", 42); double far = 0; int nan = 0; while (s.g.time < 1800) { h(s, s.g.time); s.step(1.0 / 60); const Player &P = s.g.player; far = fmax2(far, hyp(P.pos, { 0, 0, 0 })); nan += !finite(P.pos) || !finite(s.g.cam.pos); }
	s.g.start(State::heat); double d = hyp(s.g.player.pos, { 0, 0, 0 }); for (int i = 0; i < 600; i++) s.step(1.0 / 60); bool ok = !nan && d < 200 && finite(s.g.cam.pos) && s.g.player.speed < 40; printf("%s 30 minutes: %.0f m away at most, bad numbers %d, falls %d, rides %d; the next ride starts %.0f m from the middle\n", ok ? "ok  " : "FAIL", far, nan, s.count("wipeout"), s.count("line"), d); return !ok;
}
int main(int c, char **v) {
	setvbuf(stdout, nullptr, _IOLBF, 4096); std::string cmd = c > 1 ? v[1] : ""; if (const char *t = getenv("SURF_THREADS")) THREADS = atoi(t); int bad = 1;
	if (cmd == "parity" && c > 2) bad = parity(v[2], c > 3 ? v[3] : ""); else if (cmd == "bench") bad = bench(); else if (cmd == "long") bad = longrun(); else if (cmd == "findfall") bad = findfall();
	else if (cmd == "trace" && c > 5) { EXACT = c > 6; bad = trace(v[2], atof(v[3]), atof(v[4]), atof(v[5])); }
	else { int hz = 60, seeds = 10; double secs = 120; for (int i = 2; i < c; i++) { std::string a = v[i]; if (a == "exact") EXACT = true; else if (a.rfind("seeds=", 0) == 0) seeds = atoi(v[i] + 6); else if (a.rfind("secs=", 0) == 0) secs = atof(v[i] + 5); else hz = atoi(v[i]); } printf("---- %s at %d Hz%s\n", cmd.c_str(), hz, EXACT ? ", exact JavaScript rules" : ""); if (cmd == "still") bad = still(hz); else if (cmd == "letgo") bad = letgo(hz); else if (cmd == "ride") bad = ride(hz); else if (cmd == "jumps") bad = jumps(hz, seeds, secs); else if (cmd == "smooth") bad = smooth(hz); else if (cmd == "carve") bad = carve(hz); else if (cmd == "bots") bad = bots(hz); else if (cmd == "cross") bad = cross(hz); else if (cmd == "falls") bad = falls(hz); else if (cmd == "judge") bad = judge(hz); else if (cmd == "view") bad = view(hz); else if (cmd == "action") bad = action(hz); else if (cmd == "control") bad = control(hz); else if (cmd == "story") bad = story(hz); else if (cmd == "small") bad = small_points(hz); else if (cmd == "deep") bad = deep(hz); else puts("surftest parity <folder> [names] | bench | still, letgo, ride, jumps, smooth [hz] [exact]"); } printf(bad ? "%d FAILED\n" : "all passed\n", bad); return bad ? 1 : 0;
}
