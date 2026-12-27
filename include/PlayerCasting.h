#pragma once
#include <array>
#include <cstdint>
#include <deque>

namespace MME::Spray
{
    // The old mask owns the interval up to a hand change, including release.
    struct HandMeter
    {
        using Seconds = std::array<float,2>;
        Seconds due{};
        std::uint32_t last{};
        int active{};

        void Update(std::uint32_t now, int hands)
        {
            const auto elapsed = static_cast<float>(now - last) * .001f;
            if (active & 1) due[0] += elapsed;
            if (active & 2) due[1] += elapsed;
            last = now;
            active = hands;
        }

        Seconds Take(std::uint32_t now)
        {
            Update(now,active);
            const auto seconds = due;
            due = {};
            return seconds;
        }

        void Discard(int mask)
        {
            active &= ~mask;
            if (mask & 1) due[0] = 0.f;
            if (mask & 2) due[1] = 0.f;
        }
    };

    struct SpraySlice
    {
        int serial{};
        std::array<int,2> elapsed{};
        int hands{};
        std::uint32_t at{};
    };

    // A continuous cast keeps its serial when a hand joins or leaves. A
    // release always closes the old serial before the next press can start.
    struct SprayClock
    {
        int serial{};
        int active{};
        std::uint32_t last{};

        SpraySlice Step(std::uint32_t now, int mask)
        {
            const auto elapsed = now - last;
            if (active == mask && (!mask || elapsed < 200u)) return {};
            if (!active) serial = serial >= 2000000000 ? 1 : serial + 1;
            const auto ms = static_cast<int>(elapsed);
            const SpraySlice result{serial,{active & 1 ? ms : 0, active & 2 ? ms : 0},mask,now};
            last = now;
            active = mask;
            return result;
        }
    };

    template<class Handle>
    struct SprayFrames
    {
        struct Hit
        {
            Handle target{};
            float distance{};
        };
        struct Frame
        {
            SpraySlice slice;
            std::array<Hit,2> hits;
        };
        static constexpr std::uint32_t expiry = 2000;
        static constexpr unsigned capacity = 32;
        std::deque<Frame> pending;
        Frame current{};
        int nonce{};
        int rejected{};

        void Clear()
        {
            current = {};
            pending.clear();
            rejected = 0;
        }

        void Cancel(int serial)
        {
            if (current.slice.serial == serial) current = {};
            std::erase_if(pending,[serial](const Frame& f) { return f.slice.serial == serial; });
            rejected = serial;
        }

        bool Push(const Frame& frame)
        {
            if (frame.slice.serial == rejected) return false;
            if (pending.size() == capacity) {
                // A stalled listener must not replay seconds of old hits.
                const int first = pending.front().slice.serial;
                const auto expiredAt = frame.slice.at - expiry;
                pending.clear();
                pending.push_back({{first,{},0,expiredAt},{}});
                if (first != frame.slice.serial) pending.push_back({{frame.slice.serial,{},0,expiredAt},{}});
                rejected = frame.slice.serial;
                return true;
            }
            // A fresh cast can recover a missed wake from the previous one.
            const bool wake = pending.empty() || pending.back().slice.serial != frame.slice.serial;
            pending.push_back(frame);
            return wake;
        }

        std::array<int,7> Next(std::uint32_t now)
        {
            current = {};
            if (pending.empty()) return {};
            current = pending.front();
            pending.pop_front();
            const auto slice = current.slice;
            const auto age = now - slice.at;
            if (age >= expiry) {
                // Close a stalled cast, but leave a newer one ready to drain.
                Cancel(slice.serial);
                return {slice.serial,0,0,0,0,0,static_cast<int>(age)};
            }
            nonce = nonce >= 2000000000 ? 2 : nonce + 2;
            return {slice.serial,slice.elapsed[0],slice.elapsed[1],slice.hands,
                slice.elapsed[0] && current.hits[0].target ? nonce : 0,
                slice.elapsed[1] && current.hits[1].target ? nonce+1 : 0,static_cast<int>(age)};
        }

        Handle Take(int ticket, float range, std::uint32_t now)
        {
            if (!ticket || (ticket & ~1) != nonce || now - current.slice.at >= expiry) return {};
            const int side = ticket & 1;
            const auto hit = current.hits[side];
            current.hits[side] = {};
            return current.slice.elapsed[side] && range > 0.f && hit.distance <= range ? hit.target : Handle{};
        }
    };

    // One release can be reported more than once. A second projectile is a
    // new shot even on the same frame, including a second shot from one hand.
    struct BlastHistory
    {
        std::array<std::uint32_t,32> recent{};
        unsigned cursor{};

        bool Accept(std::uint32_t handle)
        {
            if (!handle) return false;
            for (auto previous : recent)
                if (previous == handle) return false;
            recent[cursor++ % recent.size()] = handle;
            return true;
        }
    };
}
