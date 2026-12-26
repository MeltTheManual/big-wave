#include "../src/jsmath.h"
#include <cstdio>
#include <vector>
int main(int c, char **v) { FILE *f = fopen(v[1], "rb"); std::vector<double> d(13 * 200000 * 3); fread(d.data(), 8, d.size(), f); const char *N[] = { "sin", "cos", "tan", "atan", "atan2", "asin", "acos", "exp", "log", "pow", "powi", "hypot", "round" }; size_t o = 0;
	for (int k = 0; k < 13; k++) { int bad = 0, bad2 = 0; double w = 0; for (int i = 0; i < 200000; i++) { double x = d[o++], y = d[o++], z = d[o++], r = 0, q = 0; switch (k) { case 0: r = js::sin(x); q = ::sin(x); break; case 1: r = js::cos(x); q = ::cos(x); break; case 2: r = js::tan(x); q = ::tan(x); break; case 3: r = js::atan(x); q = ::atan(x); break; case 4: r = js::atan2(x, y); q = ::atan2(x, y); break; case 5: r = js::asin(x); q = ::asin(x); break; case 6: r = js::acos(x); q = ::acos(x); break; case 7: r = js::exp(x); q = ::exp(x); break; case 8: r = js::log(x); q = ::log(x); break; case 9: case 10: r = js::pow(x, y); q = ::pow(x, y); break; case 11: r = js::hypot(x, y); q = ::hypot(x, y); break; case 12: r = js::round(x); q = r; }
			if (memcmp(&r, &z, 8)) { bad++; double e = fabs(r - z) / (fabs(z) + 1e-300); if (e > w) w = e; } if (q != z) bad2++; }
		printf("%-6s different %d of 200000 (worst %.2g), system library different %d\n", N[k], bad, w, bad2); } }
