// SurfCore: the game core as a Godot class. core/sim.gd is its only user for the game itself; other modules may call the questions (height, surface, column, sea_height) on Sim.native.
#include "state.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <memory>
using namespace godot;
class SurfCore : public RefCounted {
	GDCLASS(SurfCore, RefCounted)
	std::unique_ptr<surf::Game> game; PackedFloat64Array st; PackedFloat32Array wa, wb; PackedByteArray rows; size_t seen = 0; double shake = 1, record = 0; int assist = 0; bool tube_safe = false;
	surf::Game &G() { if (!game) setup(7, false, false, "demo"); return *game; }
	static surf::State mode_of(const String &m) { return m == "heat" ? surf::State::heat : m == "free" ? surf::State::free : surf::State::demo; }
	static Vector3 v3(surf::V3 v) { return Vector3(v.x, v.y, v.z); }
	template <class T> static PackedByteArray bytes(const std::vector<T> &v) { PackedByteArray b; b.resize(v.size() * sizeof(T)); memcpy(b.ptrw(), v.data(), v.size() * sizeof(T)); return b; }
protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("setup", "seed", "exact", "autopilot", "mode"), &SurfCore::setup); ClassDB::bind_method(D_METHOD("start", "mode"), &SurfCore::start); ClassDB::bind_method(D_METHOD("fall"), &SurfCore::fall);
		ClassDB::bind_method(D_METHOD("dash"), &SurfCore::dash); ClassDB::bind_method(D_METHOD("push", "velocity"), &SurfCore::push); ClassDB::bind_method(D_METHOD("knock", "dir"), &SurfCore::knock); ClassDB::bind_method(D_METHOD("rescue", "seconds"), &SurfCore::rescue);
		ClassDB::bind_method(D_METHOD("wave_request", "seconds", "height", "side", "length", "tubes", "own_tubes", "quick"), &SurfCore::wave_request, DEFVAL(false)); ClassDB::bind_method(D_METHOD("wave_calm", "seconds"), &SurfCore::wave_calm); ClassDB::bind_method(D_METHOD("wave_tube", "seconds"), &SurfCore::wave_tube); ClassDB::bind_method(D_METHOD("wave_keep", "seconds"), &SurfCore::wave_keep); ClassDB::bind_method(D_METHOD("wave_next"), &SurfCore::wave_next); ClassDB::bind_method(D_METHOD("set_tube_safe", "on"), &SurfCore::set_tube_safe); ClassDB::bind_method(D_METHOD("set_assist", "amount"), &SurfCore::set_assist); ClassDB::bind_method(D_METHOD("hit_stop", "seconds", "scale"), &SurfCore::hit_stop);
		ClassDB::bind_method(D_METHOD("face_point", "along", "height"), &SurfCore::face_point); ClassDB::bind_method(D_METHOD("water_between", "a", "b"), &SurfCore::water_between); ClassDB::bind_method(D_METHOD("set_paused", "on"), &SurfCore::set_paused); ClassDB::bind_method(D_METHOD("is_paused"), &SurfCore::is_paused); ClassDB::bind_method(D_METHOD("step", "dt", "keys", "axis"), &SurfCore::step);
		ClassDB::bind_method(D_METHOD("state"), &SurfCore::state); ClassDB::bind_method(D_METHOD("waves_a"), &SurfCore::waves_a); ClassDB::bind_method(D_METHOD("waves_b"), &SurfCore::waves_b); ClassDB::bind_method(D_METHOD("wave_rows"), &SurfCore::wave_rows); ClassDB::bind_method(D_METHOD("take_events"), &SurfCore::take_events); ClassDB::bind_method(D_METHOD("result"), &SurfCore::result); ClassDB::bind_method(D_METHOD("score_info"), &SurfCore::score_info);
		ClassDB::bind_method(D_METHOD("height", "x", "z"), &SurfCore::height); ClassDB::bind_method(D_METHOD("heights", "places"), &SurfCore::heights); ClassDB::bind_method(D_METHOD("surface", "x", "zr"), &SurfCore::surface); ClassDB::bind_method(D_METHOD("column", "x", "z"), &SurfCore::column); ClassDB::bind_method(D_METHOD("sea_height", "x", "z"), &SurfCore::sea_height);
		ClassDB::bind_method(D_METHOD("table0"), &SurfCore::table0); ClassDB::bind_method(D_METHOD("table1"), &SurfCore::table1); ClassDB::bind_method(D_METHOD("sea_h0"), &SurfCore::sea_h0); ClassDB::bind_method(D_METHOD("sea_kw"), &SurfCore::sea_kw); ClassDB::bind_method(D_METHOD("set_record", "points"), &SurfCore::set_record); ClassDB::bind_method(D_METHOD("set_shake", "amount"), &SurfCore::set_shake); ClassDB::bind_method(D_METHOD("set_time_left", "seconds"), &SurfCore::set_time_left);
	}
public:
	/// A new sea. seed 7 = the usual one. exact = the rules of the HTML game bit for bit. mode: demo, free, heat.
	void setup(int64_t seed, bool exact, bool autopilot, const String &mode) { game = std::make_unique<surf::Game>((uint32_t)seed, exact, autopilot, mode_of(mode)); game->shake = shake; game->record = record; game->rider.assist = assist; game->rider.tube_safe = tube_safe; seen = 0; }
	void start(const String &mode) { G().start(mode_of(mode)); }
	/// He falls now, by the normal rules (for pictures and tests: --fall=17.5).
	void fall() { if (!G().paused) G().rider.wipeout("balance"); }
	// ---- for the action modules. Sim has the same names with a word of use
	bool dash() { return !G().paused && G().rider.dash(); }
	bool push(const Vector3 &v) { return G().rider.push({ v.x, v.y, v.z }); }
	bool knock(const Vector3 &v) { return G().rider.knock({ v.x, v.y, v.z }); }
	bool rescue(double seconds) { return G().rider.rescue(seconds); }
	double wave_request(double seconds, double height, int64_t side, double length, const PackedFloat64Array &tubes, bool own_tubes, bool quick) { surf::WaveAsk a; a.near = quick; a.at = seconds; a.height = height; a.side = side > 0 ? 1 : side < 0 ? -1 : 0; a.length = length; if (own_tubes) { a.tubes = (int)std::min<int64_t>(4, tubes.size() / 2); for (int i = 0; i < a.tubes; i++) { a.tube_at[i] = tubes[i * 2]; a.tube_for[i] = tubes[i * 2 + 1]; } } return G().field.ask(a); }
	void wave_calm(double seconds) { G().field.calm(seconds); }
	bool wave_tube(double seconds) { return G().tube_now(seconds); }
	void set_assist(int64_t n) { assist = (int)n; if (game) game->rider.assist = assist; }
	void set_tube_safe(bool on) { tube_safe = on; if (game) game->rider.tube_safe = on; }
	void hit_stop(double seconds, double scale) { if (!G().exact) { G().stop = CLAMP(seconds, 0.0, 0.5); G().stopScale = CLAMP(scale, 0.05, 1.0); } }
	bool wave_keep(double seconds) { return G().keep_wave(seconds); }
	double wave_next() { return G().field.next_in(); }
	Dictionary face_point(double along, double height) { surf::Sample s; Dictionary d; if (!G().face_point(along, height, s)) return d; d["pos"] = v3(s.pos); d["normal"] = v3(s.n); d["velocity"] = v3(s.w); d["b"] = s.b; d["H"] = s.H; return d; }
	bool water_between(const Vector3 &a, const Vector3 &b) { return G().water_between({ a.x, a.y, a.z }, { b.x, b.y, b.z }); }
	void set_paused(bool on) { G().set_paused(on); }
	bool is_paused() { return G().paused; }
	/// One displayed frame of dt real seconds. keys: 1 go, 2 back, 4 left, 8 right, 16 jump is down (or was tapped), 32 jump went down since the last step. false = the game is paused.
	bool step(double dt, int64_t keys, double axis) { bool r = G().step(dt, (int)keys, axis); if (r) game->probe.at(0); return r; }
	PackedFloat64Array state() { if (st.size() != surf::STATE_SIZE) st.resize(surf::STATE_SIZE); surf::fill_state(G(), st.ptrw()); return st; }
	PackedFloat32Array waves_a() { if (wa.size() != 32) wa.resize(32); memcpy(wa.ptrw(), G().field.A.a, 128); return wa; }
	PackedFloat32Array waves_b() { if (wb.size() != 32) wb.resize(32); memcpy(wb.ptrw(), G().field.B.a, 128); return wb; }
	/// The picture for g_waves: rows A, B, A and B of the last frame (a wave that starts again far out keeps no history)
	PackedByteArray wave_rows() { if (rows.size() != 512) rows.resize(512); uint8_t *p = rows.ptrw(); const surf::WaveField &f = G().field; memcpy(p, f.A.a, 128); memcpy(p + 128, f.B.a, 128); memcpy(p + 256, f.pA.a, 128); memcpy(p + 384, f.pB.a, 128); return rows; }
	/// Events since the last call: [{type, t, ...}]
	Array take_events() {
		Array a; auto &E = G().events; for (; seen < E.size(); seen++) { const surf::Event &e = E[seen]; Dictionary d; d["type"] = String(e.type); d["t"] = e.t; for (auto &p : e.data) { const surf::Val &v = p.second; Variant x; switch (v.kind) { case surf::Val::STR: x = String::utf8(v.s.c_str()); break; case surf::Val::FLAG: x = v.n != 0; break; case surf::Val::WHOLE: x = (int64_t)v.n; break; case surf::Val::VEC: x = v3(v.v); break; case surf::Val::LIST: { Array l; for (auto &s : v.list) l.push_back(String(s.c_str())); x = l; break; } default: x = v.n; } d[p.first] = x; } a.push_back(d); }
		if (E.size() > 4096) { E.clear(); seen = 0; } return a;
	}
	Dictionary result() { Dictionary d; const surf::Result &r = G().result; if (!r.on) return d; d["total"] = (int64_t)r.total; d["record"] = (int64_t)r.record; d["new_record"] = r.new_record; d["jumps"] = r.jumps; d["clean"] = r.clean; d["rough"] = r.rough; d["wipeouts"] = r.wipeouts; d["tricks"] = r.tricks; d["tube"] = r.tube; d["tube_best"] = r.tubeBest; d["air_best"] = r.airBest; d["best_name"] = String::utf8(r.bestName.c_str()); d["best_points"] = (int64_t)r.bestPoints; d["prev"] = (int64_t)r.prev; d["combo_best"] = (int64_t)r.comboBest; return d; }
	Dictionary score_info() { Dictionary d; const surf::Score &s = G().score; d["jumps"] = s.jumps; d["clean"] = s.clean; d["rough"] = s.rough; d["wipeouts"] = s.wipeouts; d["tricks"] = s.tricks; d["tube"] = s.tube; d["tube_best"] = s.tubeBest; d["air_best"] = s.airBest; d["best_name"] = String::utf8(s.bestName.c_str()); d["best_points"] = (int64_t)s.bestPoints; return d; }
	double height(double x, double z) { G(); return game->probe.top(x, z); }                              ///< height of the highest water at world (x, z), without the wind waves
	PackedFloat32Array heights(const PackedVector2Array &p) { G(); PackedFloat32Array o; o.resize(p.size()); float *w = o.ptrw(); const Vector2 *r = p.ptr(); for (int64_t i = 0; i < p.size(); i++) w[i] = (float)game->probe.top(r[i].x, r[i].y); return o; }
	/// Rest point (x, zr) -> {pos, normal, velocity, b, H, ahead, y01, foam, lip, sky, wave}
	Dictionary surface(double x, double zr) { surf::SurfaceState s = G().field.eval(x, zr); Dictionary d; d["pos"] = v3(s.pos); d["normal"] = v3(s.n); d["velocity"] = v3(s.vel); d["b"] = s.b; d["H"] = s.H; d["ahead"] = s.ahead; d["y01"] = s.y01; d["foam"] = s.foam; d["lip"] = s.lip; d["sky"] = s.sky; d["wave"] = s.wave; return d; }
	PackedVector2Array column(double x, double z) { G(); surf::Column c = game->probe.column(x, z); PackedVector2Array o; for (int i = 0; i < c.n; i++) o.push_back(Vector2(c[i].y, c[i].zr)); return o; }   ///< all water levels at world (x, z), top first: (height, zr). Three = a lip: its top, its underside, the water below
	double sea_height(double x, double z) { surf::Sea &s = G().fl.sea; s.at(game->field.time); return s.height(x, z); }   ///< only the wind waves, m
	PackedByteArray table0() { return bytes(surf::tables().T0); }
	PackedByteArray table1() { return bytes(surf::tables().T1); }
	PackedByteArray sea_h0() { return bytes(surf::spectrum().h0); }
	PackedByteArray sea_kw() { return bytes(surf::spectrum().kw); }
	void set_record(double p) { record = p; if (game) game->record = p; }
	void set_shake(double a) { shake = a; if (game) game->shake = a; }
	void set_time_left(double s) { G().time_left = s; }
};
static void init_module(ModuleInitializationLevel l) { if (l == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(SurfCore); }
static void end_module(ModuleInitializationLevel) {}
extern "C" __declspec(dllexport) GDExtensionBool surfcore_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) { GDExtensionBinding::InitObject o(get, lib, init); o.register_initializer(init_module); o.register_terminator(end_module); o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE); return o.init(); }
