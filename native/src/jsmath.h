// The same elementary functions as the JavaScript engine V8 (which uses fdlibm, Copyright (C) 1993-2004 by Sun Microsystems, Inc. Permission to use, copy,
// modify, and distribute this software is freely granted, provided that this notice is preserved). With them the core gives bit for bit the same numbers as the tuned JS game.
#pragma once
#include <cstdint>
#include <cstring>
#include <cmath>
namespace js {
double sin(double x); double cos(double x); double atan(double x); double atan2(double y, double x); double asin(double x); double acos(double x); double exp(double x); double log(double x);
inline double tan(double x) { return ::tan(x); }              // V8 takes these two from the system library
extern double (*pow_)(double, double); inline double pow(double x, double y) { return pow_(x, y); }
inline double sqrt(double x) { return __builtin_sqrt(x); }
inline double floor(double x) { return __builtin_floor(x); }
inline double ceil(double x) { return __builtin_ceil(x); }
inline double abs(double x) { return __builtin_fabs(x); }
inline double round(double x) { double r = __builtin_ceil(x); return r - 0.5 > x ? r - 1 : r; }
inline double sign(double x) { return x > 0 ? 1.0 : x < 0 ? -1.0 : x; }
// Math.hypot of V8: scaled by the biggest part, Kahan sum
template <int N> inline double hypot_(const double (&a)[N]) {
	double m = 0; for (double v : a) { if (v != v) return v; if (v > m) m = v; } if (m == 0) return 0; double s = 0, c = 0;
	for (double v : a) { double n = v / m, k = n * n - c, p = s + k; c = (p - s) - k; s = p; } return __builtin_sqrt(s) * m;
}
inline double hypot(double x, double y) { double a[2] = { abs(x), abs(y) }; return hypot_(a); }
inline double hypot(double x, double y, double z) { double a[3] = { abs(x), abs(y), abs(z) }; return hypot_(a); }
inline double hypot(double x, double y, double z, double w) { double a[4] = { abs(x), abs(y), abs(z), abs(w) }; return hypot_(a); }
}
