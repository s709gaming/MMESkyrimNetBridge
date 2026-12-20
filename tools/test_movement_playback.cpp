#include "../include/MovementPlaybackPolicy.h"
#include "../include/ShoutTargeting.h"
#include <cassert>
#include <iostream>
using namespace MME::MovementPlayback;
int main()
{
    assert(Expiry(8, false) == 8); // NPCs and disabled landings
    assert(Expiry(8, true) > 10 && Expiry(8, true) <= 16);
    assert(!WantsSound(true, true, true, true, 10, 9, 8)); // no stale loops
    Landing jump;
    assert(!jump.Update(true, 120, .05)); // loading a save in midair
    assert(!jump.Update(false, 0, .25));
    assert(!jump.Update(true, 50, .30));
    assert(!jump.Update(true, 20, .45));
    assert(jump.Update(false, 0, .50)); // stationary jump
    assert(!jump.Update(false, 0, .51)); // second foot
    assert(!jump.Update(true, -1, .55));
    assert(!jump.Update(false, -16, .7)); // stair
    assert(!jump.Update(true, -18, .8));
    assert(jump.Update(false, -90, 1.1)); // fall
    assert(!jump.Update(true, 10, 1.2));
    assert(!jump.Update(false, -90, 2.0)); // paused
    assert(!jump.Update(true, 10, 2.1));
    jump = {};
    assert(!jump.Update(false, -90, 2.3)); // menu, swim or eligibility reset
    using MME::ShoutTargeting::InsideCone;
    assert(InsideCone(0, 100, 0, 15));
    assert(!InsideCone(0, -100, 0, 15));
    assert(!InsideCone(100, 0, 0, 15));
    assert(InsideCone(100, 0, 1.57079632679F, 15));
    assert(InsideCone(25.8819F, 96.5926F, 0, 15));
    assert(!InsideCone(30, 96, 0, 15));
    assert(!InsideCone(NAN, 100, 0, 15));
    assert(!HasMotion(0, 0, .05));
    assert(!HasMotion(.001F, 0, .05));
    assert(HasMotion(.1F, 0, .05)); // slow sneak
    assert(HasMotion(0, -20, .05)); // backwards/strafe
    assert(!HasMotion(10000, 0, .05)); // teleport
    assert(!HasMotion(10, 0, 0));
    assert(!HasMotion(10, 0, 1)); // stale sampling baseline
    assert(!HasMotion(NAN, 0, .05));
    MotionSample motion;
    assert(!motion.Update(0, 0, 1.0, false));
    assert(motion.Update(4, 0, 1.05, true));
    assert(motion.Update(4, 0, 1.05, false)); // poll immediately after the footstep
    assert(!motion.Update(4, 0, 1.10, false)); // actually stopped
    assert(motion.Update(4, 3, 1.15, false));
    assert(motion.Update(4, 3, 1.15, true)); // footstep after the poll
    assert(!motion.Update(4, 3, 1.20, false));
    assert(WantsSound(true, true, true, true, 10, 0, 11));
    assert(!WantsSound(true, true, true, false, 10, 10, 11)); // stale direction bits
    assert(!WantsSound(true, true, false, true, 10, 10, 11)); // externally pushed actor
    assert(!WantsSound(false, true, true, true, 10, 10, 11)); // lifecycle cleanup
    assert(!WantsSound(true, true, true, true, 11, 11, 11)); // lost Papyrus renewal
    assert(WantsSound(true, false, false, false, 10.8, 10, 11)); // event-only hold
    assert(!WantsSound(true, false, true, true, 10.86, 10, 11)); // missed stop expires
    assert(!WantsSound(true, false, true, true, 10, -1e20, 11)); // no step, no start
    assert(WantsSound(true, false, false, false, 10.9, 10.5, 11)); // renewed step
    for (int base : {0, 2}) {
        for (bool run : {false, true}) {
            for (bool sprint : {false, true}) {
                assert(Route(base, run, sprint, true) == base);
                const int expected = sprint ? base + 1 : (run ? (base == 0 ? 4 : 5) : base);
                assert(Route(base, run, sprint, false) == expected);
                assert(expected >= 0 && expected < 6);
            }
        }
    }
    assert(Route(6, false, false, false) == 6);
    assert(Route(6, true, false, false) == 7);
    assert(Route(6, true, true, false) == 8);
    assert(Route(6, true, true, true) == 6);
    for (int base : {0, 2, 6}) {
        const auto run = Route(base, true, false, false);
        const auto sprint = Route(base, true, true, false);
        assert(CheckWalk(base, run, base, false));
        assert(!CheckWalk(base, run, sprint, false));
        assert(!CheckWalk(base, run, base, true));
        assert(!CheckWalk(base, base, run, false));
        assert(!CheckWalk(base, -1, base, false));
    }
    std::cout << "PASS: native movement lifecycle and all 16 pace/family combinations\n";
}
