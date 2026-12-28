#pragma once
#include <cmath>
#include <cstdint>

namespace RE { class Actor; }

namespace MME::Cover
{
    struct Window
    {
        std::uint32_t target{};
        float last{};
        float next{};
        unsigned attempts{};

        // Two callers can report the same miss. Count a later sample, then
        // give combat AI time to move. Stop nudging a permanently blocked NPC.
        bool Confirm(std::uint32_t enemy, float now)
        {
            if (!enemy || !std::isfinite(now) || now < 0.f) return false;
            if (target != enemy || now < last || now - last > 8.f) {
                *this = {enemy, now, now + .25f, 0};
                return false;
            }
            last = now;
            if (attempts >= 2 || now < next) return false;
            next = now + 4.f;
            ++attempts;
            return true;
        }
    };

    bool Blocked(RE::Actor* caster, RE::Actor* target, float now, bool trace);
    void Clear(RE::Actor* caster);
    void Reset();
}
