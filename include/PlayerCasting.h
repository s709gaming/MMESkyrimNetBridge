#pragma once
#include <array>
#include <cstdint>

namespace MME::Spray
{
    // The old mask owns the interval up to a hand change, including release.
    struct HandMeter
    {
        using Seconds = std::array<float,2>;
        Seconds due{};
        std::uint32_t last{};
        int active{};

        void Update(std::uint32_t now, int hands)
        {
            const auto elapsed = static_cast<float>(now - last) * .001f;
            if (active & 1) due[0] += elapsed;
            if (active & 2) due[1] += elapsed;
            last = now;
            active = hands;
        }

        Seconds Take(std::uint32_t now)
        {
            Update(now,active);
            const auto seconds = due;
            due = {};
            return seconds;
        }

        void Discard(int mask)
        {
            active &= ~mask;
            if (mask & 1) due[0] = 0.f;
            if (mask & 2) due[1] = 0.f;
        }
    };

    // One release can be reported more than once. A second projectile is a
    // new shot even on the same frame, including a second shot from one hand.
    struct BlastHistory
    {
        std::array<std::uint32_t,32> recent{};
        unsigned cursor{};

        bool Accept(std::uint32_t handle)
        {
            if (!handle) return false;
            for (auto previous : recent)
                if (previous == handle) return false;
            recent[cursor++ % recent.size()] = handle;
            return true;
        }
    };
}
