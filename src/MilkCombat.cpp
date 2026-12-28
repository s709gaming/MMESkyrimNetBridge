#include "../include/MilkCombat.h"
#include "../include/Diagnostics.h"
#include "../include/MilkSpray.h"
#include <RE/M/MenuTopicManager.h>
#include <SKSE/SKSE.h>
#include <atomic>
#include <chrono>
#include <memory>
#include <mutex>
#include <numbers>
#include <unordered_map>

namespace MME::Combat
{
    namespace
    {
        struct Volley
        {
            int id{};
            RE::ActorHandle caster, enemy;
            int limit{};
            float damage{}, reach{};
            bool silly{}, trace{}, pressure{};
            Cadence pace{};
            float expires{}, blendStart{-1.f};
            bool polled{true}, finished{}, notified{};
        };

        struct Flight
        {
            std::shared_ptr<Volley> volley;
            float launch{};
            int ordinal{};
        };

        // Papyrus may collect the volley while its last missile is still in flight.
        std::mutex gate;
        std::unordered_map<int, std::shared_ptr<Volley>> volleys;
        std::unordered_map<int, Flight> flights;
        std::atomic_bool active{};
        // A save may resume an old Result call after restarting Skyrim.
        int sequence = static_cast<int>(std::chrono::steady_clock::now().time_since_epoch().count() & 0x3FFFFFFF);
        float nextSweep{};

        bool Available(RE::Actor* actor)
        {
            return actor && !actor->IsDeleted() && !actor->IsDisabled() && actor->Is3DLoaded() &&
                !actor->IsDead() && !actor->IsChild();
        }

        bool Wounded(RE::Actor* actor, float threshold)
        {
            if (!actor) return true;
            if (actor->IsDeleted() || actor->IsDisabled() || actor->IsDead() || actor->IsChild()) return false;
            if (actor->AsActorState()->IsBleedingOut()) return true;
            auto* values = actor->AsActorValueOwner();
            if (!values) return true;
            constexpr auto health = RE::ActorValue::kHealth;
            const float maximum = actor->GetActorValueMax(health);
            if (!std::isfinite(maximum) || maximum <= 0.f) return true;
            const float fraction = values->GetActorValue(health) / maximum;
            return !std::isfinite(fraction) || (fraction < 1.f && fraction <= threshold);
        }

        const char* Fire(const std::shared_ptr<Volley>& volley, float now)
        {
            auto& v = *volley;
            auto caster = v.caster.get();
            auto enemy = v.enemy.get();
            if (!caster || !enemy) return "target lost";
            const int ready = Ready(caster.get(), enemy.get(), true, true, false);
            if (ready == -4 || enemy->AsActorState()->IsBleedingOut()) return "target lost";
            if (ready == -2) return "water";
            if (ready < 0) return "interrupted";
            // A restrained caster can temporarily drop GetCombatTarget.
            if (!caster->IsHostileToActor(enemy.get())) return "hostility ended";
            const float distance = caster->GetDistance(enemy.get());
            if (!(distance > 0.f && distance <= 6400.f)) return "out of range";
            if (v.silly && distance <= v.reach) return "spray range";
            if (ready == 0) {
                // A renewed attack or block can pull one hand out of the pose.
                if (v.blendStart < 0.f) {
                    v.blendStart = now;
                    caster->NotifyAnimationGraph("blockStop");
                    caster->NotifyAnimationGraph("attackStop");
                    caster->NotifyAnimationGraph("IdleStaticPoseBStart");
                    if (v.trace && Diagnostics::Enabled())
                        SKSE::log::info("[Milk Jet] volley={} waiting for pose after={}",v.id,v.pace.fired);
                }
                if (now - v.blendStart > .55f) return "pose lost";
                v.pace.next = now + .045f;
                return nullptr;
            }
            if (ready != 1) return "interrupted";
            if (v.blendStart >= 0.f && v.trace && Diagnostics::Enabled())
                SKSE::log::info("[Milk Jet] volley={} pose recovered seconds={:.3f}",v.id,now - v.blendStart);
            v.blendStart = -1.f;

            const auto delta = enemy->GetPosition() - caster->GetPosition();
            if (delta.x * delta.x + delta.y * delta.y > 1.f) {
                constexpr float turn = 2.f * std::numbers::pi_v<float>;
                const float angle = std::atan2(delta.x, delta.y);
                if (std::abs(std::remainder(angle - caster->GetAngleZ(), turn)) > .035f)
                    caster->SetHeading(angle < 0.f ? angle + turn : angle);
            }

            const int ticket = Spray::VolleyShot(caster.get(), enemy.get(), v.trace);
            if (ticket <= 0) return "blocked";
            v.pace.Fired(now);
            if (v.trace && Diagnostics::Enabled())
                SKSE::log::info("[Milk Jet] volley={} shot={} ticket={} caster={:08X} target={:08X} flying={} range={:.1f} at={:.3f} interval={:.2f}",
                    v.id, v.pace.fired, ticket, caster->GetFormID(), enemy->GetFormID(), enemy->AsActorState()->IsFlying(), distance, now, v.pace.interval);
            flights.emplace(ticket, Flight{volley, now, v.pace.fired});
            return !v.silly && v.pace.fired >= v.limit ? "complete" : nullptr;
        }
    }

    // One synchronized read for the casting pose and interruption checks.
    int Ready(RE::Actor* caster, RE::Actor* target, bool held, bool checkPose, bool trace)
    {
        if (!Available(caster) || caster->IsPlayerRef()) return -1;
        if (target && (caster == target || !Available(target))) return -4;
        if (!Spray::WaterSafe(caster, target)) return -2;
        const auto* state = caster->AsActorState();
        const auto life = held ? RE::ACTOR_LIFE_STATE::kRestrained : RE::ACTOR_LIFE_STATE::kAlive;
        if (state->GetLifeState() != life || state->GetKnockState() != RE::KNOCK_STATE_ENUM::kNormal ||
            state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal || state->IsStaggered() ||
            caster->IsStaggering() || caster->IsOnMount() || caster->IsInKillMove() ||
            caster->IsInRagdollState() || caster->GetCurrentScene()) return -3;
        if (auto* dialogue = RE::MenuTopicManager::GetSingleton();
            dialogue && dialogue->IsCurrentSpeaker(RE::ObjectRefHandle(caster))) return -3;
        if (!checkPose) return 1;
        const int pose = Spray::NpcPose(caster, trace);
        // Offscreen actors can retain the last weapon pose. Ask for one fresh
        // graph sample before the next check without pinning updates on.
        if (!pose && held)
            caster->GetActorRuntimeData().boolFlags.set(RE::Actor::BOOL_FLAGS::kForceOneAnimgraphUpdate);
        return pose;
    }

    // A negative answer skips the slow ally scan. Leave uncertain cases to Papyrus.
    bool NeedsAid(RE::Actor* player, RE::Actor* caster, std::vector<RE::Actor*> room, float threshold)
    {
        if (!player || !caster || room.size() <= 1 || !(threshold >= 0.f && threshold <= 1.f) ||
            Wounded(player, threshold)) return true;
        for (auto* actor : room) {
            if (actor == caster || actor == player || !Wounded(actor, threshold)) continue;
            if (!actor || (!caster->IsHostileToActor(actor) && !actor->IsHostileToActor(caster))) return true;
        }
        return false;
    }

    int Start(RE::Actor* caster, RE::Actor* enemy, int maxShots, float damage, bool silly, bool trace, float sprayReach,
        bool pressure, float interval)
    {
        if (!caster || !enemy || caster == enemy || caster->IsPlayerRef() || maxShots <= 0 ||
            !std::isfinite(damage) || damage <= 0.f || !std::isfinite(sprayReach)) return 0;
        const auto source = caster->GetHandle();
        const auto target = enemy->GetHandle();
        if (!source || !target) return 0;
        std::scoped_lock lock(gate);
        for (const auto& [_, item] : volleys)
            if (!item->finished && item->caster == source) return 0;
        do {
            sequence = sequence >= 2000000000 ? 1 : sequence + 1;
        } while (volleys.contains(sequence));
        auto request = std::make_shared<Volley>();
        request->id = sequence;
        request->caster = source;
        request->enemy = target;
        request->limit = (std::min)(maxShots, 6);
        request->damage = damage;
        request->reach = sprayReach;
        request->silly = silly;
        request->trace = trace;
        request->pressure = pressure;
        request->pace = Cadence(interval);
        volleys.emplace(request->id, request);
        active = true;
        return request->id;
    }

    int Result(int id, bool cancel)
    {
        std::scoped_lock lock(gate);
        auto found = volleys.find(id);
        if (found == volleys.end()) return 0;
        auto& v = *found->second;
        if (!v.finished && !cancel) {
            v.polled = true;
            return -1;
        }
        if (v.trace && Diagnostics::Enabled())
            SKSE::log::info("[Milk Jet] volley={} collected={} cancel={}", id, v.pace.fired, cancel);
        const int count = v.pace.fired;
        volleys.erase(found);
        return count;
    }

    bool Active() { return active.load(std::memory_order_relaxed); }

    void Tick(float now)
    {
        std::scoped_lock lock(gate);
        if (now >= nextSweep) {
            nextSweep = now + 1.f;
            // At minimum projectile speed a full-range shot can take 64 seconds.
            std::erase_if(flights, [now](const auto& entry) { return now - entry.second.launch > 67.f; });
            std::erase_if(volleys, [now](const auto& entry) {
                return entry.second->finished && now > entry.second->expires;
            });
        }
        bool firing = false;
        for (auto& [id, item] : volleys) {
            auto& v = *item;
            if (v.finished) continue;
            if (v.polled) {
                v.polled = false;
                v.expires = now + 3.f;
            }
            const char* reason = now > v.expires ? "no heartbeat" : nullptr;
            if (!reason && v.pace.Due(now)) reason = Fire(item, now);
            if (!reason) {
                firing = true;
                continue;
            }
            v.finished = true;
            v.expires = now + 60.f;
            if (v.trace && Diagnostics::Enabled())
                SKSE::log::info("[Milk Jet] volley={} stop={} fired={} silly={} at={:.3f}", id, reason, v.pace.fired, v.silly, now);
        }
        // Uncollected receipts expire on the next sweep or reload. They need no frames.
        active = firing || !flights.empty();
    }

    void Impact(int ticket, RE::Actor* recipient)
    {
        Flight shot;
        {
            std::scoped_lock lock(gate);
            auto found = flights.find(ticket);
            if (found == flights.end()) return;
            shot = std::move(found->second);
            flights.erase(found);
        }
        auto& v = *shot.volley;
        auto actor = v.caster.get();
        if (!Available(actor.get()) || !Available(recipient) || recipient->GetHandle() != v.enemy ||
            recipient->AsActorState()->IsBleedingOut() || !actor->IsHostileToActor(recipient)) return;
        auto* values = recipient->AsActorValueOwner();
        if (!values) return;
        constexpr auto health = RE::ActorValue::kHealth;
        const float before = values->GetActorValue(health);
        if (!(before > 0.f)) return;
        recipient->DoDamage(v.damage, actor.get(), false);
        const float after = values->GetActorValue(health);
        if (v.trace && Diagnostics::Enabled())
            SKSE::log::info("[Milk Jet] volley={} impact={} ticket={} target={:08X} flying={} hp={:.2f}/{:.2f} harm={:.2f} pressure={}",
                v.id, shot.ordinal, ticket, recipient->GetFormID(), recipient->AsActorState()->IsFlying(), before, after, v.damage, v.pressure);
        if (after < before && !v.notified) {
            v.notified = true;
            if (auto* source = SKSE::GetModCallbackEventSource()) {
                // Papyrus formats dynamic (FF...) form IDs as signed integers.
                const auto key = "MME_VolleyHit_" + std::to_string(static_cast<std::int32_t>(actor->GetFormID()));
                SKSE::ModCallbackEvent event{RE::BSFixedString(key), {}, v.pressure ? 1.f : 0.f, recipient};
                source->SendEvent(&event);
            }
        }
    }

    void Reset()
    {
        std::scoped_lock lock(gate);
        volleys.clear();
        flights.clear();
        nextSweep = 0.f;
        active = false;
    }
}
