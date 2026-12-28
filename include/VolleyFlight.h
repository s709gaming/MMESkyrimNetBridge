#pragma once

#include "BlastPose.h"
#include <cmath>

namespace MME::Spray
{
    constexpr float VolleyReach = 6400.f;

    // Solve |offset + velocity * t| = speed * t. Don't extrapolate a
    // dragon's current turn across a long, deliberately slowed flight.
    inline float LeadTime(float distanceSq, float dot, float velocitySq, float speed)
    {
        const float discriminant = dot * dot + (speed * speed - velocitySq) * distanceSq;
        if (!(distanceSq > 0 && discriminant >= 0 && velocitySq > 1.f && velocitySq < 4000.f * 4000.f)) return 0.f;
        const float divisor = std::sqrt(discriminant) - dot;
        if (!(divisor > 0.f)) return 0.f;
        const float seconds = distanceSq / divisor;
        return seconds <= 1.5f && seconds * speed <= VolleyReach ? seconds : 0.f;
    }

    // A short hit can take a single frame. Hold its trail, never its damage.
    inline BoltPose VolleyTrail(float travel, float age, float impactAge)
    {
        float fraction = 1.f;
        if (impactAge >= 0.f) {
            const float end = (std::max)(.4f, impactAge + .08f);
            fraction = std::clamp((end - age) / .08f, 0.f, 1.f);
        }
        return {travel, (std::min)(1.f, travel / 446.48f) * fraction};
    }
}
