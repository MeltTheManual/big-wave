// Vectors, quaternions, small helpers: the same formulas and the same order as src/core/math.js of the HTML game.
#pragma once
#include "jsmath.h"
namespace surf {
constexpr double PI = 3.141592653589793, TAU = PI * 2, DEG = PI / 180;
inline double clamp(double x, double a, double b) { return x < a ? a : x > b ? b : x; }
inline double sat(double x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
inline double lerp(double a, double b, double t) { return a + (b - a) * t; }
inline double smoothstep(double a, double b, double x) { double t = sat((x - a) / (b - a)); return t * t * (3 - 2 * t); }
inline double fmax2(double a, double b) { return a > b ? a : b; }
inline double fmin2(double a, double b) { return a < b ? a : b; }
inline double ease(double rate, double dt) { return 1 - js::exp(-dt * rate); }
double wrap_angle(double a);
struct Spr { double x = 0, v = 0; };
/// Critically damped spring.
inline double spring(Spr &s, double target, double omega, double dt) { double e = js::exp(-omega * dt), d = s.x - target, t = (s.v + omega * d) * dt; s.v = (s.v - omega * t) * e; s.x = target + (d + t) * e; return s.x; }

struct V3 { double x = 0, y = 0, z = 0; double &operator[](int i) { return (&x)[i]; } double operator[](int i) const { return (&x)[i]; } };
struct V2 { double x = 0, y = 0; };
inline V3 add(V3 a, V3 b) { return { a.x + b.x, a.y + b.y, a.z + b.z }; }
inline V3 sub(V3 a, V3 b) { return { a.x - b.x, a.y - b.y, a.z - b.z }; }
inline V3 sub2(V3 a, V3 b, double k) { return { (a.x - b.x) * k, (a.y - b.y) * k, (a.z - b.z) * k }; }
inline V3 mul(V3 a, double s) { return { a.x * s, a.y * s, a.z * s }; }
inline V3 mad(V3 a, V3 b, double s) { return { a.x + b.x * s, a.y + b.y * s, a.z + b.z * s }; }
inline double dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline V3 cross(V3 a, V3 b) { return { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x }; }
inline double len(V3 a) { return js::hypot(a.x, a.y, a.z); }
inline double dist(V3 a, V3 b) { return js::hypot(a.x - b.x, a.y - b.y, a.z - b.z); }
inline V3 norm(V3 a) { double l = len(a); if (!(l != 0) || l != l) l = 1; return { a.x / l, a.y / l, a.z / l }; }
inline V3 lerp3(V3 a, V3 b, double t) { return { lerp(a.x, b.x, t), lerp(a.y, b.y, t), lerp(a.z, b.z, t) }; }
inline V3 reject(V3 a, V3 n) { return mad(a, n, -dot(a, n)); }
inline bool finite(V3 a) { double s = a.x + a.y + a.z; return s - s == 0; }

struct Q4 { double x = 0, y = 0, z = 0, w = 1; };
inline Q4 qaxis(V3 a, double ang) { double s = js::sin(ang / 2); return { a.x * s, a.y * s, a.z * s, js::cos(ang / 2) }; }
inline Q4 qmul(Q4 a, Q4 b) { return { a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x, a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w, a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z }; }
Q4 qnorm(Q4 q);
inline V3 qrot(Q4 q, V3 v) { double tx = 2 * (q.y * v.z - q.z * v.y), ty = 2 * (q.z * v.x - q.x * v.z), tz = 2 * (q.x * v.y - q.y * v.x); return { v.x + q.w * tx + q.y * tz - q.z * ty, v.y + q.w * ty + q.z * tx - q.x * tz, v.z + q.w * tz + q.x * ty - q.y * tx }; }
Q4 qslerp(Q4 a, Q4 b, double t);
Q4 qbasis(V3 x, V3 y, V3 z);
/// Orientation with local +z along fwd and local +y close to up.
inline Q4 qlook(V3 fwd, V3 up) { V3 z = norm(fwd), x = norm(cross(up, z)), y = cross(z, x); return qbasis(x, y, z); }
/// Seeded random numbers 0..1.
struct Rng { uint32_t a = 0; double operator()() { a += 0x6D2B79F5u; uint32_t t = (a ^ (a >> 15)) * (1u | a); t = (t + (t ^ (t >> 7)) * (61u | t)) ^ t; return (double)(t ^ (t >> 14)) / 4294967296.0; } };
inline double hash1(double n) { double s = js::sin(n * 127.1 + 311.7) * 43758.5453; return s - js::floor(s); }
}
