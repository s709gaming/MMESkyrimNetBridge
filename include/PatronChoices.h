#pragma once
#include <algorithm>
#include <array>

namespace MME::Patrons {
    using Weights = std::array<int, 3>;

    // Preserve disabled outcomes and the ratio between the two untouched sliders.
    constexpr Weights balance(Weights w, int edited, int value) {
        if (edited < 0 || edited > 2) return w;
        const int a = (edited + 1) % 3, b = (edited + 2) % 3;
        const int total = w[a] + w[b];
        const int left = total ? 100 - std::clamp(value, 0, 100) : 0;
        w[edited] = 100 - left;
        const bool both = w[a] && w[b];
        w[a] = total ? (left * w[a] + total / 2) / total : 0;
        if (both && left >= 2) w[a] = std::clamp(w[a], 1, left - 1);
        w[b] = left - w[a];
        return w;
    }

    constexpr int choose(Weights w, int enabled, int draw) {
        for (int i = 0; i < 3; ++i)
            if ((enabled & (1 << i)) && (draw -= w[i]) < 0) return i + 1;
        return 0;
    }
}
