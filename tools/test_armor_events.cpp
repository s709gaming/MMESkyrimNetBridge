#include "../include/ArmorEventGate.h"
#include <atomic>
#include <cassert>
#include <thread>

struct TestArmor
{
    const int* keyword{};
    bool HasKeyword(const int* key) const
    {
        assert(key);
        return key == keyword;
    }
};

int main()
{
    MME::ArmorEventGate gate;
    constexpr auto draugr = 0xFF000879u;
    constexpr auto helmet = 0x00012E4Du;
    constexpr auto actor = 0x00000014u;

    const int normal = 0x68F5, aroused = 0x68F6, unrelated = 0x68F4;
    const TestArmor plain{}, gear{ &unrelated }, skin{ &normal }, swap{ &aroused };
    MME::CreatureArmorKeywords<int> skins;
    assert(!skins.Matches(draugr, &skin));
    assert(!skins.Matches(draugr, &swap));
    skins.normal = &normal;
    assert(skins.Matches(draugr, &skin));
    assert(!skins.Matches(draugr, &swap));
    skins = { nullptr, &aroused };
    assert(!skins.Matches(draugr, &skin));
    assert(skins.Matches(draugr, &swap));
    skins.normal = &normal;
    assert(!skins.Matches(draugr, &gear));
    assert(!skins.Matches(draugr, &plain));
    assert(!skins.Matches(actor, &skin));
    assert(!skins.Matches(actor, &swap));

    // Reproduce the reported draugr switching between both MNC appearances.
    for (int i = 0; i < 10000; ++i) {
        const auto* item = i % 2 ? &skin : &swap;
        const auto form = i % 2 ? 0x0800CF0Au : 0x08002302u;
        for (bool equip : { false, true }) {
            const bool sent = !skins.Matches(0x000A5D5D, item) && gate.Allow(0x000A5D5D, form, equip, false);
            assert(!sent);
        }
    }

    // Other live outfits work, even if the wearer isn't a Milk Maid.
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
