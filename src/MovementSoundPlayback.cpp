#include "../include/MovementSoundPlayback.h"
#include "../include/MovementPlaybackPolicy.h"
#include "../include/MovementSoundCatalog.h"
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
            bool checkingWalk = false;
            bool polling = true, trace = false, playing = false, alarm = false, stepPending = false;
        };
        struct State
        {
            std::mutex mutex;
            std::condition_variable wake;
            std::unordered_map<RE::FormID, Slot> actors;
            std::unordered_set<RE::FormID> configAlarms;
            std::uint64_t generation = 0;
            bool pending = false, catalogReported = false, landingAlarm = false;
        };
        State& Data() { static auto* value = new State; return *value; }
        void Trace(RE::FormID id, const Slot& slot, std::string_view action)
        {
            if (!slot.trace) return;
            if (slot.sound.IsValid())
                SKSE::log::info("[MME Movement Native] actor={:08X} | {} | instance={}", id, action, slot.sound.soundID);
            else
                SKSE::log::info("[MME Movement Native] actor={:08X} | {}", id, action);
            if (auto* source = SKSE::GetModCallbackEventSource()) {
                const SKSE::ModCallbackEvent event{ "MMEExtensions_MovementAudioTrace",
                    std::string(action) + " | actor=" + std::to_string(id), 0.0F, nullptr };
                source->SendEvent(&event);
            }
        }
        void Alarm(RE::FormID id, std::string_view reason)
        {
            SKSE::log::error("[MME Movement Native] actor={:08X} | {}", id, reason);
            if (auto* source = SKSE::GetModCallbackEventSource()) {
                const SKSE::ModCallbackEvent event{ "MMEExtensions_MovementAudioAlarm",
                    std::string(reason) + " | actor=" + std::to_string(id), 0.0F, nullptr };
                source->SendEvent(&event);
            }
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
            if (slot.trace) Trace(id, slot, fmt::format("landing played | choice={} | gain={} | hit={} | renewal overdue={}",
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
                Trace(id, slot, fmt::format("route={} | base={} | choice={} | gain={}", route, slot.base, choice, gain));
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
                if (data.pending || data.actors.empty()) { data.wake.wait(lock); continue; }
                if (data.wake.wait_for(lock, std::chrono::duration<double>(std::max(0.001, deadline - now))) != std::cv_status::timeout) continue;
                data.pending = true;
                const auto epoch = data.generation;
                lock.unlock();
                SKSE::GetTaskInterface()->AddTask([epoch] {
                    auto& state = Data();
                    std::scoped_lock guard(state.mutex);
                    if (epoch != state.generation) return;
                    const double current = Now();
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
    std::int32_t APIVersion(RE::StaticFunctionTag*) { return 3; }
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
        SKSE::GetTaskInterface()->AddTask([handle, id, epoch, choices, gains, sneakGains, base, polling, trace] {
            auto& state = Data();
            std::scoped_lock guard(state.mutex);
            if (epoch != state.generation) return;
            if (!state.actors.contains(id) && state.actors.size() >= MaxActors) return;
            auto& slot = state.actors[id];
            if (slot.polling != polling) {
                Stop(id, slot, "stop: polling mode changed");
                slot.motion = {};
                slot.footstep = -1e20;
            }
            if (trace && !state.catalogReported) {
                state.catalogReported = true;
                Slot report; report.trace = true;
                Trace(id, report, fmt::format("catalog ready | sounds={} | API=3", Registry().size()));
            }
            if (choices.size() <= LandingIndex || choices[LandingIndex] == 0) {
                slot.landing = {};
            } else if (!slot.HasLanding()) {
                // A jump may start before the first scheduled check after enabling sound.
                auto player = handle.get();
                if (player && Allowed(player.get()) && !player->IsInMidair())
                    slot.landing.Update(false, player->GetPosition().z, Now());
            }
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
        SKSE::GetTaskInterface()->AddTask([id, epoch] {
            auto& state = Data(); std::scoped_lock guard(state.mutex);
            auto it = state.actors.find(id);
            if (epoch != state.generation || it == state.actors.end()) return;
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
        ++data.generation; data.landingAlarm = false; data.configAlarms.clear(); data.actors.clear(); data.pending = false; data.wake.notify_one();
    }
}
