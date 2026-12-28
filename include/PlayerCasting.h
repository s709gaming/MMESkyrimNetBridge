#pragma once
#include <array>
#include <cmath>
#include <cstdint>
#include <deque>
#include <tuple>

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

        bool Seen(std::uint32_t handle) const
        {
            for (auto previous : recent)
                if (previous == handle) return true;
            return false;
        }

        bool Accept(std::uint32_t handle)
        {
            if (!handle || Seen(handle)) return false;
            recent[cursor++ % recent.size()] = handle;
            return true;
        }
    };

    // Impact events name the victim, never the hand. Bind each observed
    // collision to its release ticket, including two hands on one missile.
    struct JetContacts
    {
        static constexpr float pairWindow = .125f;
        static constexpr float fallbackWindow = .25f;
        static constexpr float confirmedLifetime = 2.5f;
        struct Contact {
            int ticket;
            unsigned target;
            float at;
            bool confirmed{};
        };
        struct Effect { unsigned target; float at; };
        std::deque<Contact> recent;
        std::deque<Effect> effects;

        // Polling and the effect event can arrive in either order. Wait until
        // a receipt is needed or the nearby frames have all been observed.
        void Prune(float now, bool taking = false)
        {
            std::erase_if(effects,[&](const Effect& effect) {
                const bool expired = now - effect.at > pairWindow;
                if (!taking && !expired) return false;
                Contact* best = nullptr;
                std::tuple<bool,float> bestRank{};
                for (auto& hit : recent) {
                    if (hit.confirmed || (hit.target && hit.target != effect.target)) continue;
                    const float distance = std::abs(hit.at - effect.at);
                    if (distance > pairWindow) continue;
                    // A known victim beats an anonymous disappearance, then
                    // choose the closest poll, preferring the newest on ties.
                    const auto rank = std::tuple{!hit.target,distance};
                    if (best && rank > bestRank) continue;
                    best = &hit;
                    bestRank = rank;
                }
                // Keep an unmatched effect until an older anonymous miss can
                // no longer be claimed through the fallback.
                if (!best) return now - effect.at > fallbackWindow;
                best->target = effect.target;
                best->confirmed = true;
                return true;
            });
            std::erase_if(recent,[now](const Contact& hit) {
                return now - hit.at > (hit.confirmed ? confirmedLifetime : 1.f);
            });
        }

        void Confirm(unsigned target, float now)
        {
            if (!target) return;
            Prune(now);
            if (effects.size() == 16) effects.pop_front();
            effects.push_back({target,now});
        }

        void Record(int ticket, unsigned target, float now)
        {
            Prune(now);
            if (recent.size() == 128) recent.pop_front();
            recent.push_back({ticket,target,now});
        }

        int Take(unsigned target, float now)
        {
            if (!target) return 0;
            Prune(now,true);
            auto match = recent.end();
            for (auto it = recent.begin(); it != recent.end(); ++it) {
                if (it->target == target) {
                    match = it;
                    break;
                }
                // Some missiles disappear before the next game frame. The
                // freshest disappearance is better evidence than an old miss.
                if (!it->target && now - it->at <= fallbackWindow) match = it;
            }
            if (match == recent.end()) return 0;
            if (!match->target) {
                for (const auto& effect : effects)
                    if (effect.target == target) return 0;
            }
            const int ticket = match->ticket;
            recent.erase(match);
            return ticket;
        }
    };

    // Spell events have no projectile handle. Keep the aim of each release
    // until its actual projectile appears, including a delayed opposite hand.
    template<class Snapshot>
    struct BlastQueue
    {
        struct Release
        {
            Snapshot capture{};
            std::uint32_t at{};
            int hands{}, cancelled{}, matched{}, remaining{1}, retries{5};
            bool dual{}, partial{};
        };
        std::deque<Release> pending;

        Snapshot* Start(std::uint32_t now, int hands, bool dual)
        {
            if (!pending.empty() && pending.back().at == now) {
                auto& entry = pending.back();
                entry.hands |= hands;
                entry.dual |= dual;
                ++entry.remaining;
                return nullptr;
            }
            if (pending.size() == 8) pending.pop_front();
            auto& entry = pending.emplace_back();
            entry.at = now;
            entry.hands = hands;
            entry.dual = dual;
            return &entry.capture;
        }

        Release* Claim(std::uint32_t now, int side, unsigned lifetime)
        {
            Release* best = nullptr;
            std::tuple<bool,bool,unsigned> bestRank{};
            for (auto& entry : pending) {
                const auto age = now - entry.at;
                if (age > 250) continue;
                // A hand can clear its spell during release. Give an opposite
                // event one frame to arrive before trusting the projectile alone.
                const bool mismatch = entry.hands && !(entry.hands & side);
                if (mismatch && entry.retries == 5) continue;
                // Prefer an unclaimed press. When the game has not set a
                // projectile age yet, break ties in release order.
                const auto difference = !lifetime ? 0u : age > lifetime ? age - lifetime : lifetime - age;
                const auto rank = std::tuple{mismatch,entry.partial || entry.matched >= entry.remaining,difference};
                if (best && rank >= bestRank) continue;
                best = &entry;
                bestRank = rank;
            }
            if (best) ++best->matched;
            return best;
        }

        void Finish(std::uint32_t now)
        {
            std::erase_if(pending,[now](Release& entry) {
                entry.remaining -= entry.matched;
                entry.partial |= entry.matched != 0;
                entry.matched = 0;
                return entry.remaining <= 0 || (entry.dual && entry.partial) ||
                       now - entry.at > 250 || --entry.retries <= 0;
            });
        }
    };
}
