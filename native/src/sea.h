// The living surface of the sea: wind waves of every length from about 100 m down to 9 cm, each with its real speed. This file makes the wave spectrum for the FFT of the ocean module and gives exact heights on the CPU.
#pragma once
#include "vec.h"
#include <vector>
namespace surf {
constexpr int SEA_N = 256; constexpr double SEA_L[3] = { 173, 41.7, 10.3 }, SEA_LOOP = 240, CHOPPY = 1.15;   // points per side, size of the three tiles in m, all waves repeat after 240 s, how sharp the crests are
struct Spectrum { std::vector<float> h0, kw; struct W { double a, kx, kz, w, re, im, k; }; std::vector<W> list; };
const Spectrum &spectrum();
/// Heights on the CPU: the strongest waves of the same spectrum, enough for a board of 1.8 m.
struct Sea {
	int n = 0; double time = 0; std::vector<double> kx, kz, w, a, b, ik, ph; explicit Sea(int count = 420);
	void at(double t);
	V3 disp(double x, double z) const;                                 // displacement of the rest point
	double height(double x, double z) const;                           // height above the smooth water at place (x, z)
};
}
