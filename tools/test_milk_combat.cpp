#include "../include/MilkCombat.h"
#include <iostream>
#include <limits>
#include <stdexcept>

int main()
{
    using namespace MME::Combat;
    const auto check = [](bool ok, const char* name) {
        if (!ok) throw std::runtime_error(name);
    };
    for (int limit = 1; limit <= 20; ++limit) {
        for (int used = 0; used <= 24; ++used) {
            for (int units = 0; units <= 24; ++units) {
                const int ammo = std::clamp(limit - used, 0, 6);
                const int milk = std::min(units, 6);
                const int expected[] = {std::min(ammo, milk), std::max(ammo, milk), ammo, milk, 6};
                for (int mode = 0; mode < 5; ++mode) {
                    check(Allow(mode, limit, used, .5f * units, .5f, true) == expected[mode], "milk budget");
                    check(Allow(mode, limit, used, .125f * units, .125f, true) == expected[mode], "discounted cost");
                    check(Allow(mode, limit, used, 0.f, .5f, false) == (mode < 3 ? ammo : 6), "disabled budget");
                }
            }
        }
    }
    check(Allow(3, 6, 6, 0.f, 0.f, true) == 6, "free shots");
    check(Allow(3, 6, 6, 1.499999f, .5f, true) == 3, "fractional rounding");
    check(Allow(3, 6, 6, 1.499f, .5f, true) == 2, "partial cost is insufficient");
    check(Allow(3, 6, 0, -1.f, .5f, true) == 0, "exhausted budget");
    check(Allow(2, 24, 19, 0.f, .5f, true) == 1, "upper ammo limit");
    check(Allow(5, 6, 0, 2.f, .5f, true) == 0, "unknown mode");
    check(Allow(1, 6, 0, std::numeric_limits<float>::quiet_NaN(), .5f, true) == 0, "invalid budget");
    check(Allow(1, 6, 0, 2.f, -.5f, true) == 0, "negative cost");

    check(Cadence{}.interval == .5f, "default interval");
    check(Cadence{0.f}.interval == .5f && Cadence{2.25f}.interval == .5f, "invalid interval");
    check(Cadence{std::numeric_limits<float>::quiet_NaN()}.interval == .5f, "invalid timing input");
    check(Cadence{.37f}.interval == .25f && Cadence{1.88f}.interval == 2.f, "quarter-second steps");

    for (int step = 1; step <= 8; ++step) {
        const float interval = step * .25f;
        Cadence normal{interval};
        for (int i = 0; i < 6; ++i) {
            const float now = 420.f + i * interval;
            check(normal.Due(now), "jet ready");
            normal.Fired(now);
            check(!normal.Due(now + interval - .001f), "no early shot");
        }
        check(normal.fired == 6 && normal.next == 420.f + 6.f * interval, "normal burst");

        Cadence sustained{interval};
        float due = 30.f;
        for (int i = 0; i < 200; ++i) {
            check(sustained.Due(due), "silly volley ready");
            const float actual = due + (i % 2 ? .016f : 0.f);
            sustained.Fired(actual);
            due = actual + interval;
            check(!sustained.Due(due - .001f), "full gap after frame jitter");
        }
        const float resumed = due + 5.f;
        sustained.Fired(resumed);
        check(sustained.fired == 201 && !sustained.Due(resumed + interval - .001f) &&
            sustained.Due(resumed + interval), "no catch-up volley after a stall");
    }
    std::cout << "Milk combat budgets and cadence passed\n";
}
