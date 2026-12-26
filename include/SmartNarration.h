#pragma once
#include <chrono>
#include <cstdint>
#include <mutex>
#include <unordered_map>

namespace MME::SmartNarration {
    // Pending actors exist only while an eligible event is waiting or cooling down.
    // A unique ticket keeps a late Papyrus callback from claiming a newer event.
    class Gate {
        using Clock = std::chrono::steady_clock;
        struct Entry {
            std::int32_t ticket;
            std::int32_t priority;
            bool claimed;
            Clock::time_point expiry;
        };
        std::unordered_map<std::uint32_t, Entry> actors;
        std::mutex mutex;
        std::uint32_t sequence = 0;

    public:
        void Reset() {
            std::scoped_lock lock(mutex);
            actors.clear();
        }

        std::int32_t Offer(std::uint32_t actor, std::int32_t priority, Clock::time_point now = Clock::now()) {
            if (!actor || priority < 1 || priority > 5) return 0;
            std::scoped_lock lock(mutex);
            std::erase_if(actors, [now](const auto& row) { return row.second.expiry <= now; });
            const auto it = actors.find(actor);
            if (it != actors.end() && (it->second.claimed || it->second.priority >= priority)) return 0;
            sequence = (sequence + 1) & 0x7fffffffU;
            if (!sequence) ++sequence;
            auto token = static_cast<std::int32_t>(sequence);
            actors[actor] = { token, priority, false, now + std::chrono::seconds(8) };
            return token;
        }

        bool Claim(std::uint32_t actor, std::int32_t ticket, Clock::time_point now = Clock::now()) {
            std::scoped_lock lock(mutex);
            auto it = actors.find(actor);
            if (it == actors.end() || it->second.ticket != ticket || it->second.claimed || it->second.expiry <= now) return false;
            it->second.claimed = true;
            return true;
        }

        void Finish(std::uint32_t actor, std::int32_t ticket, bool accepted, Clock::time_point now = Clock::now()) {
            std::scoped_lock lock(mutex);
            auto it = actors.find(actor);
            if (it == actors.end() || it->second.ticket != ticket) return;
            if (!accepted || !it->second.claimed) actors.erase(it);
            else it->second.expiry = now + std::chrono::seconds(15);
        }
    };
}
