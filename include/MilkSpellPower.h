#pragma once

#include <algorithm>
#include <cmath>
#include <limits>

namespace MME::Combat
{
    // Add points for each character level after the first, then apply the Maid bonus.
    inline float SpellPower(int level, int maid, float baseValue, int perLevel, int perMaid) noexcept
    {
        if (!std::isfinite(baseValue) || baseValue <= 0.f) return 0.f;

        // Convert before multiplying so even a large level never overflows an integer.
        const double gained = static_cast<double>((std::max)(1, level) - 1);
        const double ranks = static_cast<double>((std::max)(0, maid));
        const double points = baseValue + gained * std::clamp(perLevel, 0, 200) / 100.0;
        const double power = points * (1.0 + ranks * std::clamp(perMaid, 0, 200) / 1000.0);
        return power <= (std::numeric_limits<float>::max)() ? static_cast<float>(power) : 0.f;
    }
}
