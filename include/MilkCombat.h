#pragma once

#include <algorithm>
#include <cmath>
#include <vector>

namespace RE { class Actor; }

namespace MME::Combat
{
    // Admission only. Papyrus persists actual consumption, including discounts.
    inline int Allow(int mode, int limit, int used, float remaining, float cost, bool budgetEnabled)
    {
        if (mode < 0 || mode > 4 || !std::isfinite(remaining) || !std::isfinite(cost) || cost < 0.f) return 0;
        if (mode == 4) return 6;
        const int ammo = std::clamp(std::clamp(limit, 0, 20) - (std::max)(0, used), 0, 6);
        if (mode == 2 || !budgetEnabled) return mode == 3 ? 6 : ammo;
        // MME stores fractional units. Allow rounding at an exact boundary.
        int covered = 0;
        while (covered < 6 && cost * static_cast<float>(covered + 1) <= (std::max)(0.f, remaining) + .00001f)
            ++covered;
        if (mode == 3) return covered;
        return mode == 1 ? (std::max)(ammo, covered) : (std::min)(ammo, covered);
    }

    struct Cadence
    {
        static constexpr float defaultInterval = .5f;
        explicit Cadence(float seconds = defaultInterval) :
            interval(seconds >= .25f && seconds <= 2.f ? std::round(seconds * 4.f) * .25f : defaultInterval)
        {}

        float interval;
        float next{};
        int fired{};

        bool Due(float now) const { return now >= next; }

        void Fired(float now)
        {
            // A late frame or pose recovery must still leave a full gap.
            next = now + interval;
            ++fired;
        }
    };

    int Ready(RE::Actor* caster, RE::Actor* target, bool held, bool checkPose, bool trace);
    bool NeedsAid(RE::Actor* player, RE::Actor* caster, std::vector<RE::Actor*> room, float threshold);
    int Start(RE::Actor* caster, RE::Actor* enemy, int maxShots, float damage, bool silly, bool trace, float sprayReach,
        bool pressure, float interval = Cadence::defaultInterval);
    // Pending is -1. Completion or cancellation returns the number launched once.
    int Result(int id, bool cancel);
    bool Active();
    void Tick(float now);
    void Impact(int ticket, RE::Actor* recipient);
    void Reset();
}
