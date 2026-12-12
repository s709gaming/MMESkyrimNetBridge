#include "../include/ArmorEventGate.h"
#include <atomic>
#include <cassert>
#include <thread>

int main()
{
    MME::ArmorEventGate gate;
    constexpr auto draugr = 0xFF000879u;
    constexpr auto helmet = 0x00012E4Du;
    constexpr auto actor = 0x00000014u;

    // All live outfits work, even if the wearer isn't a Milk Maid.
    for (int i = 0; i < 100; ++i) {
        assert(gate.Allow(draugr, helmet, true, false));
        assert(gate.Allow(draugr, helmet, false, false));
    }
    assert(!gate.Allow(0, helmet, true, false));
    assert(!gate.Allow(actor, 0, true, false));

    // Events may arrive on different engine threads. A single removal wins.
    std::atomic_int removals = 0;
    std::thread senders[8];
    for (auto& sender : senders) {
        sender = std::thread([&] {
            for (int i = 0; i < 1000; ++i) {
                assert(!gate.Allow(draugr, helmet, true, true));
                if (gate.Allow(draugr, helmet, false, true)) {
                    ++removals;
                }
            }
        });
    }
    for (auto& sender : senders) sender.join();
    assert(removals == 1);
    assert(gate.Allow(actor, helmet, true, false));
    assert(!gate.Allow(draugr, helmet, false, true));
    assert(gate.Allow(draugr, helmet + 1, false, true));
    assert(gate.Allow(actor, helmet, false, true));

    // Resurrection clears only that actor's history. Loading clears everything.
    assert(gate.Allow(draugr, helmet, true, false));
    assert(gate.Allow(draugr, helmet, false, true));
    assert(gate.Allow(draugr, helmet + 1, false, true));
    assert(!gate.Allow(actor, helmet, false, true));
    gate.Reset();
    assert(gate.Allow(actor, helmet, false, true));

    // Many different bodies must not exhaust the cache.
    gate.Reset();
    for (unsigned i = 1; i <= 4096; ++i) {
        assert(gate.Allow(i, helmet, false, true));
        assert(!gate.Allow(i, helmet, false, true));
        assert(!gate.Allow(i, helmet, true, true));
    }
}
