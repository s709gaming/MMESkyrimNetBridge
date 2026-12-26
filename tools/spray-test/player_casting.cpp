// Run with the MSVC developer shell. No game, SKSE or save is required.
#include "../../include/PlayerCasting.h"
#include <cassert>
#include <cmath>
#include <limits>

int main()
{
    using namespace MME::Spray;
    HandMeter meter;
    const auto check = [&](std::uint32_t now, float left, float right) {
        const auto due = meter.Take(now);
        assert(std::abs(due[0]-left) < .00001f && std::abs(due[1]-right) < .00001f);
    };

    // A second hand starts midway through the first tick.
    meter.Update(1000,1);
    meter.Update(1100,3);
    check(1200,.2f,.1f);
    check(1200,0,0);
    // Releasing the first hand still bills its last partial interval.
    meter.Update(1250,2);
    meter.Update(1280,2);
    check(1400,.05f,.2f);
    meter.Update(1430,0);
    check(1790,0,.03f);
    check(36000,0,0);

    // Joining and stopping within one VM tick, with no intervening drain.
    meter.Update(40000,2);
    meter.Update(40020,1);
    meter.Update(40080,3);
    meter.Update(40150,0);
    check(40200,.13f,.09f);

    meter.Update(41000,3);
    meter.Update(41100,3);
    meter.Discard(1);
    check(41200,0,.2f);
    meter.Discard(3);
    check(42000,0,0);

    // Both hands pay a full five-second interval, including across timer wrap.
    meter.Update(std::numeric_limits<std::uint32_t>::max()-2499,3);
    check(2500,5,5);
    meter = {};
    check(0,0,0);

    BlastHistory shots;
    assert(!shots.Accept(0));
    assert(shots.Accept(73));
    assert(!shots.Accept(73));
    assert(shots.Accept(74));
    assert(!shots.Accept(73));
    for (std::uint32_t handle = 80; handle < 800; ++handle)
        assert(shots.Accept(handle) && !shots.Accept(handle));
    shots = {};
    assert(shots.Accept(799));  // Loading a save starts a new set of handles.
}
