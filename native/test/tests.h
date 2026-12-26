#pragma once
#include "../src/state.h"
#include <atomic>
#include <string>
#include <thread>
#include <vector>
extern int THREADS;
template <class F> void parallel(int n, F f) { std::atomic<int> k{ 0 }; std::vector<std::thread> T; for (int i = 0; i < THREADS; i++) T.emplace_back([&] { for (int j; (j = k++) < n;) f(j); }); for (auto &t : T) t.join(); }
extern bool EXACT;
int still(int hz); int letgo(int hz); int ride(int hz); int jumps(int hz, int seeds, double secs); int trace(const char *what, double seedw, double from, double to); int findfall(); int smooth(int hz); int carve(int hz); int bots(int hz); int cross(int hz); int falls(int hz); int judge(int hz); int view(int hz); int action(int hz); int control(int hz); int story(int hz); int small_points(int hz); int deep(int hz);
int parity(const std::string &dir, const std::string &only);
