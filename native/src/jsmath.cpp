#include "jsmath.h"
// fdlibm 5.3 as used in V8 src/base/ieee754.cc
namespace js {
double (*pow_)(double, double) = ::pow;   // the parity test puts the pow of the Microsoft library here
typedef uint32_t u32; typedef int32_t i32; typedef uint64_t u64;
static inline u64 bits(double x) { u64 u; memcpy(&u, &x, 8); return u; }
static inline double real(u64 u) { double x; memcpy(&x, &u, 8); return x; }
static inline i32 hi(double x) { return (i32)(bits(x) >> 32); }
static inline u32 lo(double x) { return (u32)bits(x); }
static inline double with_hi(double x, i32 h) { return real(((u64)(u32)h << 32) | lo(x)); }
static inline double cut(double x) { return real(bits(x) & 0xffffffff00000000ull); }
static inline double make(i32 h, u32 l) { return real(((u64)(u32)h << 32) | l); }

static const double invpio2 = 6.36619772367581382433e-01, pio2_1 = 1.57079632673412561417e+00, pio2_1t = 6.07710050650619224932e-11, pio2_2 = 6.07710050630396597660e-11, pio2_2t = 2.02226624879595063154e-21, pio2_3 = 2.02226624871116645580e-21, pio2_3t = 8.47842766036889956997e-32;
static int rem_pio2(double x, double *y) {
	i32 hx = hi(x), ix = hx & 0x7fffffff; double z;
	if (ix <= 0x3fe921fb) { y[0] = x; y[1] = 0; return 0; }
	if (ix < 0x4002d97c) {
		if (hx > 0) { z = x - pio2_1; if (ix != 0x3ff921fb) { y[0] = z - pio2_1t; y[1] = (z - y[0]) - pio2_1t; } else { z -= pio2_2; y[0] = z - pio2_2t; y[1] = (z - y[0]) - pio2_2t; } return 1; }
		z = x + pio2_1; if (ix != 0x3ff921fb) { y[0] = z + pio2_1t; y[1] = (z - y[0]) + pio2_1t; } else { z += pio2_2; y[0] = z + pio2_2t; y[1] = (z - y[0]) + pio2_2t; } return -1;
	}
	if (ix > 0x413921fb) { if (ix >= 0x7ff00000) { y[0] = y[1] = x - x; return 0; } x = __builtin_fmod(x, 6.283185307179586476925); return rem_pio2(x, y); }   // over 1.6 million: never used by the game
	double t = abs(x); int n = (int)(t * invpio2 + 0.5); double fn = n, r = t - fn * pio2_1, w = fn * pio2_1t;
	if (n < 32 && ix != hi(n * 1.57079632679489661923)) y[0] = r - w;
	else { int j = ix >> 20; y[0] = r - w; int i = j - ((hi(y[0]) >> 20) & 0x7ff); if (i > 16) { t = r; w = fn * pio2_2; r = t - w; w = fn * pio2_2t - ((t - r) - w); y[0] = r - w; i = j - ((hi(y[0]) >> 20) & 0x7ff); if (i > 49) { t = r; w = fn * pio2_3; r = t - w; w = fn * pio2_3t - ((t - r) - w); y[0] = r - w; } } }
	y[1] = (r - y[0]) - w; if (hx < 0) { y[0] = -y[0]; y[1] = -y[1]; return -n; } return n;
}
static inline double k_cos(double x, double y) {
	i32 ix = hi(x) & 0x7fffffff; if (ix < 0x3e400000) { if ((int)x == 0) return 1; }
	double z = x * x, r = z * (4.16666666666666019037e-02 + z * (-1.38888888888741095749e-03 + z * (2.48015872894767294178e-05 + z * (-2.75573143513906633035e-07 + z * (2.08757232129817482790e-09 + z * -1.13596475577881948265e-11)))));
	if (ix < 0x3FD33333) return 1 - (0.5 * z - (z * r - x * y));
	double qx = ix > 0x3fe90000 ? 0.28125 : make(ix - 0x00200000, 0), iz = 0.5 * z - qx, a = 1 - qx; return a - (iz - (z * r - x * y));
}
static inline double k_sin(double x, double y, int iy) {
	i32 ix = hi(x) & 0x7fffffff; if (ix < 0x3e400000) { if ((int)x == 0) return x; }
	const double S1 = -1.66666666666666324348e-01; double z = x * x, v = z * x, r = 8.33333333332248946124e-03 + z * (-1.98412698298579493134e-04 + z * (2.75573137070700676789e-06 + z * (-2.50507602534068634195e-08 + z * 1.58969099521155010221e-10)));
	return iy == 0 ? x + v * (S1 + z * r) : x - ((z * (0.5 * y - v * r) - y) - v * S1);
}
double sin(double x) {
	i32 ix = hi(x) & 0x7fffffff; if (ix <= 0x3fe921fb) return k_sin(x, 0, 0); if (ix >= 0x7ff00000) return x - x; double y[2]; int n = rem_pio2(x, y);
	switch (n & 3) { case 0: return k_sin(y[0], y[1], 1); case 1: return k_cos(y[0], y[1]); case 2: return -k_sin(y[0], y[1], 1); default: return -k_cos(y[0], y[1]); }
}
double cos(double x) {
	i32 ix = hi(x) & 0x7fffffff; if (ix <= 0x3fe921fb) return k_cos(x, 0); if (ix >= 0x7ff00000) return x - x; double y[2]; int n = rem_pio2(x, y);
	switch (n & 3) { case 0: return k_cos(y[0], y[1]); case 1: return -k_sin(y[0], y[1], 1); case 2: return -k_cos(y[0], y[1]); default: return k_sin(y[0], y[1], 1); }
}
double atan(double x) {
	static const double ah[] = { 4.63647609000806093515e-01, 7.85398163397448278999e-01, 9.82793723247329054082e-01, 1.57079632679489655800e+00 }, al[] = { 2.26987774529616870924e-17, 3.06161699786838301793e-17, 1.39033110312309984516e-17, 6.12323399573676603587e-17 };
	static const double T[] = { 3.33333333333329318027e-01, -1.99999999998764832476e-01, 1.42857142725034663711e-01, -1.11111104054623557880e-01, 9.09088713343650656196e-02, -7.69187620504482999495e-02, 6.66107313738753120669e-02, -5.83357013379057348645e-02, 4.97687799461593236017e-02, -3.65315727442169155270e-02, 1.62858201153657823623e-02 };
	i32 hx = hi(x), ix = hx & 0x7fffffff; int id; if (ix >= 0x44100000) { if (x != x) return x + x; return hx > 0 ? ah[3] + al[3] : -ah[3] - al[3]; }
	if (ix < 0x3fdc0000) { if (ix < 0x3e400000) return x; id = -1; }
	else { x = abs(x); if (ix < 0x3ff30000) { if (ix < 0x3fe60000) { id = 0; x = (2.0 * x - 1) / (2.0 + x); } else { id = 1; x = (x - 1) / (x + 1); } } else { if (ix < 0x40038000) { id = 2; x = (x - 1.5) / (1 + 1.5 * x); } else { id = 3; x = -1.0 / x; } } }
	double z = x * x, w = z * z, s1 = z * (T[0] + w * (T[2] + w * (T[4] + w * (T[6] + w * (T[8] + w * T[10]))))), s2 = w * (T[1] + w * (T[3] + w * (T[5] + w * (T[7] + w * T[9]))));
	if (id < 0) return x - x * (s1 + s2); z = ah[id] - ((x * (s1 + s2) - al[id]) - x); return hx < 0 ? -z : z;
}
double atan2(double y, double x) {
	const double pi = 3.1415926535897931160E+00, pi_lo = 1.2246467991473531772E-16, po2 = 1.5707963267948965580E+00, po4 = 7.8539816339744827900E-01, tiny = 1.0e-300; if (x != x || y != y) return x + y; i32 hx = hi(x), ix = hx & 0x7fffffff, hy = hi(y), iy = hy & 0x7fffffff; u32 lx = lo(x), ly = lo(y);
	if ((((u32)hx - 0x3ff00000u) | lx) == 0) return atan(y); int m = ((hy >> 31) & 1) | ((hx >> 30) & 2);
	if ((iy | ly) == 0) switch (m) { case 0: case 1: return y; case 2: return pi + tiny; default: return -pi - tiny; }
	if ((ix | lx) == 0) return hy < 0 ? -po2 - tiny : po2 + tiny;
	if (ix == 0x7ff00000) { if (iy == 0x7ff00000) switch (m) { case 0: return po4 + tiny; case 1: return -po4 - tiny; case 2: return 3.0 * po4 + tiny; default: return -3.0 * po4 - tiny; } switch (m) { case 0: return 0.0; case 1: return -0.0; case 2: return pi + tiny; default: return -pi - tiny; } }
	if (iy == 0x7ff00000) return hy < 0 ? -po2 - tiny : po2 + tiny;
	double z; int k = (iy - ix) >> 20; if (k > 60) { z = po2 + 0.5 * pi_lo; m &= 1; } else if (hx < 0 && k < -60) z = 0.0; else z = atan(abs(y / x));
	switch (m) { case 0: return z; case 1: return -z; case 2: return pi - (z - pi_lo); default: return (z - pi_lo) - pi; }
}
static const double pS0 = 1.66666666666666657415e-01, pS1 = -3.25565818622400915405e-01, pS2 = 2.01212532134862925881e-01, pS3 = -4.00555345006794114027e-02, pS4 = 7.91534994289814532176e-04, pS5 = 3.47933107596021167570e-05, qS1 = -2.40339491173441421878e+00, qS2 = 2.02094576023350569471e+00, qS3 = -6.88283971605453293030e-01, qS4 = 7.70381505559019352791e-02;
static const double pio2_hi = 1.57079632679489655800e+00, pio2_lo = 6.12323399573676603587e-17, pio4_hi = 7.85398163397448278999e-01;
double asin(double x) {
	i32 hx = hi(x), ix = hx & 0x7fffffff; if (ix >= 0x3ff00000) { if (((ix - 0x3ff00000) | lo(x)) == 0) return x * pio2_hi + x * pio2_lo; return (x - x) / (x - x); }
	double t = 0; if (ix < 0x3fe00000) { if (ix < 0x3e400000) return x; t = x * x; double p = t * (pS0 + t * (pS1 + t * (pS2 + t * (pS3 + t * (pS4 + t * pS5))))), q = 1 + t * (qS1 + t * (qS2 + t * (qS3 + t * qS4))), w = p / q; return x + x * w; }
	double w = 1 - abs(x); t = w * 0.5; double p = t * (pS0 + t * (pS1 + t * (pS2 + t * (pS3 + t * (pS4 + t * pS5))))), q = 1 + t * (qS1 + t * (qS2 + t * (qS3 + t * qS4))), s = sqrt(t);
	if (ix >= 0x3FEF3333) { w = p / q; t = pio2_hi - (2.0 * (s + s * w) - pio2_lo); } else { w = cut(s); double c = (t - w * w) / (s + w), r = p / q; p = 2.0 * s * r - (pio2_lo - 2.0 * c); q = pio4_hi - 2.0 * w; t = pio4_hi - (p - q); }
	return hx > 0 ? t : -t;
}
double acos(double x) {
	i32 hx = hi(x), ix = hx & 0x7fffffff; if (ix >= 0x3ff00000) { if (((ix - 0x3ff00000) | lo(x)) == 0) return hx > 0 ? 0.0 : 3.14159265358979311600e+00 + 2.0 * pio2_lo; return (x - x) / (x - x); }
	if (ix < 0x3fe00000) { if (ix <= 0x3c600000) return pio2_hi + pio2_lo; double z = x * x, p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5))))), q = 1 + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4))), r = p / q; return pio2_hi - (x - (pio2_lo - x * r)); }
	if (hx < 0) { double z = (1 + x) * 0.5, p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5))))), q = 1 + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4))), s = sqrt(z), r = p / q, w = r * s - pio2_lo; return 3.14159265358979311600e+00 - 2.0 * (s + w); }
	double z = (1 - x) * 0.5, s = sqrt(z), df = cut(s), c = (z - df * df) / (s + df), p = z * (pS0 + z * (pS1 + z * (pS2 + z * (pS3 + z * (pS4 + z * pS5))))), q = 1 + z * (qS1 + z * (qS2 + z * (qS3 + z * qS4))), r = p / q, w = r * s + c; return 2.0 * (df + w);
}
double exp(double x) {
	const double P1 = 1.66666666666666019037e-01, P2 = -2.77777777770155933842e-03, P3 = 6.61375632143793436117e-05, P4 = -1.65339022054652515390e-06, P5 = 4.13813679705723846039e-08, L = 6.93147180369123816490e-01, l = 1.90821492927058770002e-10, iv = 1.44269504088896338700e+00;
	u32 hx = hi(x); int xsb = (hx >> 31) & 1, k = 0; hx &= 0x7fffffff; double h = 0, w = 0, y, c, t;
	if (hx >= 0x40862E42) { if (hx >= 0x7ff00000) { if (((hx & 0xfffff) | lo(x)) != 0) return x + x; return xsb == 0 ? x : 0.0; } if (x > 7.09782712893383973096e+02) return __builtin_inf(); if (x < -7.45133219101941108420e+02) return 0; }
	if (hx > 0x3fd62e42) { if (hx < 0x3FF0A2B2) { if (x == 1.0) return 2.718281828459045235360; h = x - (xsb ? -L : L); w = xsb ? -l : l; k = 1 - xsb - xsb; } else { k = (int)(iv * x + (xsb ? -0.5 : 0.5)); t = k; h = x - t * L; w = t * l; } x = h - w; }
	else if (hx < 0x3e300000) return 1 + x; else k = 0;
	t = x * x; double two = k >= -1021 ? make((i32)(0x3ff00000u + ((u32)k << 20)), 0) : make((i32)(0x3ff00000u + ((u32)(k + 1000) << 20)), 0); c = x - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))));
	if (k == 0) return 1 - ((x * c) / (c - 2.0) - x); y = 1 - ((w - (x * c) / (2.0 - c)) - h);
	if (k >= -1021) { if (k == 1024) return y * 2.0 * 0x1p1023; return y * two; } return y * two * 9.33263618503218878990e-302;
}
double log(double x) {
	const double L = 6.93147180369123816490e-01, l = 1.90821492927058770002e-10, two54 = 1.80143985094819840000e+16, G1 = 6.666666666666735130e-01, G2 = 3.999999999940941908e-01, G3 = 2.857142874366239149e-01, G4 = 2.222219843214978396e-01, G5 = 1.818357216161805012e-01, G6 = 1.531383769920937332e-01, G7 = 1.479819860511658591e-01;
	i32 hx = hi(x), k = 0; u32 lx = lo(x); if (hx < 0x00100000) { if (((hx & 0x7fffffff) | lx) == 0) return -__builtin_inf(); if (hx < 0) return __builtin_nan(""); k -= 54; x *= two54; hx = hi(x); } if (hx >= 0x7ff00000) return x + x;
	k += (hx >> 20) - 1023; hx &= 0x000fffff; i32 i = (hx + 0x95f64) & 0x100000; x = with_hi(x, hx | (i ^ 0x3ff00000)); k += i >> 20; double f = x - 1.0, dk = k, R;
	if ((0x000fffff & (2 + hx)) < 3) { if (f == 0) { if (k == 0) return 0; return dk * L + dk * l; } R = f * f * (0.5 - 0.33333333333333333 * f); if (k == 0) return f - R; return dk * L - ((R - dk * l) - f); }
	double s = f / (2.0 + f), z = s * s, w = z * z; i = hx - 0x6147a; i32 j = 0x6b851 - hx; double t1 = w * (G2 + w * (G4 + w * G6)), t2 = z * (G1 + w * (G3 + w * (G5 + w * G7))); i |= j; R = t2 + t1;
	if (i > 0) { double h = 0.5 * f * f; if (k == 0) return f - (h - s * (h + R)); return dk * L - ((h - (s * (h + R) + dk * l)) - f); } if (k == 0) return f - s * (f - R); return dk * L - ((s * (f - R) - dk * l) - f);
}
}
