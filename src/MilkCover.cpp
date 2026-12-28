#include "../include/MilkCover.h"
#include "../include/Diagnostics.h"
#include <RE/Skyrim.h>
#include <RE/C/CombatController.h>
#include <SKSE/SKSE.h>
#include <array>
#include <mutex>

namespace MME::Cover
{
    namespace
    {
        struct Slot
        {
            std::uint32_t caster{};
            Window blocks{};
            std::uint64_t ticket{};
        };

        std::array<Slot, 32> slots{};
        std::mutex guard;
        std::uint64_t serial{};

        Slot& Find(std::uint32_t caster)
        {
            auto* oldest = &slots.front();
            for (auto& slot : slots) {
                if (slot.caster == caster) return slot;
                if (!slot.caster || slot.blocks.last < oldest->blocks.last) oldest = &slot;
            }
            return *oldest;
        }

        bool CanReplan(RE::Actor* actor, RE::Actor* enemy)
        {
            if (!actor || !enemy || actor == enemy || actor->IsPlayerRef() || !actor->IsInCombat() ||
                actor->IsDead() || enemy->IsDead() || actor->IsChild() || enemy->IsChild() ||
                actor->IsDisabled() || enemy->IsDisabled() || !actor->Is3DLoaded() || !enemy->Is3DLoaded() ||
                enemy->AsActorState()->IsBleedingOut() || actor->GetCurrentScene() || actor->IsOnMount() ||
                actor->IsInKillMove() || actor->IsMoving() || !actor->IsHostileToActor(enemy)) return false;

            const auto& data = actor->GetActorRuntimeData();
            const auto* combat = data.combatController;
            if (data.currentCombatTarget != enemy->GetHandle() || !combat || !combat->state ||
                combat->IsFleeing() || combat->ignoringCombat || combat->stoppedCombat || combat->inactive) return false;
            const auto* state = actor->AsActorState();
            if (state->GetLifeState() != RE::ACTOR_LIFE_STATE::kAlive || state->IsStaggered() ||
                state->IsSwimming() || state->GetAttackState() != RE::ATTACK_STATE_ENUM::kNone ||
                state->GetKnockState() != RE::KNOCK_STATE_ENUM::kNormal ||
                state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal) return false;
            using Cast = RE::MagicCaster::State;
            for (const auto* hand : data.magicCasters) {
                if (hand && hand->currentSpell && (hand->state == Cast::kCharging || hand->state == Cast::kCasting)) return false;
            }
            if (const auto* package = actor->GetCurrentPackage()) {
                using Flag = RE::PACKAGE_DATA::GeneralFlag;
                using Type = RE::PACKAGE_TYPE;
                if (package->packData.packFlags.any(Flag::kMustComplete, Flag::kIgnoreCombat) ||
                    package->packData.packType.any(Type::kDialogue, Type::kInGameDialogue, Type::kFlee, Type::kFleeNotCombat)) return false;
            }
            return true;
        }
    }

    bool Blocked(RE::Actor* caster, RE::Actor* target, float now, bool trace)
    {
        if (!caster || !target || caster == target || caster->IsPlayerRef() || !caster->IsInCombat() ||
            !std::isfinite(now) || now < 0.f) return false;
        const auto actor = caster->GetHandle();
        const auto enemy = target->GetHandle();
        auto* tasks = SKSE::GetTaskInterface();
        if (!actor || !enemy || !tasks || caster->GetActorRuntimeData().currentCombatTarget != enemy) return false;

        std::uint64_t ticket;
        {
            std::scoped_lock lock(guard);
            auto& slot = Find(actor.native_handle());
            if (slot.caster != actor.native_handle()) slot = {actor.native_handle()};
            if (!slot.blocks.Confirm(enemy.native_handle(), now)) {
                if (!slot.blocks.attempts) slot.ticket = 0;
                return false;
            }
            ticket = slot.ticket = ++serial;
        }
        tasks->AddTask([actor, enemy, ticket, trace] {
            {
                std::scoped_lock lock(guard);
                const auto& slot = Find(actor.native_handle());
                if (slot.ticket != ticket || slot.caster != actor.native_handle()) return;
            }
            auto a = actor.get();
            auto b = enemy.get();
            if (!CanReplan(a.get(), b.get())) return;
            // Skyrim owns the route. Do not reset AI or replace a follower package.
            a->EvaluatePackage(false, false);
            if (trace && Diagnostics::Enabled())
                SKSE::log::info("[Milk Magic] cover replan actor={:08X} target={:08X}", a->GetFormID(), b->GetFormID());
        });
        return true;
    }

    void Clear(RE::Actor* caster)
    {
        if (!caster) return;
        const auto key = caster->GetHandle().native_handle();
        std::scoped_lock lock(guard);
        auto& slot = Find(key);
        if (slot.caster == key) slot = {};
    }

    void Reset()
    {
        std::scoped_lock lock(guard);
        slots = {};
    }
}
