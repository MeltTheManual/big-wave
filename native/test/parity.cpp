// Plays the recorded keys of jsrun.mjs with the C++ core and compares each frame and each event with the JavaScript game.   surftest parity <folder> [names]
#include "tests.h"
#include <cstdio>
#include <string>
#include <windows.h>
using namespace surf;
static std::string text(const Event &e, int frame) {
	std::string s = std::to_string(frame) + " " + e.type; char b[96]; for (auto &p : e.data) { const Val &v = p.second; if (!strcmp(e.type, "trick") && !strcmp(p.first, "dir")) continue; s += std::string(" ") + p.first + "="; auto num = [&](double x) { snprintf(b, sizeof b, "%.6f", __builtin_nextafter(x, x < 0 ? -1e300 : 1e300)); s += b; };
		switch (v.kind) { case Val::STR: s += v.s; break; case Val::FLAG: s += v.n != 0 ? "true" : "false"; break; case Val::VEC: num(v.v.x); s += ";"; num(v.v.y); s += ";"; num(v.v.z); break; case Val::LIST: for (size_t i = 0; i < v.list.size(); i++) s += (i ? "+" : "") + v.list[i]; break; default: num(v.n); } } return s;
}
static bool same_file(const std::string &dir, const char *n, const std::vector<float> &a) { FILE *f = fopen((dir + "/" + n + ".f32").c_str(), "rb"); if (!f) { printf("no file %s\n", n); return false; } std::vector<float> b(a.size()); size_t k = fread(b.data(), 4, b.size(), f); fclose(f); size_t bad = 0; double w = 0; for (size_t i = 0; i < k; i++) if (a[i] != b[i]) { bad++; w = std::max(w, (double)fabs(a[i] - b[i])); } printf("%s table %-3s %zu numbers, %zu different, worst %.2g\n", bad ? "note" : "ok  ", n, k, bad, w); return w < 1e-6; }
int parity(const std::string &dir, const std::string &only) {
	if (HMODULE m = LoadLibraryA("ucrtbase.dll")) if (auto p = (double (*)(double, double))(void *)GetProcAddress(m, "pow")) js::pow_ = p;        // V8 takes pow from the Microsoft library
	int bad = 0; if (only.empty()) { bad += !same_file(dir, "T0", tables().T0); bad += !same_file(dir, "T1", tables().T1); bad += !same_file(dir, "h0", spectrum().h0); bad += !same_file(dir, "kw", spectrum().kw); }
	WIN32_FIND_DATAA fd; HANDLE h = FindFirstFileA((dir + "/*.bin").c_str(), &fd); std::vector<std::string> names; if (h != INVALID_HANDLE_VALUE) do { std::string n = fd.cFileName; n.resize(n.size() - 4); if (only.empty() || ("," + only + ",").find("," + n + ",") != std::string::npos) names.push_back(n); } while (FindNextFileA(h, &fd));
	std::vector<std::string> out(names.size()); std::vector<int> fail(names.size()); parallel(names.size(), [&](int q) {
		FILE *f = fopen((dir + "/" + names[q] + ".bin").c_str(), "rb"); int hd[6]; fread(hd, 4, 6, f); int rows = hd[0], w = hd[1]; std::vector<int> K(rows); std::vector<double> D((size_t)rows * w); fread(K.data(), 4, rows, f); fread(D.data(), 8, D.size(), f); fclose(f);
		std::vector<std::string> E; { FILE *t = fopen((dir + "/" + names[q] + ".txt").c_str(), "r"); char b[2048]; while (fgets(b, sizeof b, t)) { std::string s = b; while (!s.empty() && (s.back() == '\n' || s.back() == '\r')) s.pop_back(); if (!s.empty()) E.push_back(s); } fclose(t); }
		Game G(hd[2], true, hd[3], (State)hd[4]); double S[STATE_SIZE]; size_t ev = 0, seen = 0; int badEv = 0, firstEv = -1, firstD = -1, firstK = 0, modes = 0, exact = 0; double pos = 0, cam = 0, any = 0, firstV = 0; std::string evText;
		for (int i = 0; i < rows; i++) {
			G.step(1.0 / 60, K[i]); fill_state(G, S); const double *R = &D[(size_t)i * w]; bool eq = true; for (int k = 0; k < w; k++) { double e = fabs(S[k] - R[k]); if (S[k] != R[k]) eq = false; if (!(e <= 1e-6 * (1 + fabs(R[k]))) && firstD < 0) { firstD = i; firstK = k; firstV = S[k]; } if (e > any) any = e; } exact += eq; modes += S[1] != R[1]; for (int k = 2; k < 5; k++) { pos = std::max(pos, fabs(S[k] - R[k])); } for (int k = 58; k < 61; k++) cam = std::max(cam, fabs(S[k] - R[k]));
			for (; seen < G.events.size(); seen++) { std::string a = text(G.events[seen], std::max(1, G.events[seen].frame)), b = ev < E.size() ? E[ev] : "-"; ev++; if (a != b) { std::string x = a.substr(0, a.find(' ', a.find(' ') + 1)), y = b.substr(0, b.find(' ', b.find(' ') + 1)); bool only_digits = x == y; if (!only_digits) { badEv++; if (firstEv < 0) { firstEv = i; evText = a + "\n      js: " + b; } } } }
		}
		if (E.size() != ev) badEv++; bool ok = !badEv && !modes && pos < 1e-3 && cam < 1e-3; fail[q] = !ok; char b[1200]; snprintf(b, sizeof b, "%s %-11s %5.1f s | board %.1e m, camera %.1e m, any number %.1e, frames equal in every bit %5.1f %% | mode different in %d frames, events %zu, different %d", ok ? "ok  " : "FAIL", names[q].c_str(), rows / 60.0, pos, cam, any, 100.0 * exact / rows, modes, E.size(), badEv); out[q] = b; if (firstD >= 0) { snprintf(b, sizeof b, "\n      first number off by 1e-6: frame %d, column %d: %.9g, js %.9g", firstD, firstK, firstV, D[(size_t)firstD * w + firstK]); out[q] += b; } if (firstEv >= 0) out[q] += "\n      " + evText;
	});
	for (size_t i = 0; i < names.size(); i++) { puts(out[i].c_str()); bad += fail[i]; } return bad;
}
