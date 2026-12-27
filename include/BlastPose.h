#pragma once
#include <algorithm>

namespace MME::Spray
{
    struct BoltPose { float tip, scale; };

    // The Blender mesh points along +Y with its tip at zero. Grow the
    // trail out of the muzzle and let it collapse at the first obstacle.
    inline BoltPose BlastPose(float seconds, float distance, float speed = 2500.f)
    {
        constexpr float length = 446.48f;
        if (!(distance > 0.f && seconds >= 0.f)) return {};
        const float travel = speed * seconds;
        const float tip = (std::min)(distance,travel + 80.f);
        const float tail = (std::max)(0.f,travel + 80.f - length);
        return {tip,(std::max)(0.f,(tip - tail) / length)};
    }
}
