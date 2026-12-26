// z of the waterline in the land frame. The same curve as shore() in src/land_shape.py.
float shore_z(float x){ float w = smoothstep(-1050.0, -1900.0, x), e = max(-x - 2350.0, 0.0), k = smoothstep(1650.0, 2350.0, x), f = max(x - 3000.0, 0.0), b = 16.0 * sin(x * 0.0061 + 0.8) + 9.0 * sin(x * 0.0147 + 2.0) + 4.0 * sin(x * 0.041);
	return 420.0 + b * (1.0 - 0.6 * w) - 640.0 * w + e * e * 0.0009 + e * 0.55 - 400.0 * k + f * f * 0.0009 + f * 0.3; }
float headland(float x){ return smoothstep(-1250.0, -1750.0, x); }
