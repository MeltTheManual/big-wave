// The whole game logic without any engine code: waves, board physics, tricks, camera, score, autopilot, game states. game.cpp ties the parts together.
// Everything is a port of the tuned HTML game with the same order of operations. `exact` = true gives its numbers bit for bit (test parity); false adds the improvements, each marked with "better:".
#pragma once
#include "surface.h"
#include "sea.h"
#include <functional>
#include <string>
#include <utility>
namespace surf {
struct Game;
// ---- events
struct Val { enum { NUM, STR, VEC, LIST, FLAG, WHOLE } kind; double n = 0; std::string s; V3 v; std::vector<std::string> list; Val(double x) : kind(NUM), n(x) {} Val(int x) : kind(WHOLE), n(x) {} Val(bool x) : kind(FLAG), n(x) {} Val(const char *x) : kind(STR), s(x) {} Val(std::string x) : kind(STR), s(std::move(x)) {} Val(V3 x) : kind(VEC), v(x) {} Val(std::vector<std::string> x) : kind(LIST), list(std::move(x)) {} };
struct Event { const char *type; double t = 0; int frame = 0; std::vector<std::pair<const char *, Val>> data; const Val *get(const char *k) const { for (auto &p : data) if (!strcmp(p.first, k)) return &p.second; return nullptr; } double num(const char *k) const { const Val *v = get(k); return v ? v->n : 0; } const std::string str(const char *k) const { const Val *v = get(k); return v ? v->s : std::string(); } bool is(const char *k) const { return !strcmp(type, k); } };

// ---- tricks
struct Trick { const char *id, *name; double dur, spin, flip, points; bool board_off; };
extern const Trick TRICKS[10];
const Trick *trick_by_id(const char *id);
inline double needs(const Trick &t) { return t.dur / 1.45 + 0.3; }        // seconds of air that a trick needs, from its start to a safe landing
struct TrickCall { const Trick *def = nullptr; double dir = 1; };
struct Input { double x = 0, y = 0; bool gas = false, brake = false, jump = false; double stall = 0; TrickCall trick; };

enum class Mode { ride, air, tube, wipeout };
inline bool wet(Mode m) { return m == Mode::ride || m == Mode::tube; }
/// What the other modules see of the rider.
struct Player {
	V3 pos, vel; Q4 q; Mode mode = Mode::ride; double mode_time = 0; V2 rest; SurfaceState surf; double speed = 0, steer = 0, lean = 0, carve = 0, slip = 0, crouch = 0.4, pump = 0, stall = 0, wobble = 0, alert = 0, sit = 1, draft = 0.05, dip = 0 /* under the water after a hard landing, m, 0 or less */;
	double air_time = 0, air_height = 0, air_vy = 0, air_spin = 0, air_flip = 0, land_in = 0; const Trick *trick = nullptr; double trick_t = 0, trick_time = 0, trick_dir = 1; double tube_inside = 0, tube_roof = 99, tube_depth = 0, tube_time = 0; bool line = false; double line_side = 1, line_time = 0, line_height = 0, line_key = 0; bool line_soft = false;
};

// ---- the ride along a wave
struct Line {
	int id = -1, i = 0; double side = 1, t = 0; bool armed = false; double x = 0; Spr v, g, roll, nose; double topT = 0, q = 0; bool tube = false /* phase: false = open face, true = tube */; double clock = 0, deep = 0; bool soft = false; double max = 0; bool end = false; V3 last; int tubes = 0; double drop = 0, lift = 0, dm = 0, coast = 0, key = 0, behind = 0; bool first = true; double cut = 1; Spr off; double armT = 1e9; /* seconds until a held key counts */ double zr = 0, held = 0; bool self = false; /* he took the wave by himself (assist) */ bool over = false; double upOff = 9; bool upWas = false; /* second press of the up key */ double deepV = 0, deepT = 0; bool warned = false, soon = false, shove = false, ease = false; /* he let go after the warning: the wave brings him forward */ double spit = -1; double shoot = 0; /* s: Space in the tube, he jumps at the exit */ Spr entry; /* he took it late, from behind the crest: metres that are left to his place on the face */
};
struct LineAgain { int id = -1; double side = 1, t = 0, max = 0; int tubes = 0; double until = 0; };

struct Rider {
	Game &G; WaveField &F; Surf surf, look; Player &P; double t = 0;
	V2 rest; Sample s; Mode mode = Mode::ride; double mt = 0; V3 fwd{ 0, 0, 1 }, vr, v, p, nS{ 0, 1, 0 }; double withWave = 0, steer = 0, roll = 0, omega = 0, f = 0, l = 0; bool gas = false, brake = false; double noGas = 9, still = 9, air0 = 0, wob = 0, charge = 0; bool held = false; double relT = 9, relC = 0.35, pumpV = 0, arc = 0, idle = 1, trimY = 0.4, noLine = 0, want = 0, lift = 0, yb = 0, vb = 0, yw = 0; bool ybSet = false; double go = 0, keyT = 0, alert = 0;
	double tubeT = 0, tubeOutT = 9, lipT = 0, stall = 0, airT = 0, lipFree = 0, revert = 0, white = 0, spin = 0, flip = 0, spinV = 0, spin0 = 0, boost = 0, latA = 0, psi = 0, tubeBest = 0, tubeWait = 0, tubeGone = 0, apex = 0, height = 0, y0 = 0, pop = 0, lipZ = 0, spinHold = 0, trimIn = 0, peel = VPEEL, uw = 0; bool under = false, popped = false, fresh = false, front = false, floating = false, special = false; double goSide = 0; int pc = 0, nw = 0; V3 tumble; Q4 qb, q0; bool q0Set = false;
	bool trickOn = false; struct { const Trick *def = nullptr; double dir = 1, t = 0, time = 0, rate = 1; } trick; bool pendOn = false; struct { const Trick *def = nullptr; double dir = 1, age = 0; } pend; std::vector<const Trick *> done; struct { double inside = 0, roof = 99, depth = 0; } tube;
	bool landOn = false; struct Land { double in = 0; V3 n{ 0, 1, 0 }, w; } land; bool nextOn = false; NextWave nextWave;
	bool line = false, lineAir = false, lineAgain = false; Line ln, la; LineAgain lg;
	struct Prev { Mode mode = Mode::ride; V3 p; V2 rest; V3 fwd, n; Q4 qb; double lift = 0, spin = 0, flip = 0, roll = 0, steer = 0, f = 0, l = 0, trick_t = 0; V3 v; } prev; double climbU = 99, omegaV = 0, rollV = 0, slam = 0; Spr leanOff; bool leanWet = true; int leaving = -1; /* the wave that he lets go */ const bool &exact;
	struct Glide { V3 raw, v, d, dv; double dip = 0; } g, g0; struct { Q4 raw, out; V3 w, v; bool on = false; int odd = 0; } turn; Q4 soft_turn(Q4 q, double dt, bool snap); double revertV = 0, speedOut = 0, vf = 0, washWhite = 0, washDepth = 0, washT = 0, washY = 0, washRise = 0; V3 washDir{ 0, 0, 1 }, washAxis; double washRoll = 0; bool washSet = false, washHit = false, washUnder = false, washKick = false, shut = false /* he fell in the tube, and it closes over the camera now */, openAsk = false; void glide(double h, bool fresh = false);   // better: where the others see him. The board has mass, so his place never moves by jerks
	// for the action modules. dashNow = m/s that the dash adds at this moment, safe = seconds in which nothing can make him fall
	double dashT = -1, dashV = 0, dashNow = 0, safe = 0, rescueT = -1, fallT = 0, fallSide = 0; int fallWave = -1; int assist = 0; bool tube_safe = false; double warnTime() const { return assist > 0 ? 1.8 : 1; } bool keyWas = false, brakeKey = false; double askSide = 0, askT = 0, askW = 0, bigD = 99, bigSide = 0; bool dash(); bool push(V3 dv); bool knock(V3 dir); bool rescue(double seconds); bool back_on_wave(); void dash_step(double h);
	std::function<void()> spy;                                         // tests look at each step
	explicit Rider(Game &game);
	void reset(double x, double zr, double side, double f0 = 0); struct Place { double x, z, side; }; Place good_place(double x, double z); double open_side(double x, double z, int w = -1); void stop_line(const char *why); void save(); void set_mode(Mode m) { mode = m; mt = 0; }
	void update(double dt, const Input &I); void step(double h, const Input &I); void ride(double h); void cushion(double h, const Sample &s, double rx, double rz); double slant(double goal, double uw, double f); double steer_help(double h, const Sample &s, V3 fwd, V3 side, V3 tu, double up, double uw, double f, bool front, bool inTube); void pump_work(double h, double f, const Sample &s); void hazards(double h, const Sample &s); void leave_tube();
	double coast_drag(double f) const; double timing() const { return 1 - smoothstep(0.05, 0.17, relT) * 0.55; } void on_release(); void takeoff(const Sample &s, V3 v, bool jump, double vy, bool hop = false); void off_lip(const Sample &s, V3 v, bool jump);
	void predict(); void air(double h); void start_trick(const Trick *def, double dir); void trick_step(double h, double left); void touch(Hit hit); void wipeout(const char *reason, double impact = 0); void wash(double h); void tumble_step(double h); double respawn();
	Q4 board_q(V3 fwd, V3 n, double roll); Q4 full_q(Q4 qb, double spin, double flip); void output(double a, double dt, bool snap = false);
	// line.cpp
	bool can_catch(const Sample &s, double side); void start_line(const Sample &s, double side); bool can_late(const Sample &s, double side); void end_line(const char *why); void steer_break(Line &l, double h); void line_step(double h); void other_side(Line &l); void tube_keys(Line &l, double key, double h); void release(double up); void tube_state(const Sample &s, double h); void tube_time(double h); void line_jump(double power); void line_air(double h);
};
double face_at(const Surf &S, int i, double x, double g);                   // rest coordinate of height g (0..1 of the wave) on the front face of wave i at x
inline V2 unroll(V3 t, V3 n) { double k = t.y / fmax2(0.2, 1 + n.y); return { t.x - k * n.x, t.z - k * n.z }; }   // tangent t of a surface with normal n, turned so that n points up: [x, z]

// ---- camera
struct CamOut { V3 pos{ 0, 5, 12 }, fwd{ 0, 0, -1 }, up{ 0, 1, 0 }; double fov = 1, yaw = 0, pitch = 0, roll = 0; int cut = 0; };
struct Camera {
	Game &G; Rider &R; Surf surf; double shake = 0, hit = 0; Spr look, across, wall, over; bool overOn = false; double overT = 9, overSide = 1; int overId = -1; bool waitOn = false, cave = false; double waitX = 0, waitZ = 9; int planI = -1; double plan = 0, room = 0, far = 0, swell = 0, closing = 13, vyS = 0, crossD = 99; struct { bool on = false, was = false, round = false; double a0 = 0, r0 = 9; double t = 0, all = 1; Spr x, z; double ax = 0, az = 0; } fly; /* the way from the crane to the rail when he takes a wave */ Spr dip, psi, y, mood, wB, wT, tz, ty, fy, ride, air, dist, away, calm, railZ; bool railZOn = false; V3 f, fv, vs; double py = 0, vy = 0, fov = 58 * DEG, lock = 0, railS = 0; const char *why = ""; /* reason of the last hard cut */ bool railOn = false, railOOn = false; int railI = 0, railId = -1; V3 railO; struct { double w = 8.5, amax = 70, wy = 7.5, ay = 4.6, ap = 3.2, follow = 0.3; } tune;
	struct { int cut = -1; V3 p, from, v, u, a; double yaw = 0, wy = 0, ay = 0, gy = 0, gwy = 0, pit = 0, wp = 0, ap = 0, gp = 0, gwp = 0, fov = 1, vf = 0, roll = 0, vr = 0, up = 0, vu = 0, top = 0; } o;
	Camera(Game &g, Rider &r); void on_event(const Event &e); struct Own { bool on = false; double side = 1; int i = -1, id = -1; bool free = false; }; Own owns(double pz); bool heading(double &a); void cut(); double wave_near(double x, double z); bool free_way(double X, double pz, double &low); double hollow(double X, double pz, double &Z); double diving = 0, clearY = 0; double shutT = 0, wetT = 0, riseV = 0; bool dived = false; double lift_(double py, double dt); void update(double dt);
	void steady(V3 want, V3 aim, double base, double shake0, double shake1, double fov, double roll, double dt, double tw, bool wipe);
};

/// The board floats on the real surface: wind waves under the hull, after the camera has been placed, so he goes up and down with the water while the picture stays calm.
struct Hull { V2 rest, dir{ 0, 1 }; double y = 0, sx = 0, sz = 0, on = 0, deep = 0; V3 water; };
struct Float { Sea sea; Spr y, tl, tr; double sit = 1, air = 0, off = 0, slam = 0, rest = 9; void update(Game &G, double dt); };

struct Score {
	Game *G = nullptr; bool on = false; double total = 0, pot = 0, mult = 1, timer = 0, hold = 5, special = 0, specialOn = 0; int jumps = 0, wipeouts = 0, clean = 0, rough = 0, tricks = 0; double tube = 0, tubeBest = 0, airBest = 0, live = 0, comboBest = 0; bool bestOn = false; std::string bestName; double bestPoints = 0; std::vector<const char *> recent; bool full = false;
	void reset(); void on_event(const Event &e); void add_points(const std::string &name, double pts, double mult = 1); void land(const Event &e); void tube_out(const Event &e); void lose(); double bank(); void update(double dt, const Player &P);
};

struct Autopilot {
	Rider &R; Rng rand; Input I; std::vector<const char *> recent; double t = 0; int count = 0; struct { bool on = false; int id = -1; int act = 0; double side = 1, late = 0; } plan; struct { bool on = false, yawOn = false; double yaw = 0, done = 0, wait = 0; } at; struct { bool on = false; double t = 0, up = 0; int n = 0; bool jump = false; } seg;
	Autopilot(Rider &r, uint32_t seed) : R(r) { rand.a = seed; I.gas = true; } double yaw(double want, double k = 1.4, double max = 0.7); const Input &update(double dt); void ride_line(double dt); void in_air();
};

enum class State { demo, free, heat, over };
enum Keys { K_GO = 1, K_BACK = 2, K_LEFT = 4, K_RIGHT = 8, K_JUMP = 16, K_TAP = 32 };       // K_JUMP: Space is down or was tapped, K_TAP: Space went down since the last step
constexpr double HEAT = 120, PAUSE_HOLD = 0.8;
struct Result { bool on = false, new_record = false; double record = 0, total = 0, tube = 0, tubeBest = 0, airBest = 0, bestPoints = 0, comboBest = 0, prev = 0; int jumps = 0, clean = 0, rough = 0, wipeouts = 0, tricks = 0; std::string bestName; };
struct Game {
	bool exact, autopilot = false; uint32_t seed = 7; double time = 0, dt = 1.0 / 60, time_scale = 1, shake = 1; int frame = 0; bool paused = false; WaveField field; Player player; CamOut cam; std::vector<Event> events; Score score; Rider rider; Autopilot bot; Float fl; Hull hull; Camera *camera = nullptr; State state = State::demo; double run_time = 0, time_left = HEAT, pause_hold = 0, late = 0, record = 0; Result result; Input hand; std::function<void(const Event &)> on_event;
	Game(uint32_t seed, bool exact, bool autopilot, State mode, uint32_t bot_seed = 5); ~Game() { delete camera; } Game(const Game &) = delete;
	void emit(const char *type, std::vector<std::pair<const char *, Val>> data = {});
	void start(State mode); void set_paused(bool on); void finish(); void poll(int keys, double axis = 0); void update(double dt); void guide_zone(double dt); void quiet_water(double dt); bool step(double dt, int keys, double axis = 0);   // one displayed frame. axis: a gamepad stick -1..1, 0 = the keys count. false = the game is paused
	bool face_point(double along, double g, Sample &out); bool water_between(V3 a, V3 b); bool tube_now(double seconds); bool keep_wave(double seconds); double stop = 0, stopScale = 0.15; /* real seconds of a hit stop */
	Surf probe;                                                        // the waves at the time of the present frame, for questions of the other modules
private: bool spent = false, last_jump = false, both_used = false; double both = -1, slow = 0, slowRest = 0, qv = 0; int count = 0, used[10] = {};
};
}
