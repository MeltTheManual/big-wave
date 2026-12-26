// The state of one displayed frame as a flat list of numbers. sim.gd reads it through SurfCore.state(); the parity test compares it with the JavaScript game. Keep the three in step.
#pragma once
#include "game.h"
namespace surf {
constexpr int STATE_SIZE = 178;
void fill_state(const Game &G, double *d);
}
