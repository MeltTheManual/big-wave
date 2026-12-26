#include "vec.h"
namespace surf {
double wrap_angle(double a) { a = __builtin_fmod(a + PI, TAU); if (a < 0) a += TAU; return a - PI; }
Q4 qnorm(Q4 q) { double l = js::hypot(q.x, q.y, q.z, q.w); if (!(l != 0) || l != l) l = 1; return { q.x / l, q.y / l, q.z / l, q.w / l }; }
Q4 qslerp(Q4 a, Q4 b, double t) {
	double d = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w, s = 1; if (d < 0) { d = -d; s = -1; }
	if (d > 0.9995) return qnorm({ lerp(a.x, b.x * s, t), lerp(a.y, b.y * s, t), lerp(a.z, b.z * s, t), lerp(a.w, b.w * s, t) });
	double th = js::acos(d), k = 1 / js::sin(th), u = js::sin((1 - t) * th) * k, v = js::sin(t * th) * k * s; return { a.x * u + b.x * v, a.y * u + b.y * v, a.z * u + b.z * v, a.w * u + b.w * v };
}
Q4 qbasis(V3 x, V3 y, V3 z) {
	double m00 = x.x, m10 = x.y, m20 = x.z, m01 = y.x, m11 = y.y, m21 = y.z, m02 = z.x, m12 = z.y, m22 = z.z, t = m00 + m11 + m22;
	if (t > 0) { double s = js::sqrt(t + 1) * 2; return { (m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, s / 4 }; }
	if (m00 > m11 && m00 > m22) { double s = js::sqrt(1 + m00 - m11 - m22) * 2; return { s / 4, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s }; }
	if (m11 > m22) { double s = js::sqrt(1 + m11 - m00 - m22) * 2; return { (m01 + m10) / s, s / 4, (m12 + m21) / s, (m02 - m20) / s }; }
	double s = js::sqrt(1 + m22 - m00 - m11) * 2; return { (m02 + m20) / s, (m12 + m21) / s, s / 4, (m10 - m01) / s };
}
}
