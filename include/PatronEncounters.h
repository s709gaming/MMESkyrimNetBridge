#pragma once

#include <array>
#include <cstdint>
#include <mutex>

namespace RE::BSScript { class IVirtualMachine; }

namespace MME::Patrons {
    void Register(RE::BSScript::IVirtualMachine*);
    void Reset(std::uint32_t session);
    bool Claimed(std::uint32_t id);

    // Slots 0-3 belong to patrons. Group shouts use 4-8, even at a reduced patron limit.
    class Reservations {
        using ID = std::uint32_t;
        struct Pair {
            ID maid{}, customer{};
            int ticket{};
        };
        std::array<Pair, 9> pairs{};
        std::mutex mutex;
        ID session{}, sequence{};

        bool occupied(ID actor, int except, bool patronsOnly) const {
            if (!actor) return false;
            for (std::size_t i = 0; i < (patronsOnly ? 4 : pairs.size()); ++i) {
                const auto& p = pairs[i];
                if (p.ticket && p.ticket != except && (actor == p.maid || actor == p.customer)) return true;
            }
            return false;
        }

    public:
        void reset(ID epoch) {
            std::scoped_lock guard(mutex);
            pairs.fill({});
            session = epoch;
        }

        // Claim both people together. An automatic search claims its Maid first.
        int reserve(int slot, ID maid, ID customer, ID epoch) {
            std::scoped_lock guard(mutex);
            if (session != epoch || !maid || maid == customer || slot < 0 ||
                slot >= static_cast<int>(pairs.size()) || (slot >= 4 && !customer)) return -2;
            if (pairs[slot].ticket) return -1;
            if (occupied(maid, 0, false) || occupied(customer, 0, false)) return 0;
            do {
                sequence = (sequence + 1) & 0x7FFFFFFFu;
            } while (!sequence || inUse(static_cast<int>(sequence)));
            pairs[slot] = {maid, customer, static_cast<int>(sequence)};
            return pairs[slot].ticket;
        }

        bool reserved(ID actor, int except, bool patronsOnly) {
            std::scoped_lock guard(mutex);
            return occupied(actor, except, patronsOnly);
        }

        // Keep the old customer until a replacement can be claimed safely.
        bool select(int ticket, ID maid, ID customer, ID epoch) {
            std::scoped_lock guard(mutex);
            if (ticket <= 0 || session != epoch || !customer || maid == customer || occupied(customer, ticket, false)) return false;
            for (std::size_t i = 0; i < 4; ++i) {
                if (pairs[i].ticket == ticket && pairs[i].maid == maid) {
                    pairs[i].customer = customer;
                    return true;
                }
            }
            return false;
        }

        bool release(int ticket, ID epoch) {
            std::scoped_lock guard(mutex);
            if (ticket <= 0 || session != epoch) return false;
            for (auto& p : pairs) {
                if (p.ticket == ticket) {
                    p = {};
                    return true;
                }
            }
            return false;
        }

    private:
        bool inUse(int ticket) const {
            for (const auto& p : pairs) if (p.ticket == ticket) return true;
            return false;
        }
    };
}
