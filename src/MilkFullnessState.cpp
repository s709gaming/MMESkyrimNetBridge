#include "../include/MilkFullnessState.h"
#include "../include/MilkFullnessNative.h"
#include "../include/PlayerMilkBar.h"
#include <SKSE/SKSE.h>
#include <nlohmann/json.hpp>
#include <chrono>
#include <utility>

namespace MME::Fullness
{
    namespace
    {
        Cache cache;
        // A write is a hint. Read MME again at the deadline, after any other payments.
        struct Changes {
            std::mutex gate;
            std::set<RE::FormID> actors;
            bool capacity{}, body{}, playerDirty{};
            std::uint64_t generation{};
            double signaled{};
        } changes;

        void Track(RE::StaticFunctionTag*, bool capacity, bool body)
        {
            std::scoped_lock lock(changes.gate);
            changes.capacity = capacity;
            changes.body = body;
            changes.actors.clear();
            changes.playerDirty = false;
            changes.signaled = 0;
            ++changes.generation;
        }

        bool TakeBody(RE::StaticFunctionTag*)
        {
            std::scoped_lock lock(changes.gate);
            return std::exchange(changes.playerDirty, false);
        }

        std::vector<RE::Actor*> TakeChanges(RE::StaticFunctionTag*, float radius)
        {
            std::set<RE::FormID> ids;
            {
                std::scoped_lock lock(changes.gate);
                ids.swap(changes.actors);
                changes.signaled = 0;
            }
            std::vector<RE::Actor*> result;
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!player) return result;
            for (const auto id : ids) {
                auto* actor = RE::TESForm::LookupByID<RE::Actor>(id);
                if (actor && actor->Is3DLoaded() && !actor->IsDisabled() && !actor->IsDead() &&
                    actor->GetParentCell() == player->GetParentCell() &&
                    actor->GetPosition().GetDistance(player->GetPosition()) <= radius)
                    result.push_back(actor);
            }
            return result;
        }
        double Now() { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
        Snapshot Read(RE::Actor* actor, double now) {
            return actor && actor->Is3DLoaded() && !actor->IsDead() && !actor->IsDisabled() ? cache.Read(actor->GetFormID(), now) : Snapshot{};
        }
        int Epoch(RE::StaticFunctionTag*) { return static_cast<int>(cache.Epoch()); }
        void Clear(RE::StaticFunctionTag*) { cache.Reset(); }
        void Enable(RE::StaticFunctionTag*, bool enabled) { cache.Enable(enabled); }
        int Publish(RE::StaticFunctionTag*, RE::Actor* actor, int epoch, float current, float maximum, bool safe, float lifetime)
        {
            if (!actor) return -3;
            const int previous = cache.Publish(actor->GetFormID(), static_cast<std::uint32_t>(epoch), current, maximum, safe, lifetime, Now());
            if (previous != -3) MME::PlayerMilkBar::Observe(actor, current, maximum);
            return EncodeChange(previous, Classify(current, maximum));
        }
        void Block(RE::StaticFunctionTag*, RE::Actor* actor, int epoch, std::string owner, bool blocked)
        {
            if (actor) cache.Block(actor->GetFormID(), static_cast<std::uint32_t>(epoch), owner, blocked);
        }
        int GetState(RE::StaticFunctionTag*, RE::Actor* actor) { return Read(actor, Now()).state; }
        float GetPercent(RE::StaticFunctionTag*, RE::Actor* actor) { return Read(actor, Now()).percent; }
        float GetAge(RE::StaticFunctionTag*, RE::Actor* actor)
        {
            const auto value = Read(actor, Now());
            return value.state == Unknown ? -1.0F : static_cast<float>(Now() - value.sampled);
        }
        std::string GetSnapshot(RE::StaticFunctionTag*, RE::Actor* actor)
        {
            const double now = Now();
            const auto value = Read(actor, now);
            return nlohmann::json{{"schemaVersion",1},{"valid",value.state != Unknown},{"state",value.state},
                {"current",value.current},{"maximum",value.maximum},{"percent",value.percent},
                {"ageSeconds",value.state == Unknown ? -1.0 : now-value.sampled}}.dump();
        }
    }
    bool Cover(RE::StaticFunctionTag*, int, RE::Actor*);
    void ClearCover();
    void Reset() { Track(nullptr, false, false); ClearCover(); cache.Reset(); }

    void Changed(RE::FormID actor, float current, float maximum)
    {
        std::scoped_lock lock(changes.gate);
        if (!changes.capacity && !(actor == 0x14 && changes.body)) return;
        const double now = Now();
        const auto last = cache.Read(actor, now);
        if (changes.capacity && last.state != Unknown) {
            const auto next = Classify(current, maximum > 0 ? maximum : last.maximum);
            if (next != last.state || (maximum > 0 && last.maximum != maximum))
                changes.actors.insert(actor);
        }
        if (changes.body && actor == 0x14) changes.playerDirty = true;
        if (!changes.playerDirty && changes.actors.empty()) return;
        // One VM wake per batch. Retry a lost callback after the recovery interval.
        if (changes.signaled > 0 && now - changes.signaled < 15) return;
        changes.signaled = now;
        SKSE::GetTaskInterface()->AddTask([generation = changes.generation] {
            {
                std::scoped_lock guard(changes.gate);
                if (generation != changes.generation || !changes.signaled) return;
            }
            if (auto* source = SKSE::GetModCallbackEventSource()) {
                SKSE::ModCallbackEvent event{ RE::BSFixedString("MME_BalanceChanged"), {}, 0.0F, nullptr };
                source->SendEvent(&event);
            }
        });
    }
    bool IdleEligible(RE::TESObjectREFR* actor, bool full)
    {
        return actor && cache.IdleEligible(actor->GetFormID(), full, Now());
    }
    void Register(RE::BSScript::IVirtualMachine* vm)
    {
        constexpr auto script = "MMEExtensionsNative";
        vm->RegisterFunction("TrackMilkChanges", script, Track, true);
        vm->RegisterFunction("TakeBodyChange", script, TakeBody, true);
        vm->RegisterFunction("TakeMilkChanges", script, TakeChanges);
        vm->RegisterFunction("SetFollowerCover",script,Cover);
        vm->RegisterFunction("GetFullnessEpoch",script,Epoch);
        vm->RegisterFunction("ResetFullnessState",script,Clear);
        vm->RegisterFunction("SetMilkFullnessIdlesEnabled",script,Enable);
        vm->RegisterFunction("PublishFullnessState",script,Publish);
        vm->RegisterFunction("BlockFullnessIdle",script,Block);
        vm->RegisterFunction("GetMilkFullnessState",script,GetState);
        vm->RegisterFunction("GetMilkFullnessPercent",script,GetPercent);
        vm->RegisterFunction("GetMilkFullnessAgeSeconds",script,GetAge);
        vm->RegisterFunction("GetMilkFullnessSnapshot",script,GetSnapshot);
    }
}
