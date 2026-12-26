// Time-exact samples of the wave field for the 120 Hz physics. A Surf holds the waves at field time + offset, so physics steps between frames and landing predictions see the correct wave.
#pragma once
#include "field.h"
namespace surf {
struct Sample { double x = 0, zr = 0; V3 pos, tx, tz, n{ 0, 1, 0 }, w; int wave = -1; double b = 0, H = 0, ahead = 1e3, u = 0, rel = 99, lip = 0, foam = 0, y01 = 0; };
struct Hit { double y, zr; };
struct Column { int n = 0; Hit h[24]; const Hit &operator[](int i) const { return h[i]; } const Hit &last() const { return h[n - 1]; } void push(double y, double zr) { if (n < 24) h[n++] = { y, zr }; } };
struct NextWave { int i = -1; double zc = 0, dist = 0, b = 0, ahead = 200, H = 0; };
struct Surf {
	WaveField &f; Pack A, B, A2, B2; double off = 0, time = 0; explicit Surf(WaveField &field) : f(field) {}
	Surf &at(double off);                                              // set the wave time to field time + off seconds
	int cell(double x, double zr) const { return WaveField::cell(x, zr, A); }
	V3 pos(double x, double zr, int i) const { return f.position(x, zr, i, A, B, time); }
	Phase phase(double x, int i) const { return f.phase(x, i, A, B); }
	Sample sample(double x, double zr) const;                          // everything the board needs at a rest point. w = water velocity, rel = rest metres from the crest (+ = shore side)
	Column column(double x, double z) const;                           // all surface crossings above world (x, z), top first. Three = there is a lip: top, underside, water below it
	double top(double x, double z) const { return column(x, z).h[0].y; }
	NextWave wave(int i, double x, double z) const { double zc = A[i * 4] + bend(x); Phase p = phase(x, i); return { i, zc, z - zc, p.b, p.ahead, p.H }; }
	NextWave next(double x, double z, double skip = 2) const;          // the wave whose crest is the next one seaward of world z
};
}
