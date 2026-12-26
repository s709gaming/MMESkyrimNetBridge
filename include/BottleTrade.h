#pragma once

#include <cstdint>
#include <limits>
#include <vector>

namespace MME::BottleTrade
{
    // Input is MME's ordinary CalculateBaseTrade value per stack. Apply both
    // premiums to the same base and keep fractional gold until the final payout.
    inline std::vector<std::int32_t> Totals(const std::vector<std::int32_t>& bases,
        const std::vector<std::int32_t>& bonuses, std::int32_t priceMod, std::int32_t multiplier)
    {
        if (bases.empty() || bases.size() != bonuses.size() || priceMod < 1 || multiplier < 1) return {};
        constexpr std::int64_t limit = (std::numeric_limits<std::int32_t>::max)();
        std::int64_t hundredths = 0;
        for (std::size_t i = 0; i < bases.size(); ++i) {
            if (bases[i] < 0 || bonuses[i] < 0 || bonuses[i] > 200) return {};
            const std::int64_t factor = 2LL * priceMod * (100 + bonuses[i]);
            if (bases[i] > (limit * 100 - hundredths) / factor) return {};
            hundredths += bases[i] * factor;
        }
        if (hundredths > limit * 2000 / multiplier) return {};
        return { static_cast<std::int32_t>(hundredths / 100),
            static_cast<std::int32_t>(hundredths * multiplier / 2000) };
    }
}
