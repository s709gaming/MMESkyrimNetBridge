#include "../include/PatronEncounters.h"
#include "../include/PatronChoices.h"
#include <random>
#include <SKSE/SKSE.h>
#include <RE/P/PackUnpackImpl.h>
#include <RE/N/NativeFunction.h>
#include <RE/P/PlayerCharacter.h>
#include <RE/S/SpellItem.h>

namespace MME::Patrons {
    namespace {
        Reservations pairs;

        bool available(RE::Actor* actor, RE::PlayerCharacter* player, bool performing = false, float radius = 2000.f) {
            if (!actor || actor->IsDeleted() || actor->IsDisabled() || actor->IsDead() ||
                actor->IsChild() || !actor->Is3DLoaded() || actor->IsInCombat() || actor->IsOnMount()) return false;
            auto* state = actor->AsActorState();
            if (!state || (!performing && state->IsUnconscious()) || state->GetLifeState() == RE::ACTOR_LIFE_STATE::kDying ||
                state->GetSitSleepState() >= RE::SIT_SLEEP_STATE::kWantToSleep) return false;
            if (actor == player) return true;
            auto* npc = RE::TESForm::LookupByID<RE::BGSKeyword>(0x13794);
            return npc && actor->HasKeyword(npc) &&
                (actor->GetPosition() - player->GetPosition()).SqrLength() <= radius * radius;
        }

        // A single game-thread read. Papyrus decides which conditions matter at this stage.
        int pairFacts(RE::Actor* first, RE::Actor* second, bool performing, float secondRadius = 2000.f) {
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!player || !first) return 0;
            if (!available(first, player, performing)) return 2;
            if (!second) return 1;
            if (first == second || !available(second, player, false, secondRadius)) return 4;
            int result = 1;
            if (first->IsHostileToActor(second) || second->IsHostileToActor(first)) result |= 8;
            if (first->AsActorState()->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal) result |= 16;
            if (second->AsActorState()->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal) result |= 32;
            if (first->GetCurrentScene() || second->GetCurrentScene()) result |= 64;
            if (first->GetParentCell() != second->GetParentCell()) result |= 128;
            return result;
        }

        // Only invoked when the shared cooldown expires. Keep unloaded workers on payroll.
        std::vector<RE::Actor*> Workers(RE::StaticFunctionTag*, std::vector<RE::Actor*> roster) {
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!player) return {};
            std::erase_if(roster, [&](RE::Actor* actor) {
                return !available(actor, player) || actor == player || actor->GetCurrentScene() ||
                    actor->GetParentCell() != player->GetParentCell() || Claimed(actor->GetFormID());
            });
            thread_local std::mt19937 rng{std::random_device{}()};
            std::shuffle(roster.begin(), roster.end(), rng);
            return roster;
        }

        int Facts(RE::StaticFunctionTag*, RE::Actor* first, RE::Actor* second) {
            return pairFacts(first, second, false);
        }

        // Only a visitor on the way to the player may exceed the normal 2,000-unit limit.
        int VisitorFacts(RE::StaticFunctionTag*, RE::Actor* visitor, int radius) {
            if (!visitor || radius <= 0 || radius > 5000) return 0;
            return pairFacts(RE::PlayerCharacter::GetSingleton(), visitor, false, static_cast<float>(radius));
        }

        // MilkQUEST sets the performing NPC unconscious during its own standing animation.
        int ShowFacts(RE::StaticFunctionTag*, RE::Actor* maid, RE::Actor* observer, RE::SpellItem* active) {
            return pairFacts(maid, observer, maid && active && maid->HasSpell(active));
        }

        std::vector<float> Travel(RE::StaticFunctionTag*, RE::Actor* maid, RE::Actor* patron, bool patronOnly) {
            if (!maid || !patron || !maid->Is3DLoaded() || !patron->Is3DLoaded() ||
                maid->GetParentCell() != patron->GetParentCell()) return {};
            const auto distance = (maid->GetPosition() - patron->GetPosition()).Length();
            bool unused = false;
            const bool seen = distance <= 200.f && (patron->HasLineOfSight(maid, unused) ||
                (!patronOnly && maid->HasLineOfSight(patron, unused)));
            return {distance, seen ? 1.f : 0.f};
        }

        std::vector<int> Balance(RE::StaticFunctionTag*, int feed, int show, int sex, int field, int value) {
            const auto w = balance({std::clamp(feed, 0, 100), std::clamp(show, 0, 100), std::clamp(sex, 0, 100)}, field, value);
            return {w.begin(), w.end()};
        }

        int Draw(RE::StaticFunctionTag*, int feed, int show, int sex, int enabled) {
            Weights w{feed, show, sex};
            int total = 0;
            for (int i = 0; i < 3; ++i) {
                w[i] = std::clamp(w[i], 0, 100);
                if (enabled & (1 << i)) total += w[i];
            }
            if (!total) return 0;
            thread_local std::mt19937 rng{std::random_device{}()};
            return choose(w, enabled, std::uniform_int_distribution<int>{0, total - 1}(rng));
        }

        int Reserve(RE::StaticFunctionTag*, int slot, RE::Actor* maid, RE::Actor* customer, int epoch) {
            return pairs.reserve(slot, maid ? maid->GetFormID() : 0, customer ? customer->GetFormID() : 0, epoch);
        }
        bool Select(RE::StaticFunctionTag*, int ticket, RE::Actor* maid, RE::Actor* customer, int epoch) {
            return maid && customer && pairs.select(ticket, maid->GetFormID(), customer->GetFormID(), epoch);
        }
        bool Reserved(RE::StaticFunctionTag*, RE::Actor* actor, int except, bool patronsOnly) {
            return actor && pairs.reserved(actor->GetFormID(), except, patronsOnly);
        }
        bool Release(RE::StaticFunctionTag*, int ticket, int epoch) {
            return pairs.release(ticket, epoch);
        }
    }

    bool Claimed(std::uint32_t id) { return pairs.reserved(id, 0, false); }
    void Reset(std::uint32_t session) { pairs.reset(session & 0x7FFFFFFFu); }

    void Register(RE::BSScript::IVirtualMachine* vm) {
        vm->RegisterFunction("LoadedPatronWorkers", "MMEExtensionsNative", Workers);
        vm->RegisterFunction("BalancePatronServices", "MMEExtensionsNative", Balance, true);
        vm->RegisterFunction("DrawPatronService", "MMEExtensionsNative", Draw, true);
        vm->RegisterFunction("PatronShowFacts", "MMEExtensionsNative", ShowFacts);
        vm->RegisterFunction("PatronPairFacts", "MMEExtensionsNative", Facts);
        vm->RegisterFunction("PatronVisitorFacts", "MMEExtensionsNative", VisitorFacts);
        vm->RegisterFunction("PatronTravelFacts", "MMEExtensionsNative", Travel);
        vm->RegisterFunction("ReservePatronPair", "MMEExtensionsNative", Reserve);
        vm->RegisterFunction("SelectPatron", "MMEExtensionsNative", Select);
        vm->RegisterFunction("PatronReserved", "MMEExtensionsNative", Reserved);
        vm->RegisterFunction("ReleasePatronPair", "MMEExtensionsNative", Release, true);
    }
}
