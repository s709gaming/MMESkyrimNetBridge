#pragma once
#include <cmath>

namespace MME::Spray
{
    inline int PoseState(float left, float right, float scale, float separation)
    {
        if (left < 0.f || right < 0.f) return -1;
        // A skeleton can appear for a frame with all nodes at its origin.
        if (!(scale > 0.f && std::isfinite(scale) && separation > 0.f)) return 0;
        const float reach = 9.f * scale;
        return left <= reach && right <= reach ? 1 : 0;
    }

    // Skip the skeleton lookup on dry ground. Skyrim uses a low sentinel for dry cells.
    template <class Torso>
    bool AboveWater(float surface, float feet, Torso torso)
    {
        return surface <= feet || surface < torso();
    }
}
