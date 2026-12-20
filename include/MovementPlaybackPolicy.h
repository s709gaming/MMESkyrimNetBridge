#pragma once
#include <cmath>
namespace MME::MovementPlayback
{
    // Pure policy shared by production and the standalone regression executable.
    constexpr double FootstepHold = 0.85;
    constexpr double LeaseSeconds = 8.0;
    constexpr unsigned MaxActors = 32;
    // Nearby actor updates can delay the next player check. Footsteps still expire at 8 s.
    inline double Expiry(double lease, bool playerLanding)
    {
        return playerLanding ? lease + LeaseSeconds : lease;
    }
    // Require a real descent. Short breaks in ground contact on steps do not count.
    struct Landing
    {
        bool grounded = false, airborne = false;
        float peak = 0;
        double start = 0, last = 0, quietUntil = 0;

        bool Update(bool air, float z, double now)
        {
            if (!std::isfinite(z) || now - last > 0.5) *this = {};
            last = now;
            if (!std::isfinite(z)) return false;
            if (air) {
                if (!grounded) return false;
                if (!airborne) { start = now; peak = z; }
                airborne = true;
                if (z > peak) peak = z;
                return false;
            }
            const bool hit = airborne && now - start >= 0.10 && peak - z >= 24.0F;
            grounded = true;
            airborne = false;
            return hit;
        }
    };
    // Saved keys 0-3 retain their meanings; jogging appends routes 4/5.
    inline int Route(int base, bool running, bool sprinting, bool sneaking)
    {
        if (base == 6) return sneaking ? 6 : sprinting ? 8 : running ? 7 : 6;
        if (sneaking) return base;
        if (sprinting) return base + 1;
        if (running) return base == 0 ? 4 : 5;
        return base;
    }
    inline bool HasMotion(float dx, float dy, double seconds)
    {
        if (seconds <= 0.0 || seconds > 0.5) return false;
        const auto speed2 = (dx * dx + dy * dy) / (seconds * seconds);
        // Reject numerical drift and teleports; retain very slow sneak movement.
        return std::isfinite(speed2) && speed2 >= 1.0 && speed2 < 4000000.0;
    }
    // Skyrim can report a single walking frame as a run becomes a sprint.
    inline bool CheckWalk(int base, int previous, int next, bool sneaking)
    {
        return !sneaking && next == base && previous == Route(base, true, false, false);
    }
    struct MotionSample
    {
        float x = 0, y = 0;
        double time = 0;

        bool Update(float nextX, float nextY, double now, bool step)
        {
            // A footstep and a poll can share a frame. Only polls advance the baseline.
            if (step) return true;
            const bool moved = time > 0 && HasMotion(nextX - x, nextY - y, now - time);
            *this = { nextX, nextY, now };
            return moved;
        }
    };
    inline bool WantsSound(bool allowed, bool polling, bool direction, bool displacement,
                           double now, double footstep, double lease)
    {
        return allowed && now < lease && (polling ? direction && displacement : now < footstep + FootstepHold);
    }
}
