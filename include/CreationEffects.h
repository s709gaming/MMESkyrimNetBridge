#pragma once

#include <atomic>
#include <cstdint>

namespace MME
{
    // Publish both full form IDs together. Never keep game pointers across loads.
    class CreationEffects
    {
    public:
        // A loaded save may already listen on the private channel. Until the
        // controller refreshes its pair, let its Papyrus form check decide.
        void PrepareLoad() { selected_.store(awaitingRegistration); }

        bool Select(std::uint32_t spell, std::uint32_t potion)
        {
            if (!spell || !potion) {
                selected_.store(0);
                return false;
            }
            selected_.store((static_cast<std::uint64_t>(spell) << 32) | potion);
            return true;
        }

        bool Matches(std::uint32_t effect) const
        {
            const auto pair = selected_.load();
            return effect && (pair == awaitingRegistration ||
                effect == (pair >> 32) || effect == static_cast<std::uint32_t>(pair));
        }

    private:
        // A valid pair always has a nonzero upper half.
        static constexpr std::uint64_t awaitingRegistration = 1;
        std::atomic<std::uint64_t> selected_{0};
    };
}
