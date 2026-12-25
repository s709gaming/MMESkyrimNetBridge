#pragma once

#include <array>
#include <cstdint>
#include <mutex>

namespace RE { class TESObjectARMO; }

namespace MME
{
    // Creature Framework swaps skins as armor. Keep player transformations on
    // the normal path, and never exclude other gear just because of its wearer.
    template <typename Keyword>
    struct CreatureArmorKeywords
    {
        const Keyword* normal{};
        const Keyword* aroused{};

        template <typename Armor>
        bool Matches(std::uint32_t actor, const Armor* armor) const
        {
            return actor != 0x14 && armor &&
                   ((normal && armor->HasKeyword(normal)) || (aroused && armor->HasKeyword(aroused)));
        }
    };

    bool IsCreatureSkin(std::uint32_t actor, const RE::TESObjectARMO* armor);

    // Some mods swap the same armor repeatedly after death. One removal per
    // piece lets MME clear its effects. Equips on a corpse never need a story.
    class ArmorEventGate
    {
    public:
        bool Allow(std::uint32_t actor, std::uint32_t armor, bool equipped, bool dead)
        {
            if (!actor || !armor || (dead && equipped)) {
                return false;
            }
            std::scoped_lock lock(mutex_);
            if (!dead) {
                // A resurrected actor can wear and lose the same outfit again.
                for (std::size_t i = count_; i > 0; --i) {
                    if (removed_[i - 1].actor == actor) {
                        removed_[i - 1] = removed_[--count_];
                    }
                }
                return true;
            }
            for (std::size_t i = 0; i < count_; ++i) {
                if (removed_[i].actor == actor && removed_[i].armor == armor) {
                    return false;
                }
            }
            if (count_ < removed_.size()) {
                removed_[count_++] = { actor, armor };
            } else {
                removed_[next_] = { actor, armor };
                next_ = (next_ + 1) % removed_.size();
            }
            return true;
        }

        void Reset()
        {
            std::scoped_lock lock(mutex_);
            removed_ = {};
            count_ = next_ = 0;
        }

    private:
        struct Removal
        {
            std::uint32_t actor;
            std::uint32_t armor;
        };
        // IDs only. Never retain actors, extend a save or grow with the game.
        std::array<Removal, 512> removed_{};
        std::size_t count_ = 0;
        std::size_t next_ = 0;
        std::mutex mutex_;
    };
}
