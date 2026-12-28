#include "../include/Diagnostics.h"
#include "../include/MilkSpray.h"
#include "../include/MovementSoundPlayback.h"
#include "../include/MovementPlaybackPolicy.h"
#include "../include/MovementSoundCatalog.h"
#include <RE/B/BSModelDB.h>
#include <RE/B/bhkWorld.h>
#include <RE/B/bhkPickData.h>
#include <string_view>
#include <fstream>
#include <SKSE/SKSE.h>
#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <mutex>
#include <thread>
#include <unordered_map>
#include <unordered_set>

#undef min
#undef max

namespace MME::MovementPlayback
{
    namespace
    {
        using Clock = std::chrono::steady_clock;
        double Now() { return std::chrono::duration<double>(Clock::now().time_since_epoch()).count(); }
        struct RegisteredSound { CatalogEntry entry; RE::TESSound* sound = nullptr; };
        // Built once after DataLoaded, immutable while audio and VM readers are active.
        std::vector<RegisteredSound>& Registry() { static std::vector<RegisteredSound> value; return value; }
        RE::TESSound* LookupSound(std::int32_t id) {
            for (const auto& value : Registry()) if (value.entry.id == id) return value.sound;
            return nullptr;
        }
        // The first nine settings select movement loops. Only the player sends a tenth.
        constexpr std::size_t LandingIndex = 9;
        RE::BGSSoundDescriptorForm* impacts[4]{};
        void LoadCatalog() {
            std::vector<CatalogEntry> entries;
            try {
                std::ifstream input("Data/SKSE/Plugins/MMEExtensions/MovementSounds.json");
                if (!input) throw std::runtime_error("MovementSounds.json missing");
                entries = ParseCatalog(nlohmann::json::parse(input));
            } catch (const std::exception& error) {
                SKSE::log::error("[MME Movement Catalog] FAILURE: {}; using six legacy sounds", error.what());
                entries = {{1,"slow_slaps","Slow slaps","MMEAlert.esp",0x8D4}, {2,"fast_slaps","Fast slaps","MMEAlert.esp",0x8D6},
                    {3,"slow_flops","Slow flops","MMEAlert.esp",0x8D8}, {4,"fast_flops","Fast flops","MMEAlert.esp",0x8C5},
                    {5,"faster_slaps","Faster slaps","MMEAlert.esp",0x9E3}, {6,"faster_flops","Faster flops","MMEAlert.esp",0x9E5}};
            }
            auto* handler = RE::TESDataHandler::GetSingleton();
            for (int i = 0; handler && i < 4; ++i)
                impacts[i] = handler->LookupForm<RE::BGSSoundDescriptorForm>(0xFDF + i, "MMEAlert.esp");
            auto& values = Registry(); values.clear();
            for (auto& entry : entries) {
                auto* sound = handler ? handler->LookupForm<RE::TESSound>(entry.form, entry.plugin) : nullptr;
                if (!sound || !sound->descriptor)
                    SKSE::log::error("[MME Movement Catalog] missing sound | id={} | {}:{:06X}", entry.id, entry.plugin, entry.form);
                values.push_back({std::move(entry), sound});
            }
        }
        struct Slot
        {
            RE::ActorHandle actor;
            std::vector<std::int32_t> choices;
            std::vector<float> gains, sneakGains;
            RE::BSSoundHandle sound;
            Landing landing;
            bool HasLanding() const { return choices.size() > LandingIndex && choices[LandingIndex] != 0; }
            MotionSample motion{};
            double footstep = -1e20, lease = 0, nextPoll = 0;
            int base = 0, choice = -1, route = -1;
            bool configured = false, checkingWalk = false;
            bool polling = true, trace = false, playing = false, alarm = false, stepPending = false;
        };
        struct ImpactWatch
        {
            RE::ActorHandle actor;
            bool reacting = false;
        };
        struct Spill
        {
            RE::NiPointer<RE::NiNode> model;
            double end;
            bool trace;
            RE::FormID cell;
        };
        struct State
        {
            std::mutex mutex;
            std::condition_variable wake;
            std::unordered_map<RE::FormID, Slot> actors;
            std::unordered_map<RE::FormID, ImpactWatch> maids;
            std::unordered_map<std::uint64_t, Spill> puddles;
            std::uint32_t nextDrop = 0;
            double cleanupDue = 0;
            double impactDue = 0, impactExpiry = 0;

            std::unordered_set<RE::FormID> configAlarms;
            std::uint64_t generation = 0;
            std::uint32_t renewals{}, configurations{};
            std::uint64_t configRevision{};
            std::unordered_map<RE::FormID, unsigned> pendingAudio;
            bool pending = false, catalogReported = false, landingAlarm = false;
        };
        State& Data() { static auto* value = new State; return *value; }
        void Trace(RE::FormID id, const Slot& slot, std::string_view action)
        {
            if (!slot.trace || !MME::Diagnostics::Enabled()) return;
            if (slot.sound.IsValid())
                SKSE::log::info("[MME Movement Native] actor={:08X} | {} | instance={}", id, action, slot.sound.soundID);
            else
                SKSE::log::info("[MME Movement Native] actor={:08X} | {}", id, action);
        }
        void Alarm(RE::FormID id, std::string_view reason)
        {
            SKSE::log::error("[MME Movement Native] actor={:08X} | {}", id, reason);
        }
        void ConfigurationFailure(RE::Actor* actor, std::string_view reason) {
            if (!actor) return;
            auto& data = Data(); std::scoped_lock guard(data.mutex);
            if (data.configAlarms.insert(actor->GetFormID()).second) Alarm(actor->GetFormID(), reason);
        }
        void Stop(RE::FormID id, Slot& slot, std::string_view reason)
        {
            if (!slot.playing) return;
            // Silence before release as well: no residual loop during audio-thread cleanup.
            slot.sound.SetVolume(0.0F);
            slot.sound.Stop();
            Trace(id, slot, reason);
            slot.sound = RE::BSSoundHandle{};
            slot.playing = false;
            slot.checkingWalk = false;
            slot.choice = -1;
        }
        bool Allowed(RE::Actor* actor)
        {
            auto* ui = RE::UI::GetSingleton();
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!actor || !player || !ui || ui->GameIsPaused() || ui->IsMenuOpen("Dialogue Menu") ||
                ui->IsMenuOpen("InventoryMenu") || ui->IsMenuOpen("Journal Menu") ||
                actor->IsDead() || actor->IsDisabled() || !actor->Is3DLoaded() || actor->IsOnMount() ||
                actor->GetParentCell() != player->GetParentCell()) return false;
            auto delta = actor->GetPosition() - player->GetPosition();
            if (delta.SqrLength() > 2000.0F * 2000.0F) return false;
            const auto* state = actor->AsActorState();
            return state && !state->IsSwimming() && !state->IsUnconscious() &&
                state->GetKnockState() == RE::KNOCK_STATE_ENUM::kNormal &&
                state->GetSitSleepState() == RE::SIT_SLEEP_STATE::kNormal;
        }
        void PlayLanding(RE::Actor& player, Slot& slot, double now)
        {
            const int choice = slot.choices[LandingIndex];
            const float gain = (player.AsActorState()->IsSneaking() ? slot.sneakGains : slot.gains)[LandingIndex];
            const auto id = player.GetFormID();
            if (gain <= 0) {
                if (slot.trace) Trace(id, slot, "landing skipped: muted");
                return;
            }
            auto* descriptor = impacts[choice - 1];
            auto* audio = RE::BSAudioManager::GetSingleton();
            RE::BSSoundHandle hit;
            bool ok = audio && descriptor && descriptor->soundDescriptor && audio->GetSoundHandle(hit, descriptor);
            if (ok) {
                hit.SetPosition(player.GetPosition());
                hit.SetObjectToFollow(player.Get3D());
                hit.SetVolume(gain);
                ok = hit.Play();
            }
            if (!ok) {
                if (hit.IsValid()) hit.Stop();
                if (!Data().landingAlarm) {
                    Data().landingAlarm = true;
                    Alarm(id, fmt::format("landing failed | choice={} | {}", choice,
                        descriptor && descriptor->soundDescriptor ? "audio playback unavailable" : "missing sound descriptor"));
                }
                return;
            }
            slot.landing.quietUntil = now + 0.15;
            if (slot.trace && MME::Diagnostics::Enabled()) Trace(id, slot, fmt::format("landing played | choice={} | gain={} | hit={} | renewal overdue={}",
                choice, gain, hit.soundID, now >= slot.lease));
        }
        void Reconcile(RE::FormID id, Slot& slot, double now, bool step)
        {
            auto actor = slot.actor.get();
            if (!actor || now >= Expiry(slot.lease, slot.HasLanding()) || !Allowed(actor.get())) {
                slot.landing = {};
                Stop(id, slot, "stop: lifecycle/eligibility");
                slot.motion = {};
                slot.footstep = -1e20;
                return;
            }
            const auto* state = actor->AsActorState();
            const bool air = actor->IsInMidair();
            if (slot.HasLanding()) {
                const auto* controls = RE::ControlMap::GetSingleton();
                if (!controls || !controls->IsMovementControlsEnabled()) {
                    slot.landing = {};
                    Stop(id, slot, "stop: movement disabled");
                    return;
                }
                const bool wasAir = slot.landing.airborne;
                const bool landed = slot.landing.Update(air, actor->GetPosition().z, now);
                if (landed) PlayLanding(*actor, slot, now);
                else if (slot.trace && !air && wasAir) Trace(id, slot, "landing skipped: short step or interrupted jump");
            }
            if (air || now < slot.landing.quietUntil || now >= slot.lease) {
                Stop(id, slot, now >= slot.lease ? "stop: permission expired" : "stop: airborne or landing");
                slot.motion = {};
                slot.footstep = -1e20;
                return;
            }
            if (!step && !slot.polling) {
                if (slot.playing && now >= slot.footstep + FootstepHold) Stop(id, slot, "stop: step timeout");
                return;
            }
            const auto& flags = state->actorState1;
            const bool direction = flags.movingForward || flags.movingBack || flags.movingLeft || flags.movingRight;
            auto position = actor->GetPosition();
            const bool motion = slot.motion.Update(position.x, position.y, now, step);
            if (step && direction) slot.footstep = now;
            if (!WantsSound(true, slot.polling, direction, motion, now, slot.footstep, slot.lease)) {
                Stop(id, slot, "stop: stationary/step expired");
                return;
            }
            // The raw run flag stays set when a light stick tilt makes the player walk.
            const int route = Route(slot.base, actor->IsRunning(), state->IsSprinting(), state->IsSneaking());
            if (slot.polling && slot.playing && CheckWalk(slot.base, slot.route, route, state->IsSneaking())) {
                if (step) return; // Only a poll can confirm a new frame.
                if (!slot.checkingWalk) {
                    slot.checkingWalk = true;
                    return;
                }
            }
            slot.checkingWalk = false;
            if (route < 0 || static_cast<std::size_t>(route) >= slot.choices.size()) {
                if (!slot.alarm) { slot.alarm = true; Alarm(id, "invalid movement route/configuration"); }
                Stop(id, slot, "stop: invalid route"); return;
            }
            const int choice = slot.choices[route];
            const float gain = state->IsSneaking() ? slot.sneakGains[route] : slot.gains[route];
            if (slot.route != route) {
                slot.route = route;
                if (slot.trace && MME::Diagnostics::Enabled()) Trace(id, slot, fmt::format("route={} | base={} | choice={} | gain={}", route, slot.base, choice, gain));
            }
            if (choice == 0 || gain <= 0) { Stop(id, slot, "stop: muted"); return; }
            if (slot.playing && slot.choice != choice) Stop(id, slot, "stop: route changed");
            if (!slot.playing) {
                auto* sound = LookupSound(choice);
                auto* audio = RE::BSAudioManager::GetSingleton();
                bool ok = audio && sound && sound->descriptor &&
                    audio->GetSoundHandle(slot.sound, sound->descriptor);
                if (ok) {
                    slot.sound.SetPosition(position);
                    slot.sound.SetObjectToFollow(actor->Get3D());
                    slot.sound.SetVolume(gain);
                    ok = slot.sound.Play();
                }
                if (!ok) {
                    slot.sound.Stop();
                    if (!slot.alarm) Alarm(id, "start failed: descriptor/handle/play unavailable");
                    slot.alarm = true;
                    return;
                }
                slot.alarm = false;
                slot.playing = true;
                slot.choice = choice;
                Trace(id, slot, "start");
            } else slot.sound.SetVolume(gain);
        }
        // Sample only nearby Maids on the existing movement timer. One event per reaction.
        void CheckImpacts(State& state, double now, std::unique_lock<std::mutex>& guard)
        {
            if (state.maids.empty() || now < state.impactDue) return;
            state.impactDue = now + 0.12;
            if (now >= state.impactExpiry) { state.maids.clear(); return; }
            const auto epoch = state.generation;
            std::vector<std::pair<RE::FormID, ImpactWatch>> samples(state.maids.begin(), state.maids.end());
            guard.unlock();
            auto* ui = RE::UI::GetSingleton();
            for (auto& [id, watch] : samples) {
                if (!ui || ui->GameIsPaused()) break;
                auto actor = watch.actor.get();
                if (!actor || !actor->Is3DLoaded() || actor->IsDead()) continue;
                auto* posture = actor->AsActorState();
                if (!posture) continue;
                const auto knock = posture->GetKnockState();
                const bool thrown = knock == RE::KNOCK_STATE_ENUM::kOut || knock == RE::KNOCK_STATE_ENUM::kOutLeadIn ||
                    knock == RE::KNOCK_STATE_ENUM::kExplode || knock == RE::KNOCK_STATE_ENUM::kExplodeLeadIn;
                const bool stagger = posture->IsStaggered() || actor->IsStaggering();
                if (!thrown && !stagger) {
                    if (knock == RE::KNOCK_STATE_ENUM::kNormal) watch.reacting = false;
                    continue;
                }
                if (watch.reacting) continue;
                float magnitude = 0;
                actor->GetGraphVariableFloat("staggerMagnitude", magnitude);
                if (!thrown && !(magnitude >= 0.5f)) continue;
                watch.reacting = true;
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent event{ RE::BSFixedString("MMEExtensions_MilkImpact"),
                        RE::BSFixedString(thrown ? "knockback" : "stagger"), magnitude, actor.get() };
                    source->SendEvent(&event);
                }
            }
            guard.lock();
            if (state.generation != epoch) return;
            for (const auto& [id, watch] : samples) {
                if (auto it = state.maids.find(id); it != state.maids.end()) it->second.reacting = watch.reacting;
            }
        }

        double GameSeconds()
        {
            auto* vm = RE::SkyrimVM::GetSingleton();
            if (!vm) return 0;
            auto& runtime = vm->GetVMRuntimeData();
            const RE::BSSpinLockGuard timeLock(runtime.currentVMTimeLock);
            return runtime.currentVMMenuModeTime * 0.001;
        }

        void CleanupSpills(State& state, bool reset)
        {
            const double now = reset ? 0 : GameSeconds();
            std::erase_if(state.puddles, [now, reset](const auto& item) {
                const auto& spill = item.second;
                auto* parent = spill.model->parent;
                if (!reset && parent && now < spill.end) return false;
                if (parent) parent->DetachChild(spill.model.get());
                if (spill.trace) SKSE::log::info("[MME Leaks] puddle cleared | actor={:08X}", item.first);
                return true;
            });
        }

        // Worker does not touch the engine. At most one timer task is outstanding.
        void Worker()
        {
            auto& data = Data();
            std::unique_lock lock(data.mutex);
            for (;;) {
                double deadline = 1e30;
                const double now = Now();
                for (const auto& [id, slot] : data.actors) {
                    (void)id;
                    deadline = std::min(deadline, slot.playing ? slot.lease : Expiry(slot.lease, slot.HasLanding()));
                    if (slot.polling || slot.HasLanding()) deadline = std::min(deadline, slot.nextPoll);
                    else if (slot.playing) deadline = std::min(deadline, slot.footstep + FootstepHold);
                }
                if (!data.maids.empty()) deadline = std::min(deadline, data.impactDue);
                if (!data.puddles.empty()) deadline = std::min(deadline, data.cleanupDue);
                if (data.pending || (data.actors.empty() && data.maids.empty() && data.puddles.empty())) { data.wake.wait(lock); continue; }
                if (data.wake.wait_for(lock, std::chrono::duration<double>(std::max(0.001, deadline - now))) != std::cv_status::timeout) continue;
                data.pending = true;
                const auto epoch = data.generation;
                lock.unlock();
                SKSE::GetTaskInterface()->AddTask([epoch] {
                    auto& state = Data();
                    std::unique_lock guard(state.mutex);
                    if (epoch != state.generation) return;
                    const double current = Now();
                    if (!state.puddles.empty() && current >= state.cleanupDue) {
                        CleanupSpills(state, false);
                        state.cleanupDue = current + 0.5;
                    }
                    CheckImpacts(state, current, guard);
                    if (epoch != state.generation) return;
                    for (auto it = state.actors.begin(); it != state.actors.end();) {
                        auto& slot = it->second;
                        if (current >= slot.lease) Stop(it->first, slot, "stop: permission expired");
                        if (current >= Expiry(slot.lease, slot.HasLanding())) {
                            if (slot.trace && slot.HasLanding()) Trace(it->first, slot, "landing suspended: player check overdue");
                            it = state.actors.erase(it);
                        } else {
                            if ((slot.polling || slot.HasLanding()) && current >= slot.nextPoll) {
                                Reconcile(it->first, slot, current, false);
                                slot.nextPoll = current + (slot.landing.airborne || slot.checkingWalk ? 0.008 : 0.05);
                            }
                            else if (!slot.polling && slot.playing && current >= slot.footstep + FootstepHold)
                                Stop(it->first, slot, "stop: step timeout");
                            ++it;
                        }
                    }
                    state.pending = false;
                    state.wake.notify_one();
                });
                lock.lock();
            }
        }
        class Footsteps final : public RE::BSTEventSink<RE::BGSFootstepEvent>
        {
            RE::BSEventNotifyControl ProcessEvent(const RE::BGSFootstepEvent* event,
                RE::BSTEventSource<RE::BGSFootstepEvent>*) override
            {
                if (!event) return RE::BSEventNotifyControl::kContinue;
                auto& data = Data();
                std::scoped_lock lock(data.mutex);
                // Match weak handles without resolving actor pointers on this event thread.
                for (auto& [id, slot] : data.actors) {
                    if (slot.actor != event->actor) continue;
                    if (slot.stepPending) break;
                    slot.stepPending = true;
                    const auto epoch = data.generation;
                    SKSE::GetTaskInterface()->AddTask([id, epoch] {
                        auto& state = Data();
                        std::scoped_lock guard(state.mutex);
                        auto it = state.actors.find(id);
                        if (epoch == state.generation && it != state.actors.end()) {
                            it->second.stepPending = false;
                            Reconcile(id, it->second, Now(), true);
                            state.wake.notify_one();
                        }
                    });
                    break;
                }
                return RE::BSEventNotifyControl::kContinue;
            }
        };
    }
    std::int32_t APIVersion(RE::StaticFunctionTag*) { return 4; }
    std::vector<std::int32_t> SoundIDs(RE::StaticFunctionTag*) {
        std::vector<std::int32_t> ids{0}; for (const auto& row : Registry()) ids.push_back(row.entry.id); return ids;
    }
    std::vector<std::int32_t> SoundIDsForPace(RE::StaticFunctionTag*, std::int32_t pace) {
        std::vector<std::int32_t> ids{0};
        constexpr std::string_view prefixes[]{"slow_", "fast_", "faster_"};
        if (pace < 0 || pace >= 3) return ids;
        for (const auto& row : Registry()) {
            if (std::string_view(row.entry.key).starts_with(prefixes[pace])) ids.push_back(row.entry.id);
        }
        return ids;
    }
    std::vector<std::string> SoundNames(RE::StaticFunctionTag*) {
        std::vector<std::string> names{"Off"}; for (const auto& row : Registry()) names.push_back(row.entry.label); return names;
    }
    std::string SoundName(RE::StaticFunctionTag*, std::int32_t id) {
        if (id == 0) return "Off";
        for (const auto& row : Registry()) if (row.entry.id == id) return row.entry.label;
        return "Unavailable sound";
    }
    RE::TESSound* SoundForm(RE::StaticFunctionTag*, std::int32_t id) { return LookupSound(id); }
    void WatchImpacts(RE::StaticFunctionTag*, std::vector<RE::Actor*> actors)
    {
        auto& data = Data();
        std::scoped_lock lock(data.mutex);
        decltype(data.maids) next;
        for (auto* actor : actors) {
            if (!actor) continue;
            auto id = actor->GetFormID();
            auto it = data.maids.find(id);
            next.emplace(id, ImpactWatch{ actor->GetHandle(), it != data.maids.end() && it->second.reacting });
        }
        data.maids.swap(next);
        data.impactExpiry = Now() + 12;
        data.wake.notify_one();
    }

    // Probe the footprint once. Skip edges, steps and slopes that would leave milk in the air.
    static bool Floor(RE::TESObjectCELL* cell, RE::NiPoint3& point)
    {
        auto* world = cell->GetbhkWorld();
        if (!world) return false;
        const float scale = RE::bhkWorld::GetWorldScale();
        float height = 0;
        for (const auto& offset : { RE::NiPoint3{}, RE::NiPoint3(14,0,0), RE::NiPoint3(-14,0,0),
                                    RE::NiPoint3(0,14,0), RE::NiPoint3(0,-14,0) }) {
            auto start = point + offset;
            start.z += 10;
            RE::bhkPickData hit{};
            hit.rayInput.from = RE::hkVector4(start * scale);
            hit.rayInput.to = RE::hkVector4((start - RE::NiPoint3(0,0,24)) * scale);
            hit.rayInput.filterInfo.SetCollisionLayer(RE::COL_LAYER::kLOS);
            world->PickObject(hit);
            if (!hit.rayOutput.HasHit()) return false;
            const float z = start.z - hit.rayOutput.hitFraction * 24;
            if (offset.x == 0 && offset.y == 0) height = z;
            else if (std::abs(z - height) > 0.75f) return false;
        }
        point.z = height + 1.4f;
        return true;
    }

    // Probe once per spray interval. Back away from a wall so the whole patch fits.
    static bool Endpoint(RE::Actor* caster, float reach, RE::NiPoint3& point)
    {
        auto* world = caster->GetParentCell()->GetbhkWorld();
        if (!world) return false;
        const float scale = RE::bhkWorld::GetWorldScale();
        const auto ray = [world, scale](RE::NiPoint3 start, RE::NiPoint3 end) {
            RE::bhkPickData hit{};
            hit.rayInput.from = RE::hkVector4(start * scale);
            hit.rayInput.to = RE::hkVector4(end * scale);
            hit.rayInput.filterInfo.SetCollisionLayer(RE::COL_LAYER::kLOS);
            world->PickObject(hit);
            return hit.rayOutput.HasHit() ? hit.rayOutput.hitFraction : 1.0f;
        };
        const auto yaw = caster->GetAngleZ(), pitch = caster->GetAngleX();
        RE::NiPoint3 direction(std::sin(yaw)*std::cos(pitch), std::cos(yaw)*std::cos(pitch), -std::sin(pitch));
        if (!Spray::Origin(caster, point)) point.z += 90.f * caster->GetScale();
        const float fraction = ray(point, point + direction * reach);
        point += direction * std::max(0.f, reach * fraction - (fraction < 1.f ? 18.f : 0.f));
        point.z += 4.f;
        const auto down = ray(point, point - RE::NiPoint3(0,0,2048));
        if (down >= 1.f) return false;
        point.z -= down * 2048.f;
        return true;
    }

    // Ordinary leaks keep one patch per actor. Spray trails share a small pool.
    static bool Crowded(const State& state, RE::FormID cell, RE::NiPoint3 point)
    {
        unsigned count = 0;
        for (const auto& [key, spill] : state.puddles) {
            if (key >> 32) ++count;
            if (spill.cell == cell && spill.model->world.translate.GetDistance(point) < 32.f)
                return true;
        }
        return count >= 32;
    }

    static void Place(RE::Actor* actor, float lifetime, bool trace, float reach, bool fx)
    {
        if (!actor || !(lifetime >= 5 && lifetime <= 300)) return;
        auto& data = Data();
        std::scoped_lock lock(data.mutex);
        SKSE::GetTaskInterface()->AddTask([handle = actor->GetHandle(), lifetime, trace, reach, fx, epoch = data.generation] {
            auto target = handle.get();
            if (!target || !target->Is3DLoaded() || target->IsDead() || target->IsInMidair() ||
                target->IsOnMount() || target->AsActorState()->IsSwimming() || !target->GetParentCell()) return;
            auto id = target->GetFormID();
            auto cell = target->GetParentCell()->GetFormID();
            const bool spray = reach >= 0;
            auto& state = Data();
            {
                std::scoped_lock guard(state.mutex);
                if (epoch != state.generation || (!spray && state.puddles.contains(id))) return;
            }
            auto point = target->GetPosition();
            if (reach > 0 && !Endpoint(target.get(), reach, point)) return;
            if (!Floor(target->GetParentCell(), point)) {
                if (trace) SKSE::log::info("[MME Leaks] skipped uneven ground | actor={:08X}", id);
                return;
            }
            // Use the visible world branch, beside the actor so the spill stays on the floor.
            auto* body = target->Get3D(false);
            auto* parent = body ? body->parent : nullptr;
            if (!parent) return;
            RE::NiPointer<RE::NiNode> base;
            if (spray) {
                std::scoped_lock guard(state.mutex);
                if (Crowded(state, cell, point)) return;
            }
            if (fx) RE::BSModelDB::Demand("meshes\\MMEExtensions\\SprayFX.nif", base, {});
            if (!base) RE::BSModelDB::Demand("meshes\\MMEExtensions\\MilkSpill.nif", base, {});
            if (!base) {
                SKSE::log::error("[MME Leaks] puddle model missing | actor={:08X}", id);
                return;
            }
            RE::NiPointer<RE::NiObject> clone(base->Clone());
            if (!clone || !clone->AsNode()) return;
            RE::NiPointer<RE::NiNode> model(clone->AsNode());
            RE::NiTransform placement{};
            placement.translate = point;
            model->local = parent->world.Invert() * placement;
            model->SetAppCulled(false);
            model->GetFlags().set(RE::NiAVObject::Flag::kAlwaysDraw);
            if (auto* surface = model->GetObjectByName(RE::BSFixedString("Milk")))
                surface->GetFlags().set(RE::NiAVObject::Flag::kAlwaysDraw);
            std::scoped_lock guard(state.mutex);
            if (epoch != state.generation) return;
            const std::uint64_t key = spray ? (1ULL << 32) + state.nextDrop++ : id;
            if (state.puddles.contains(key)) return;
            parent->AttachChild(model.get(), true);
            RE::NiUpdateData update{};
            model->Update(update);
            if (trace) SKSE::log::info("[MME Leaks] puddle | actor={:08X} | z={} | seconds={}", id, model->world.translate.z, lifetime);
            if (spray && trace) SKSE::log::info("[Milk Spray] {} x={} y={} fx={}", reach > 0 ? "aim" : "hit", point.x, point.y, fx);
            state.puddles.emplace(key, Spill{ model, GameSeconds() + lifetime, trace, cell });
            state.wake.notify_one();
        });
    }

    void Puddle(RE::StaticFunctionTag*, RE::Actor* actor, float lifetime, bool trace)
    {
        Place(actor, lifetime, trace, -1.f, false);
    }

    void SprayPuddle(RE::StaticFunctionTag*, RE::Actor* actor, float reach, float lifetime, bool fx, bool trace)
    {
        if (reach >= 0 && reach <= 1536.f) Place(actor, lifetime, trace, reach, fx);
    }

    void Initialize()
    {
        static bool initialized = false;
        if (initialized) return;
        initialized = true;
        LoadCatalog();
        static auto* sink = new Footsteps;
        if (auto* source = RE::BGSFootstepManager::GetSingleton()) source->AddEventSink(sink);
        else SKSE::log::error("[MME Movement Native] footstep event source unavailable");
        std::thread(Worker).detach();
    }
    // Renew permission only. Playback, handles and the 3D scene stay on the game thread.
    bool Renew(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t base, std::int32_t landing, bool polling, bool trace)
    {
        if (!actor || (base != 0 && base != 2 && base != 6)) return false;
        auto& state = Data();
        std::scoped_lock guard(state.mutex);
        const auto it = state.actors.find(actor->GetFormID());
        if (it == state.actors.end() || state.pendingAudio.contains(it->first)) return false;
        auto& slot = it->second;
        if (!slot.configured || slot.polling != polling || slot.trace != trace ||
            slot.choices.size() != (landing < 0 ? 9u : 10u) ||
            (landing >= 0 && slot.choices[LandingIndex] != landing) || slot.lease <= Now()) return false;
        slot.base = base;
        slot.lease = Now() + LeaseSeconds;
        if (slot.trace && MME::Diagnostics::Enabled() && ++state.renewals % 50 == 0)
            SKSE::log::info("Movement audio: {} renewed, {} configured", state.renewals, state.configurations);
        return true;
    }
    void Invalidate(RE::StaticFunctionTag*)
    {
        auto& state = Data();
        std::scoped_lock guard(state.mutex);
        ++state.configRevision;
        for (auto& entry : state.actors) entry.second.configured = false;
    }
    void Configure(RE::StaticFunctionTag*, RE::Actor* actor, std::vector<std::int32_t> choices,
        std::vector<float> gains, std::vector<float> sneakGains, std::int32_t base, bool polling, bool trace)
    {
        const auto count = choices.size();
        if (!actor || (count != 6 && count != 9 && count != 10) || gains.size() != count || sneakGains.size() != count ||
            (base != 0 && base != 2 && !(base == 6 && count >= 9))) {
            ConfigurationFailure(actor, "invalid catalog configuration dimensions/base; update scripts and DLL together"); return;
        }
        for (std::size_t i = 0; i < count; ++i) {
            if ((i == LandingIndex && (choices[i] > 4 || actor != RE::PlayerCharacter::GetSingleton())) ||
                choices[i] < 0 || !std::isfinite(gains[i]) || !std::isfinite(sneakGains[i])) {
                ConfigurationFailure(actor, "invalid catalog sound ID/gain"); return;
            }
            gains[i] = std::clamp(gains[i], 0.0F, 1.0F);
            sneakGains[i] = std::clamp(sneakGains[i], 0.0F, 1.0F);
        }
        auto handle = actor->GetHandle();
        const auto id = actor->GetFormID();
        auto& data = Data();
        std::scoped_lock lock(data.mutex);
        const auto epoch = data.generation;
        ++data.pendingAudio[id];
        SKSE::GetTaskInterface()->AddTask([handle, id, epoch, choices, gains, sneakGains, base, polling, trace, revision = data.configRevision] {
            auto& state = Data();
            std::scoped_lock guard(state.mutex);
            if (epoch != state.generation) return;
            if (--state.pendingAudio[id] == 0) state.pendingAudio.erase(id);
            if (revision != state.configRevision) return;
            if (!state.actors.contains(id) && state.actors.size() >= MaxActors) return;
            auto& slot = state.actors[id];
            if (slot.polling != polling) {
                Stop(id, slot, "stop: polling mode changed");
                slot.motion = {};
                slot.footstep = -1e20;
            }
            if (trace && MME::Diagnostics::Enabled() && !state.catalogReported) {
                state.catalogReported = true;
                Slot report; report.trace = true;
                Trace(id, report, fmt::format("catalog ready | sounds={} | API=4", Registry().size()));
            }
            if (choices.size() <= LandingIndex || choices[LandingIndex] == 0) {
                slot.landing = {};
            } else if (!slot.HasLanding()) {
                // A jump may start before the first scheduled check after enabling sound.
                auto player = handle.get();
                if (player && Allowed(player.get()) && !player->IsInMidair())
                    slot.landing.Update(false, player->GetPosition().z, Now());
            }
            if (trace) ++state.configurations;
            slot.configured = true;
            slot.actor = handle; slot.choices = choices; slot.gains = gains;
            slot.sneakGains = sneakGains; slot.base = base; slot.polling = polling; slot.trace = trace;
            slot.lease = Now() + LeaseSeconds;
            if (slot.nextPoll <= 0) slot.nextPoll = Now() + 0.05;
            // Event-only footsteps still require a real step. Landings work in either mode.
            state.wake.notify_one();
        });
    }
    void Remove(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        if (!actor) return;
        const auto id = actor->GetFormID();
        auto& data = Data();
        std::scoped_lock lock(data.mutex);
        const auto epoch = data.generation;
        ++data.pendingAudio[id];
        SKSE::GetTaskInterface()->AddTask([id, epoch] {
            auto& state = Data(); std::scoped_lock guard(state.mutex);
            if (epoch != state.generation) return;
            if (--state.pendingAudio[id] == 0) state.pendingAudio.erase(id);
            auto it = state.actors.find(id);
            if (it == state.actors.end()) return;
            Stop(id, it->second, "stop: Papyrus eligibility withdrawn");
            state.actors.erase(it); state.wake.notify_one();
        });
    }
    std::int32_t Instance(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        if (!actor) return -1;
        auto& data = Data(); std::scoped_lock lock(data.mutex);
        auto it = data.actors.find(actor->GetFormID());
        return it != data.actors.end() && it->second.playing ? static_cast<std::int32_t>(it->second.sound.soundID) : -1;
    }
    void Pause()
    {
        auto& data = Data(); std::scoped_lock lock(data.mutex);
        for (auto& [id, slot] : data.actors) {
            slot.landing = {};
            Stop(id, slot, "stop: menu/lifecycle event"); slot.motion = {}; slot.footstep = -1e20;
        }
    }
    void Reset()
    {
        Pause();
        auto& data = Data(); std::scoped_lock lock(data.mutex);
        data.maids.clear(); CleanupSpills(data, true); data.impactDue = 0;
        data.pendingAudio.clear();
        data.configurations = data.renewals = 0;
        ++data.generation; data.landingAlarm = false; data.configAlarms.clear(); data.actors.clear(); data.pending = false; data.wake.notify_one();
    }
}
