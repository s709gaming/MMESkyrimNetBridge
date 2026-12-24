#pragma once
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <string_view>

namespace MME::MilkFXObserver
{
    // Only the public release with the verified file hash uses this layout.
    // Milk FX 1.0.0, FluidManager.h, Report. Never borrow its string or map pointers.
    struct Report
    {
        std::uint32_t id, actor;
        char name[32], cause[16];
        std::uint64_t length, capacity;
        int planned, emitted;
        float welled;
        char unused[96];
        float ended;
        char tail[16];

        bool Valid() const
        {
            return id && actor && emitted >= 0 && std::isfinite(welled) && welled >= 0 &&
                std::isfinite(ended) && length <= capacity && capacity >= 15;
        }

        bool Matches(bool spurt) const
        {
            return capacity == 15 && length <= 15 &&
                std::string_view(cause, static_cast<std::size_t>(length)) ==
                    (spurt ? "mod event spurt" : "mod event leak");
        }
    };
    static_assert(sizeof(Report) == 200 && offsetof(Report, ended) == 180);

    struct Evidence
    {
        std::uint32_t id{}, actor{};
        int drops{};
        float film{};
        double lastOutput{-1};
        bool active{};

        void Sample(const Report& r, double now)
        {
            if (id != r.id || actor != r.actor) *this = Evidence{ r.id, r.actor };
            if (r.emitted > drops || r.welled > film) lastOutput = now;
            drops = r.emitted;
            film = r.welled;
            // A scheduled pulse can be dry. Allow a short gap between actual drops.
            active = r.ended < 0 && lastOutput >= 0 && now - lastOutput <= 0.35;
        }
    };
}
