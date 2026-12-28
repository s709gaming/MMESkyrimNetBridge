#include "../include/MilkSurvival.h"
#include "../include/ToolBridge.h"
#include <RE/B/BSAudioManager.h>
#include <RE/B/BGSSoundDescriptorForm.h>
#include <RE/T/TESObjectMISC.h>
#include "../include/FittingReply.h"
#include "../include/FollowerTrade.h"
#include "../include/BottleTrade.h"
#include "../include/MilkFXTriggers.h"
#include "../include/MilkFXObserver.h"
#include "../include/MilkSpray.h"
#include "../include/MilkCover.h"
#include "../include/MilkCombat.h"
#include "../include/MilkSpellPower.h"
#include "../include/MilkMagicRoom.h"
#include "../include/ArousalFramework.h"
#include "../include/PromptRefreshGate.h"
#include "../include/SmartNarration.h"
#include "../include/ArmorEventGate.h"
#include "../include/CreationEffects.h"
#include "../include/MimicSafety.h"
#include "../include/ActorPreparation.h"
#include "../include/PatronEncounters.h"
#include "../include/ShoutTargeting.h"
#include "../include/MilkFullnessNative.h"
#include "../include/PlayerMilkBar.h"
#include "../include/MovementSoundPlayback.h"
#include "../include/DwemerAttachmentRegistry.h"
#include <SKSE/SKSE.h>
#include "../include/LockProtection.h"
#include "../include/Localization.h"

#include <RE/P/PlayerCharacter.h>
#include <RE/P/ProcessLists.h>
#include <RE/P/PackUnpackImpl.h>
#include <RE/A/ActiveEffect.h>
#include <RE/B/BGSActorCellEvent.h>
#include <RE/B/BGSKeyword.h>
#include <RE/B/BGSLocation.h>
#include <RE/C/Calendar.h>
#include <RE/C/ContainerMenu.h>
#include <RE/E/EffectSetting.h>
#include <RE/M/MenuOpenCloseEvent.h>
#include <RE/S/SkyrimVM.h>
#include <RE/M/MenuTopicManager.h>
#include <RE/M/Misc.h>
#include <RE/N/NativeFunction.h>
#include <RE/F/FunctionArguments.h>
#include <RE/I/IStackCallbackFunctor.h>
#include <RE/O/ObjectTypeInfo.h>
#include <cmath>
#include <algorithm>
#include <mutex>
#include <fstream>
#include <nlohmann/json.hpp>
#include <filesystem>
#include <stdexcept>
#include "NarrationEditor.h"

namespace MME::Feeding
{
    RE::BSFixedString Inspect(RE::StaticFunctionTag*, RE::BSFixedString, bool, bool, RE::Actor*, RE::Actor*, bool);
}
#include "../include/MaidMorphValidation.h"
#include <RE/S/ScriptEventSourceHolder.h>
#include <RE/T/TESFile.h>
#include <RE/T/TESForm.h>
#include <RE/T/TESDataHandler.h>
#include <RE/T/TESFaction.h>
#include <RE/T/TESCondition.h>
#include <RE/P/PackageLocation.h>
#include <RE/T/TESGlobal.h>
#include <RE/T/TESObjectARMO.h>
#include <RE/T/TESActorLocationChangeEvent.h>
#include <RE/T/TESActivateEvent.h>
#include <RE/T/TESActiveEffectApplyRemoveEvent.h>
#include <RE/T/TESLoadGameEvent.h>
#include <RE/T/TESMagicEffectApplyEvent.h>
#include <RE/T/TESObjectCONT.h>
#include <RE/T/TESEquipEvent.h>
#include <RE/T/TESTopic.h>
#include <RE/T/TESTopicInfo.h>
#include <RE/T/TESSleepStopEvent.h>
#include <RE/T/TESCombatEvent.h>
#include <RE/T/TESWaitStopEvent.h>
#include <RE/U/UI.h>

#include <spdlog/sinks/base_sink.h>
#include <spdlog/details/null_mutex.h>
#include "../include/Diagnostics.h"
#include "../include/NativeRegression.h"

#include <chrono>
#include "../include/DialogueTrace.h"
#include <atomic>
#include <unordered_set>
#include <unordered_map>

namespace
{
    // ------------------------------------------------------------------------
    // Native/Papyrus boundary contracts
    // ------------------------------------------------------------------------
    // The DLL observes engine events and publishes load-order-independent form
    // identity (source filename + local FormID). Gameplay decisions stay in
    // Papyrus. These event names are therefore a stable cross-language API.
    constexpr auto kLifecycleEvent = "MMEExtensions_Lifecycle";
    constexpr auto kMMEEffectEvent = "MMEExtensions_MMEEffectApplied";
    constexpr auto kMMEEffectRemovedEvent = "MMEExtensions_MMEEffectRemoved";
    constexpr auto kCreationApplied = "MMEExtensions_CreationApplied";
    constexpr auto kCreationRemoved = "MMEExtensions_CreationRemoved";
    MME::CreationEffects gCreationEffects;
    constexpr auto kPotionEvent = "MMEExtensions_PotionConsumed";
    constexpr auto kArmorEvent = "MMEExtensions_ArmorEquipped";
    constexpr auto kArmorUnequippedEvent = "MMEExtensions_ArmorUnequipped";
    constexpr auto kDungeonBossChestEvent = "MMEExtensions_DungeonBossChestActivated";
    constexpr auto kDungeonRegularChestEvent = "MMEExtensions_DungeonRegularChestActivated";
    constexpr auto kInnPalaceEnteredEvent = "MMEExtensions_InnPalaceEntered";
    constexpr auto kInnPalaceExitedEvent = "MMEExtensions_InnPalaceExited";
    // Audio IDs are session-local and must never be trusted after loading a
    // save. Seed per process, then advance before every load/new game.
    std::atomic<std::uint32_t> gMovementSlapSession{
        static_cast<std::uint32_t>(std::chrono::steady_clock::now().time_since_epoch().count()) & 0x7FFFFFFFU };

    std::int32_t GetMovementSlapSession(RE::StaticFunctionTag*)
    {
        return static_cast<std::int32_t>(gMovementSlapSession.load() & 0x7FFFFFFFU);
    }

    // One main-thread snapshot avoids a separate Papyrus frame per engine read.
    // Bit 0 is a successful read. Missing or mismatched DLLs must fail closed.
    std::int32_t FollowerFacts(RE::StaticFunctionTag*, RE::Actor* actor, bool joining)
    {
        auto* data = RE::TESDataHandler::GetSingleton();
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!actor || !data || !player || actor == player) return 0;
        const auto member = [&](RE::FormID id, std::string_view file) {
            auto* faction = data->LookupForm<RE::TESFaction>(id, file);
            return faction && actor->GetFactionRank(faction, false) >= 0;
        };
        int facts = 1;
        if (actor->IsPlayerTeammate() || member(0x5C84E, "Skyrim.esm") || member(0xBD738, "Skyrim.esm"))
            facts |= 2;
        constexpr auto nff = "nwsFollowerFramework.esp";
        if (member(0x016EB3, nff))
            facts |= 4;
        else if (member(0x0750ED, nff) || member(0x016EB1, nff))
            facts |= 256;

        // A casual companion can have a follow alias without being a teammate.
        // Inspect this NPC's aliases, never the whole Sever Actions pool.
        constexpr auto sever = "SeverActions.esp";
        auto* pool = data->LookupForm<RE::TESQuest>(0x16A78D, sever);
        auto* vanilla = data->LookupForm<RE::TESQuest>(0x750BA, "Skyrim.esm");
        const bool nffInstalled = data->LookupForm<RE::TESQuest>(0x434F, nff) != nullptr;
        // NFF can restore its movement alias after a dismissal during load.
        // Only check the package quests when the faction didn't already tell us.
        const bool checkPacks = nffInstalled && !(facts & (4 | 256));
        auto* normal = checkPacks ? data->LookupForm<RE::TESQuest>(0x019662, nff) : nullptr;
        auto* high = checkPacks ? data->LookupForm<RE::TESQuest>(0x23F35A, nff) : nullptr;
        auto* veryHigh = checkPacks ? data->LookupForm<RE::TESQuest>(0x241AF5, nff) : nullptr;
        auto* serana = checkPacks ? data->LookupForm<RE::TESQuest>(0x14C8F1, nff) : nullptr;
        if (auto* list = actor->extraList.GetByType<RE::ExtraAliasInstanceArray>()) {
            RE::BSReadLockGuard guard(list->lock);
            for (auto* entry : list->aliases) {
                if (!entry || !entry->alias) continue;
                if (pool && entry->quest == pool) facts |= 64;
                if (checkPacks && entry->quest && (entry->quest == normal || entry->quest == high ||
                    entry->quest == veryHigh || entry->quest == serana)) facts |= 256;
                if (vanilla && entry->quest == vanilla) {
                    // NFF extends DialogueFollower. Alias 1 is the animal slot.
                    auto id = entry->alias->aliasID;
                    if (nffInstalled && id >= 2 && id <= 11) facts |= 4;
                    if (id == 0) facts |= 1024;
                }
            }
        }
        if (pool) {
            if (auto* package = actor->GetCurrentPackage(); package &&
                (package == data->LookupForm<RE::TESPackage>(0x16567C, sever) ||
                 package == data->LookupForm<RE::TESPackage>(0x155C93, sever) ||
                 package == data->LookupForm<RE::TESPackage>(0x0EB707, sever)))
                facts |= 64;
        }
        constexpr auto enhanced = "TDF Enhanced Prostitution.esp";
        auto* marker = data->LookupForm<RE::SpellItem>(0x005E88, "SexLab TDF Aggressive Prostitution.esp");
        if ((marker && actor->HasSpell(marker)) || member(0xC0B, enhanced) || member(0xC0C, enhanced))
            facts |= 8;
        if (joining) {
            auto* state = actor->AsActorState();
            if (!state || state->GetLifeState() != RE::ACTOR_LIFE_STATE::kAlive ||
                state->GetSitSleepState() >= RE::SIT_SLEEP_STATE::kWantToSleep ||
                actor->IsDisabled() || !actor->Is3DLoaded() || actor->IsInCombat() ||
                actor->IsOnMount() || actor->GetCurrentScene() || actor->IsHostileToActor(player))
                facts |= 16;
            if (state && state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal)
                facts |= 512;
            if (actor->GetParentCell() != player->GetParentCell())
                facts |= 32;
            if (actor->GetPosition().GetDistance(player->GetPosition()) > 300.0F)
                facts |= 128;
        }
        return facts;
    }

    // One read per dashboard row. Orders still recheck the actor when clicked.
    // Escape one field in a single pass, including names with quotes or newlines.
    std::string RosterText(RE::StaticFunctionTag*, std::string value)
    {
        const auto encoded = nlohmann::json(value).dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);
        return encoded.substr(1, encoded.size() - 2);
    }

    // A saved reference may disappear while a nearby scan is running.
    bool BodyMaid(RE::StaticFunctionTag*, RE::Actor* actor, RE::TESFaction* faction, bool hasLevel)
    {
        return actor && !actor->IsDeleted() && (hasLevel || (faction && actor->IsInFaction(faction)));
    }

    std::int32_t RosterFacts(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !actor || actor->IsDeleted() || actor->IsChild()) return 0;
        int facts = 1;
        if (actor->IsDead() || actor->IsDisabled()) facts |= 2;
        if (!actor->Is3DLoaded()) facts |= 4;
        if (actor->IsInCombat()) facts |= 8;
        // A street can cross several cells. Only a door or another world separates orders.
        const auto* cell = actor->GetParentCell();
        const auto* here = player->GetParentCell();
        if (!cell || !here || (cell != here && (cell->IsInteriorCell() || here->IsInteriorCell() ||
            !player->GetWorldspace() || player->GetWorldspace() != actor->GetWorldspace())))
            facts |= 16;
        if (actor->GetPosition().GetDistance(player->GetPosition()) > 2000.0F) facts |= 32;
        return facts;
    }

    // Use the same unpaused millisecond clock as Papyrus Wait. A long pause
    // cannot free an actor while their particle system is frozen.
    bool SetMilkBlastSpeed(RE::StaticFunctionTag*, int speed)
    {
        if (speed < 100 || speed > 5000 || speed % 100) return false;
        auto* bolt = RE::TESDataHandler::GetSingleton()->LookupForm<RE::BGSProjectile>(0x82B, "MMESprayTest.esp");
        if (!bolt) return false;
        bolt->data.speed = static_cast<float>(speed);
        SKSE::log::info("[Milk Jet] projectile speed={}", speed);
        return true;
    }

    float MilkLeakTime(RE::StaticFunctionTag*)
    {
        auto* vm = RE::SkyrimVM::GetSingleton();
        if (!vm) return 0.0F;
        auto& data = vm->GetVMRuntimeData();
        const RE::BSSpinLockGuard lock(data.currentVMTimeLock);
        return static_cast<float>(data.currentVMMenuModeTime) * 0.001F;
    }

    std::int32_t CheckMilkCast(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool pose, bool trace)
    {
        if (!MME::Spray::WaterSafe(caster, target)) return -2;
        return pose ? MME::Spray::NpcPose(caster, trace) : 1;
    }

    std::int32_t MilkCastReady(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool held, bool checkPose, bool trace)
    {
        return MME::Combat::Ready(caster, target, held, checkPose, trace);
    }

    bool MilkNeedsAid(RE::StaticFunctionTag*, RE::Actor* player, RE::Actor* caster, std::vector<RE::Actor*> room, float threshold)
    {
        return MME::Combat::NeedsAid(player, caster, std::move(room), threshold);
    }

    float MilkSpellPower(RE::StaticFunctionTag*, std::int32_t level, std::int32_t maid, float baseValue,
        std::int32_t perLevel, std::int32_t perMaid)
    {
        return MME::Combat::SpellPower(level, maid, baseValue, perLevel, perMaid);
    }

    std::int32_t MilkVolleyLimit(RE::StaticFunctionTag*, std::int32_t mode, std::int32_t limit, std::int32_t spent, float remaining, float cost, bool budgetEnabled)
    {
        return MME::Combat::Allow(mode, limit, spent, remaining, cost, budgetEnabled);
    }

    std::int32_t StartMilkVolley(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* enemy, std::int32_t maxShots, float damage, bool silly, bool trace, float sprayReach, bool pressure, float interval)
    {
        return MME::Combat::Start(caster, enemy, maxShots, damage, silly, trace, sprayReach, pressure, interval);
    }

    std::int32_t MilkVolleyResult(RE::StaticFunctionTag*, std::int32_t ticket, bool cancel)
    {
        return MME::Combat::Result(ticket, cancel);
    }

    void AimMilkStream(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target)
    {
        MME::Spray::AimStream(caster, target);
    }

    void MilkShotBlocked(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool trace)
    {
        MME::Cover::Blocked(caster, target, MilkLeakTime(nullptr), trace);
    }

    void ClearMilkCover(RE::StaticFunctionTag*, RE::Actor* caster)
    {
        MME::Cover::Clear(caster);
    }

    // Separate from prompt refreshes. A concurrent leak request is dropped, never replayed.
    MME::PromptRefresh::Gate gMilkLeakGate;
    std::int32_t BeginMilkLeak(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        auto* ui = RE::UI::GetSingleton();
        if (!ui || ui->GameIsPaused()) return 0;
        return gMilkLeakGate.Begin(actor ? actor->GetFormID() : 0, gMovementSlapSession.load());
    }
    void EndMilkLeak(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t token)
    {
        gMilkLeakGate.End(actor ? actor->GetFormID() : 0, token, gMovementSlapSession.load(), false);
    }

    MME::SmartNarration::Gate gSmartNarration;
    std::int32_t OfferSmartNarration(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t priority)
    {
        return gSmartNarration.Offer(actor ? actor->GetFormID() : 0, priority);
    }
    bool ClaimSmartNarration(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t ticket)
    {
        return actor && gSmartNarration.Claim(actor->GetFormID(), ticket);
    }
    void FinishSmartNarration(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t ticket, bool accepted)
    {
        if (actor) gSmartNarration.Finish(actor->GetFormID(), ticket, accepted);
    }

    // One room at a time. The controller keeps outstanding deadlines and event requests.
    MME::PromptRefresh::Gate gNearbyScanGate;
    MME::PromptRefresh::Gate gBodyGate;
    std::int32_t BeginBodyUpdate(RE::StaticFunctionTag*)
    {
        return gBodyGate.Begin(0x14, gMovementSlapSession.load());
    }
    std::int32_t EndBodyUpdate(RE::StaticFunctionTag*, std::int32_t token, bool replay)
    {
        return gBodyGate.End(0x14, token, gMovementSlapSession.load(), replay);
    }
    std::int32_t BeginNearbyScan(RE::StaticFunctionTag*)
    {
        return gNearbyScanGate.Begin(1, gMovementSlapSession.load());
    }
    void EndNearbyScan(RE::StaticFunctionTag*, std::int32_t token)
    {
        gNearbyScanGate.End(1, token, gMovementSlapSession.load(), false);
    }

    MME::PromptRefresh::Gate gPromptRefreshGate;
    std::int32_t BeginActorPromptRefresh(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        return gPromptRefreshGate.Begin(actor ? actor->GetFormID() : 0, gMovementSlapSession.load());
    }
    std::int32_t EndActorPromptRefresh(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t token, bool replay)
    {
        return gPromptRefreshGate.End(actor ? actor->GetFormID() : 0, token, gMovementSlapSession.load(), replay);
    }

    auto& gMasterTraceEnabled = MME::Diagnostics::enabled;

    // One synchronized VM call per paid player hit. Measure the change before
    // regeneration or a different caster can claim it on the next frame.
    std::vector<float> PlayerMilkHit(RE::StaticFunctionTag*, RE::Actor* target,
        float harm, float aid, float units, int session, bool blast, bool trace)
    {
        std::vector<float> result(4);
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (session != GetMovementSlapSession(nullptr) || !player || player->IsDead() ||
            !target || player == target || target->IsDead() || target->IsChild() ||
            target->IsDisabled() || !target->Is3DLoaded() || !(units > 0.f)) return result;

        const bool log = trace && gMasterTraceEnabled.load();
        using Clock = std::chrono::steady_clock;
        const auto start = log ? Clock::now() : Clock::time_point{};
        const bool enemy = target->IsHostileToActor(player) || player->IsHostileToActor(target);
        const float amount = units * (enemy ? harm : aid);
        // Even with damage disabled, a held stream must drop its friendly cue on hostility.
        if (!std::isfinite(amount) || amount < 0.f || (blast && enemy && amount == 0.f)) return result;

        auto* values = target->AsActorValueOwner();
        if (!values) return result;
        constexpr auto health = RE::ActorValue::kHealth;
        const float before = values->GetActorValue(health);
        if (enemy && before <= 0.f) return result;
        result[0] = enemy ? 3.f : (player->IsInCombat() || target->IsInCombat() ? 2.f : 1.f);
        if (enemy && amount > 0.f) {
            // Same source and difficulty adjustment as PO3 DamageActorHealth.
            target->DoDamage(amount, player, false);
        } else if (amount > 0.f) {
            values->RestoreActorValue(health, amount);
        }
        result[1] = before;
        result[2] = values->GetActorValue(health);
        result[3] = amount;
        if (log)
            SKSE::log::info("[Milk Magic] hit spell={} target={:08X} role={} hp={:.3f}/{:.3f} amount={:.3f} applyMs={:.3f}",
                blast ? "Jet" : "Spray", target->GetFormID(), static_cast<int>(result[0]), before, result[2], amount,
                std::chrono::duration<double,std::milli>(Clock::now() - start).count());
        return result;
    }
    MME::ArmorEventGate gArmorEvents;
    MME::CreatureArmorKeywords<RE::BGSKeyword> gCreatureArmor;
    std::atomic_uint32_t gSkippedSkins{0};

    void InitializeCreatureArmor()
    {
        auto* data = RE::TESDataHandler::GetSingleton();
        constexpr auto file = "CreatureFramework.esm";
        if (!data || !data->LookupModByName(file)) {
            return;
        }
        // Validate the name too. An unknown framework version must not hide real equipment.
        auto keyword = [data, file](RE::FormID id, std::string_view name) -> RE::BGSKeyword* {
            auto* key = data->LookupForm<RE::BGSKeyword>(id, file);
            if (key && key->GetFormEditorID() && name == key->GetFormEditorID()) {
                return key;
            }
            SKSE::log::warn("Creature armor: {} not found at {}:{:06X}, leaving its events enabled", name, file, id);
            return nullptr;
        };
        gCreatureArmor.normal = keyword(0x68F5, "CFArmorNormal");
        gCreatureArmor.aroused = keyword(0x68F6, "CFArmorAroused");
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("Creature armor filter: normal={} aroused={}", gCreatureArmor.normal != nullptr, gCreatureArmor.aroused != nullptr);
        }
    }
    std::atomic_uint32_t gSkippedArmorEvents{0};
    std::atomic_int gLastArousalKind{-2};

    // Papyrus already verified the quest cast. OSL attaches a second script
    // derived from the framework, so query the named class directly.
    std::int32_t GetArousalFrameworkKind(RE::StaticFunctionTag*, RE::TESQuest* quest)
    {
        auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
        RE::BSTSmartPointer<RE::BSScript::ObjectTypeInfo> type;
        if (quest && vm) {
            vm->GetScriptObjectTypeNoLoad("slaFrameworkScr", type);
        }
        const auto kind = MME::ClassifyArousalFramework(type.get());
        if (gMasterTraceEnabled.load() && gLastArousalKind.exchange(kind) != kind) {
            const auto* parent = type ? type->GetParent() : nullptr;
            SKSE::log::info("Arousal detector: type={} parent={} kind={}",
                type ? type->GetName() : "<missing>", parent ? parent->GetName() : "<missing>", kind);
        }
        return kind;
    }

    enum class SocialVenueKind : std::uint32_t
    {
        kNone = 0,
        kInn = 1,
        kGuildTavern = 2,
        kJarlResidence = 3,
        kTown = 4
    };

    struct SocialVenue
    {
        RE::BGSLocation* location{ nullptr };
        SocialVenueKind kind{ SocialVenueKind::kNone };
    };

    RE::BGSKeyword* g_locTypeInn = nullptr;
    RE::BGSKeyword* g_locTypeCity = nullptr;
    RE::BGSKeyword* g_locSetDwarvenRuin = nullptr;
    std::unordered_map<RE::FormID, SocialVenueKind> g_socialVenueForms;
    std::unordered_map<RE::FormID, std::chrono::steady_clock::time_point> g_chestActivationTimes;

    void InitializeSocialVenueForms()
    {
        auto* dataHandler = RE::TESDataHandler::GetSingleton();
        if (!dataHandler) {
            SKSE::log::error("social venue forms unavailable: TESDataHandler missing");
            return;
        }

        g_locTypeInn = dataHandler->LookupForm<RE::BGSKeyword>(0x01CB87, "Skyrim.esm");
        g_locTypeCity = dataHandler->LookupForm<RE::BGSKeyword>(0x013168, "Skyrim.esm");
        g_locSetDwarvenRuin = dataHandler->LookupForm<RE::BGSKeyword>(0x0130F0, "Skyrim.esm");
        g_socialVenueForms.clear();
        const auto addVenue = [&](RE::FormID localID, SocialVenueKind kind) {
            if (auto* location = dataHandler->LookupForm<RE::BGSLocation>(localID, "Skyrim.esm")) {
                g_socialVenueForms.insert_or_assign(location->GetFormID(), kind);
            } else {
                SKSE::log::warn("social venue location missing: Skyrim.esm:{:06X}", localID);
            }
        };

        // Public guild/tavern spaces which vanilla does not tag LocTypeInn.
        addVenue(0x01F877, SocialVenueKind::kGuildTavern);  // Jorrvaskr
        addVenue(0x02264A, SocialVenueKind::kGuildTavern);  // Ragged Flagon
        addVenue(0x01F872, SocialVenueKind::kGuildTavern);  // Drunken Huntsman

        // Exact jarl residences avoid the unrelated Castle Dour locations that
        // also carry LocTypeCastle. Parent traversal covers subordinate cells.
        addVenue(0x01F871, SocialVenueKind::kJarlResidence);  // Dragonsreach
        addVenue(0x020086, SocialVenueKind::kJarlResidence);  // Blue Palace
        addVenue(0x0209F2, SocialVenueKind::kJarlResidence);  // Palace of the Kings
        addVenue(0x022646, SocialVenueKind::kJarlResidence);  // Mistveil Keep
        addVenue(0x01F316, SocialVenueKind::kJarlResidence);  // Understone Keep
        addVenue(0x020062, SocialVenueKind::kJarlResidence);  // White Hall
        addVenue(0x01EB9A, SocialVenueKind::kJarlResidence);  // Highmoon Hall
        addVenue(0x0200C9, SocialVenueKind::kJarlResidence);  // Falkreath Jarl's Longhouse
        addVenue(0x01EB7D, SocialVenueKind::kJarlResidence);  // Winterhold Jarl's Longhouse

        if (gMasterTraceEnabled.load()) SKSE::log::info(
            "social venue forms initialized: LocTypeInn={}, LocTypeCity={}, explicit locations={}",
            g_locTypeInn != nullptr, g_locTypeCity != nullptr, g_socialVenueForms.size());
    }

    bool IsInDwarvenRuin(RE::TESObjectREFR* reference)
    {
        if (!reference || !g_locSetDwarvenRuin) {
            return false;
        }
        auto* location = reference->GetCurrentLocation();
        std::unordered_set<RE::FormID> visited;
        for (std::uint32_t depth = 0; location && depth < 16; ++depth) {
            if (!visited.insert(location->GetFormID()).second) {
                break;
            }
            if (location->HasKeyword(g_locSetDwarvenRuin)) {
                return true;
            }
            location = location->parentLoc;
        }
        return false;
    }

    bool IsChestActivationDebounced(RE::TESObjectREFR* chest)
    {
        if (!chest) {
            return true;
        }
        const auto now = std::chrono::steady_clock::now();
        const auto id = chest->GetFormID();
        if (const auto it = g_chestActivationTimes.find(id); it != g_chestActivationTimes.end() &&
            now - it->second < std::chrono::seconds(30)) {
            SKSE::log::debug("dungeon chest activation suppressed by 30-second debounce: ref {:08X}", id);
            return true;
        }
        g_chestActivationTimes[id] = now;
        if (g_chestActivationTimes.size() > 1024) {
            for (auto it = g_chestActivationTimes.begin(); it != g_chestActivationTimes.end();) {
                if (now - it->second >= std::chrono::seconds(30)) {
                    it = g_chestActivationTimes.erase(it);
                } else {
                    ++it;
                }
            }
        }
        return false;
    }

    bool IsCuratedDungeonBossChest(RE::TESBoundObject* baseObject);
    bool IsCuratedDungeonRegularChest(RE::TESBoundObject* baseObject);
    void SendDungeonChestEvent(
        const char* eventName, const char* chestKind, RE::TESObjectREFR* chest,
        RE::Actor* activator, RE::TESBoundObject* baseObject);

    void ProcessOpenedDungeonChest(RE::TESObjectREFR* chest, RE::Actor* activator)
    {
        if (!chest || !activator || chest->IsLocked()) {
            return;
        }
        auto* baseObject = chest->GetBaseObject();
        // Optional developer-room reference only. No AP master or broad custom
        // container classification; Papyrus gates the dedicated event by the
        // existing Dev Quick Start installer flag before doing any gameplay.
        auto* data = RE::TESDataHandler::GetSingleton();
        auto* developerChest = data ? data->LookupForm<RE::TESObjectREFR>(
            0x317E7D, "AlternatePerspective.esp") : nullptr;
        if (developerChest && chest == developerChest) {
            if (!IsChestActivationDebounced(chest)) {
                SendDungeonChestEvent("MMEExtensions_DevMimicChestOpened", "regular", chest, activator, baseObject);
            }
            return;
        }
        if (IsCuratedDungeonBossChest(baseObject)) {
            if (!IsChestActivationDebounced(chest)) {
                SendDungeonChestEvent(kDungeonBossChestEvent, "boss", chest, activator, baseObject);
            }
        } else if (IsCuratedDungeonRegularChest(baseObject)) {
            if (!IsChestActivationDebounced(chest)) {
                SendDungeonChestEvent(kDungeonRegularChestEvent, "regular", chest, activator, baseObject);
            }
        }
    }

    SocialVenue FindSocialVenue(RE::BGSLocation* location)
    {
        // Location parent chains are shallow in vanilla. Bound traversal so a
        // malformed modded cycle can never trap the event sink.
        std::unordered_set<RE::FormID> visited;
        for (std::uint32_t depth = 0; location && depth < 16; ++depth) {
            if (!visited.insert(location->GetFormID()).second) {
                break;
            }
            if (const auto it = g_socialVenueForms.find(location->GetFormID()); it != g_socialVenueForms.end()) {
                return { location, it->second };
            }
            if (g_locTypeInn && location->HasKeyword(g_locTypeInn)) {
                return { location, SocialVenueKind::kInn };
            }
            if (g_locTypeCity && location->HasKeyword(g_locTypeCity)) {
                return { location, SocialVenueKind::kTown };
            }
            location = location->parentLoc;
        }
        return {};
    }

    bool PatronTown(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        auto* loc = actor ? actor->GetCurrentLocation() : nullptr;
        bool town = false;
        for (int depth = 0; loc && depth < 16; ++depth, loc = loc->parentLoc) {
            // A dungeon can belong to the city above it.
            if (loc->HasKeywordString("LocTypeDungeon") || loc->HasKeywordString("LocTypeCave") ||
                loc->HasKeywordString("LocTypeMine") || loc->HasKeywordString("LocTypeDwarvenRuin") ||
                loc->HasKeywordString("LocTypeNordicRuin") || loc->HasKeywordString("LocTypeJail")) return false;
            const auto venue = g_socialVenueForms.find(loc->GetFormID());
            town |= (venue != g_socialVenueForms.end() && venue->second == SocialVenueKind::kJarlResidence) ||
                    loc->HasKeywordString("LocTypeCity") || loc->HasKeywordString("LocTypeTown") ||
                    loc->HasKeywordString("LocTypeSettlement");
        }
        return town;
    }

    void SendSocialVenueEvent(const char* eventName, const SocialVenue& venue)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        if (!source || !venue.location || venue.kind == SocialVenueKind::kNone) {
            return;
        }
        SKSE::ModCallbackEvent event{
            RE::BSFixedString(eventName),
            RE::BSFixedString(""),
            static_cast<float>(venue.kind),
            venue.location
        };
        source->SendEvent(&event);
        if (gMasterTraceEnabled.load()) SKSE::log::info(
            "social venue event sent: {} location {:08X}, kind {}",
            eventName, venue.location->GetFormID(), static_cast<std::uint32_t>(venue.kind));
    }

    bool IsCuratedDungeonBossChest(RE::TESBoundObject* baseObject)
    {
        if (!baseObject || baseObject->GetFormType() != RE::FormType::Container) {
            return false;
        }
        auto* sourceFile = baseObject->GetFile(0);
        if (!sourceFile) {
            return false;
        }

        const auto localID = baseObject->GetLocalFormID();
        const auto filename = sourceFile->GetFilename();
        // Curated from the live vanilla load order. EMPTY templates are omitted;
        // every accepted base is an actual boss/reward container family.
        if (_stricmp(filename.data(), "Skyrim.esm") == 0) {
            switch (localID) {
            case 0x0B1176:  // TreasFalmerChestBossDwarven
            case 0x0774C9:  // TreasOrcChestBoss
            case 0x0774BF:  // TreasGiantChestBoss
            case 0x08EA5D:  // TreasAfflictedChestBoss
            case 0x08B1F1:  // TreasCWSonsChestBossLarge
            case 0x08B1F0:  // TreasCWImperialChestBossLarge
            case 0x08B1E9:  // TreasCWSonsChestBossSmall
            case 0x08B1E8:  // TreasCWImperialChestBossSmall
            case 0x020671:  // TreasDraugrChestBoss
            case 0x020667:  // TreasHagravenChestBoss
            case 0x020664:  // TreasVampireChestBoss
            case 0x020661:  // TreasWerewolfChestBoss
            case 0x02065D:  // TreasWarlockChestBoss
            case 0x02065B:  // TreasFalmerChestBoss
            case 0x020658:  // TreasForswornChestBoss
            case 0x020652:  // TreasDwarvenChestBoss
            case 0x02064F:  // TreasBanditChestBoss
                return true;
            default:
                return false;
            }
        }
        if (_stricmp(filename.data(), "Dawnguard.esm") == 0) {
            return localID == 0x0040A5 ||  // DLC01SC_ChestBoss
                   localID == 0x019DD6;    // DLC01TreasSnowElfChestBoss
        }
        if (_stricmp(filename.data(), "Dragonborn.esm") == 0) {
            switch (localID) {
            case 0x03A2B6:  // DLC2dunKolbjornTreasDraugrChestBoss
            case 0x02C461:  // DLC2TreasApocryphaChestBoss
            case 0x02C45F:  // DLC2TreasWerebearChestBoss
            case 0x02C45A:  // DLC2TreasWerewolfChestBoss
            case 0x02C456:  // DLC2TreasWarlockChestBoss
            case 0x02AAC2:  // DLC2TreasDraugrChestBoss
            case 0x02AABF:  // DLC2TreasBanditChestBoss
            case 0x02AABA:  // DLC2TreasDwarvenChestBoss
            case 0x025E46:  // DLC2TreasRieklingChestBoss
                return true;
            default:
                return false;
            }
        }
        return _stricmp(filename.data(), "_ResourcePack.esl") == 0 && localID == 0x000096;
    }

    bool IsCuratedDungeonRegularChest(RE::TESBoundObject* baseObject)
    {
        if (!baseObject || baseObject->GetFormType() != RE::FormType::Container) {
            return false;
        }
        auto* sourceFile = baseObject->GetFile(0);
        if (!sourceFile) {
            return false;
        }

        const auto localID = baseObject->GetLocalFormID();
        const auto filename = sourceFile->GetFilename();
        // Curated from the live vanilla/DLC load order: ordinary treasure-chest
        // families only. Boss and EMPTY templates are deliberately excluded,
        // as are merchant, evidence, player-storage, barrel, and sack records.
        if (_stricmp(filename.data(), "Skyrim.esm") == 0) {
            switch (localID) {
            case 0x10EE0C:  // TreasCWImperialChestCWMission07
            case 0x10EE0B:  // TreasCWSonsChestCWMission07
            case 0x10E05E:  // dunTreasMapTreasChestSpecial
            case 0x0FCB25:  // TreasExplorerLootChestSnow
            case 0x0F4A01:  // dunTreasMapTreasChest
            case 0x0F1F66:  // TreasBanditChestSnow
            case 0x0EF052:  // TreasExplorerLootChest
            case 0x0D89C6:  // TreasHouseNobleChest
            case 0x0D1259:  // TreasTreashunterChest
            case 0x0774C8:  // TreasOrcChest
            case 0x0774C6:  // TreasGiantChest
            case 0x08EA5E:  // TreasAfflictedChest
            case 0x08A3B6:  // TreasCWSonsChest
            case 0x08A3B4:  // TreasCWImperialChest
            case 0x02069A:  // TreasDwarvenChestLarge
            case 0x021363:  // TreasUpperChest
            case 0x020670:  // TreasDraugrChest
            case 0x020665:  // TreasHagravenChest
            case 0x020662:  // TreasVampireChest
            case 0x02065F:  // TreasWerewolfChest
            case 0x020659:  // TreasFalmerChest
            case 0x020654:  // TreasForswornChest
            case 0x020650:  // TreasDwarvenChestSmall
            case 0x05418E:  // TreasWarlockChest
            case 0x03AC21:  // TreasBanditChest
                return true;
            default:
                return false;
            }
        }
        if (_stricmp(filename.data(), "Dawnguard.esm") == 0) {
            switch (localID) {
            case 0x01692A:  // DLC1TreasSoulCairnChest02
            case 0x015FDD:  // DLC01TreasSnowElfChest
            case 0x015461:  // DLC1TreasSoulCairnChest
            case 0x00DCE7:  // DLC1TreasChestDarkFall01
                return true;
            default:
                return false;
            }
        }
        if (_stricmp(filename.data(), "Dragonborn.esm") == 0) {
            switch (localID) {
            case 0x03D2A1:  // DLC2dunBloodskalTreasChestLure
            case 0x035E25:  // DLC2dunFrostmoonTreasChest
            case 0x034B39:  // DLC2TreasRieklingChestSnow
            case 0x02C463:  // DLC2TreasExplorerLootChestSnow
            case 0x02C462:  // DLC2TreasExplorerLootChest
            case 0x02C460:  // DLC2TreasApocryphaChest
            case 0x02C45E:  // DLC2TreasWerebearChest
            case 0x02C458:  // DLC2TreasWerewolfChest
            case 0x02C455:  // DLC2TreasWarlockChest
            case 0x02AAC1:  // DLC2TreasDraugrChest
            case 0x02AAC0:  // DLC2TreasBanditChestSnow
            case 0x02AABE:  // DLC2TreasBanditChest
            case 0x02AABC:  // DLC2TreasDwarvenChestSmall
            case 0x02AABB:  // DLC2TreasDwarvenChestLarge
            case 0x025E48:  // DLC2TreasRieklingChest
                return true;
            default:
                return false;
            }
        }
        return false;
    }

    void SendDungeonChestEvent(
        const char* eventName, const char* chestKind, RE::TESObjectREFR* chest,
        RE::Actor* activator, RE::TESBoundObject* baseObject)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        auto* sourceFile = baseObject ? baseObject->GetFile(0) : nullptr;
        if (!source || !chest || !activator || !baseObject || !sourceFile) {
            return;
        }
        const auto chestIdentity = fmt::format("{}:{:08X}", sourceFile->GetFilename(), chest->GetFormID());
        SKSE::ModCallbackEvent event{
            RE::BSFixedString(eventName),
            RE::BSFixedString(chestIdentity),
            IsInDwarvenRuin(chest) ? 1.0f : 0.0f,
            activator
        };
        source->SendEvent(&event);
        if (!gMasterTraceEnabled.load()) return;
        if (_stricmp(chestKind, "regular") == 0) {
            // Ordinary chests are common. Keep their native breadcrumb below
            // the production info threshold; Papyrus owns MCM-gated tracing.
            SKSE::log::debug(
                "dungeon regular chest activated: ref {:08X}, base {}:{:06X}, actor {:08X}",
                chest->GetFormID(), sourceFile->GetFilename(), baseObject->GetLocalFormID(), activator->GetFormID());
        } else {
            SKSE::log::info(
                "dungeon {} chest activated: ref {:08X}, base {}:{:06X}, actor {:08X}",
                chestKind, chest->GetFormID(), sourceFile->GetFilename(), baseObject->GetLocalFormID(), activator->GetFormID());
        }
    }

    bool IsDeadOrDying(RE::Actor* actor)
    {
        return actor->IsDead() || actor->AsActorState()->GetLifeState() == RE::ACTOR_LIFE_STATE::kDying;
    }

    // Keep Papyrus' leveled base for race checks. Arousal and vendor checks both exclude combatants.
    bool IsArousalCandidate(RE::StaticFunctionTag*, RE::Actor* actor, RE::TESNPC* base)
    {
        if (!actor || !base || actor->IsDead() || actor->IsDisabled() || actor->IsChild() ||
            !actor->Is3DLoaded() || actor->IsInCombat()) {
            return false;
        }
        auto* state = actor->AsActorState();
        auto* race = base->GetRace();
        auto* npc = RE::TESForm::LookupByID<RE::BGSKeyword>(0x013794);  // Skyrim.esm ActorTypeNPC
        return state && !state->IsUnconscious() && race && npc && race->HasKeyword(npc);
    }

    // Allow neighboring outdoor cells on the same street, never two interiors.
    bool NearbyServiceActor(RE::StaticFunctionTag* tag, RE::Actor* actor, RE::TESNPC* base)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !IsArousalCandidate(tag, actor, base) || IsDeadOrDying(actor)) return false;
        const auto* race = actor->GetRace();
        if (!race || race->GetFormID() == 0x10760A || actor->IsHostileToActor(player)) return false;
        const auto* cell = actor->GetParentCell();
        const auto* here = player->GetParentCell();
        if (!cell || !here || (cell != here && (cell->IsInteriorCell() || here->IsInteriorCell() ||
            !player->GetWorldspace() || player->GetWorldspace() != actor->GetWorldspace()))) return false;
        return (actor->GetPosition() - player->GetPosition()).SqrLength() <= 4000000.f;
    }

    // One game-thread read per decision. Never reuse pose across actors or actions.
    std::int32_t ActorPoseState(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        if (!actor || actor->IsDeleted() || actor->IsDisabled() || !actor->Is3DLoaded()) return 0;
        const auto* state = actor->AsActorState();
        if (!state || state->IsUnconscious() || IsDeadOrDying(actor)) return 0;
        if (actor->IsInCombat()) return 2;
        if (actor->IsOnMount()) return 3;
        const auto sit = state->GetSitSleepState();
        return sit >= RE::SIT_SLEEP_STATE::kWantToSit && sit <= RE::SIT_SLEEP_STATE::kIsSitting ? 4 : 1;
    }

    // Keep the order of the room snapshot. Papyrus also checks MME's stored level.
    std::vector<std::int32_t> RoomMaidFacts(RE::StaticFunctionTag*, std::vector<RE::Actor*> actors, RE::TESFaction* faction)
    {
        std::vector<std::int32_t> result;
        result.reserve(actors.size());
        for (auto* actor : actors) {
            const bool ready = actor && actor->Is3DLoaded() && !actor->IsDisabled() && !IsDeadOrDying(actor);
            result.push_back(ready ? (faction && actor->IsInFaction(faction) ? 1 : 0) : -1);
        }
        return result;
    }

    // Compare only a room's worth of IDs. Equip events also invalidate identical replacements.
    struct Outfit {
        RE::FormID cell{}, armor{};
        std::chrono::steady_clock::time_point checked;
    };
    std::mutex outfitMutex;
    std::unordered_map<RE::FormID, Outfit> outfits;
    void InvalidateOutfit(RE::FormID id)
    {
        std::scoped_lock lock(outfitMutex);
        if (id) outfits.erase(id);
        else outfits.clear();
    }

    std::vector<RE::Actor*> ChangedOutfits(RE::StaticFunctionTag*, std::vector<RE::Actor*> room)
    {
        using Clock = std::chrono::steady_clock;
        const auto now = Clock::now();
        std::vector<RE::Actor*> changed;
        std::unordered_map<RE::FormID, Outfit> current;
        for (auto* actor : room) {
            if (!actor || !actor->Is3DLoaded() || actor->IsDisabled() || actor->IsDead()) continue;
            const auto* cell = actor->GetParentCell();
            const auto* armor = actor->GetWornArmor(RE::BIPED_MODEL::BipedObjectSlot::kBody);
            current[actor->GetFormID()] = { cell ? cell->GetFormID() : 0, armor ? armor->GetFormID() : 0, now };
        }
        {
            std::scoped_lock lock(outfitMutex);
            for (auto* actor : room) {
                if (!actor) continue;
                const auto id = actor->GetFormID();
                const auto entry = current.find(id);
                if (entry == current.end()) continue;
                const auto old = outfits.find(id);
                auto& live = entry->second;
                if (old == outfits.end() || old->second.cell != live.cell || old->second.armor != live.armor ||
                    now - old->second.checked >= std::chrono::seconds(45)) {
                    changed.push_back(actor);
                } else live.checked = old->second.checked;
            }
            outfits.swap(current);
        }
        if (gMasterTraceEnabled.load())
            SKSE::log::info("Outfit maintenance: checked {} of {} in {} us", changed.size(), room.size(),
                std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - now).count());
        return changed;
    }

    // Leaks use the original roster and radius, even across exterior cell boundaries.
    std::vector<RE::Actor*> LeakWatchActors(RE::StaticFunctionTag*, std::vector<RE::Actor*> roster, float radius)
    {
        std::vector<RE::Actor*> result;
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !(radius >= 0)) return result;
        const auto origin = player->GetPosition();
        const auto* here = player->GetParentCell();
        if (!here) return result;
        std::unordered_set<RE::FormID> seen;
        for (auto* actor : roster) {
            if (!actor || !seen.insert(actor->GetFormID()).second || actor->IsDeleted() ||
                !actor->Is3DLoaded() || actor->IsDead() || actor->IsDisabled() || actor->IsChild()) continue;
            const auto* cell = actor->GetParentCell();
            if (!cell || (cell != here && (cell->IsInteriorCell() || here->IsInteriorCell() ||
                !player->GetWorldspace() || player->GetWorldspace() != actor->GetWorldspace()))) continue;
            if (actor->GetPosition().GetDistance(origin) <= radius) result.push_back(actor);
            if (result.size() == 128) break;
        }
        return result;
    }

    // Read the inventory once per Maid. Leave quest items and Lactacid alone.
    bool PlayBottleSound(RE::AlchemyItem* bottle)
    {
        auto* audio = RE::BSAudioManager::GetSingleton();
        if (!bottle || !audio) return false;
        auto* sound = bottle->pickupSound;
        if (!sound) {
            auto* potion = RE::TESForm::LookupByID<RE::AlchemyItem>(0x3EADD);
            if (potion) sound = potion->pickupSound;
        }
        return sound && audio->Play(sound);
    }

    // One game-thread call per Maid. Return delivered bottles and any skipped or incomplete transfer.
    std::vector<std::int32_t> CollectMilk(RE::StaticFunctionTag*, RE::Actor* maid,
        std::vector<RE::BGSListForm*> lists, RE::TESForm* lactacid, RE::TESFaction* excluded, bool sound)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !maid || maid == player || player->IsInCombat() || maid->IsDeleted() ||
            maid->IsDisabled() || IsDeadOrDying(maid) || maid->IsChild() || !lactacid ||
            (excluded && maid->IsInFaction(excluded)) || maid->IsInCombat() ||
            maid->GetCurrentScene() || MME::Patrons::Claimed(maid->GetFormID())) return { 0, 1 };

        const auto milk = [&](RE::TESBoundObject& item) {
            if (&item == lactacid || !item.Is(RE::FormType::AlchemyItem)) return false;
            for (auto* list : lists) {
                if (list && list->HasForm(&item)) return true;
            }
            return false;
        };
        auto stock = maid->GetInventory(milk, true);
        if (stock.empty()) return { 0, 0 };
        auto before = player->GetInventoryCounts(milk, true);
        RE::AlchemyItem* first = nullptr;
        for (auto& [item, data] : stock) {
            if (data.first <= 0 || !data.second || data.second->IsQuestObject()) { data.first = 0; continue; }
            maid->RemoveItem(item, data.first, RE::ITEM_REMOVE_REASON::kStoreInContainer, nullptr, player);
            if (!first) first = item->As<RE::AlchemyItem>();
        }
        if (!first) return { 0, 0 };

        // Read back both inventories. Never retry a partially completed transfer.
        auto left = maid->GetInventoryCounts(milk, true);
        auto after = player->GetInventoryCounts(milk, true);
        std::int32_t total = 0;
        bool mismatch = false;
        for (const auto& [item, data] : stock) {
            if (data.first <= 0) continue;
            const auto sent = data.first - left[item];
            const auto received = after[item] - before[item];
            if (sent != data.first || received != data.first) mismatch = true;
            total += (std::max)(0, (std::min)({ data.first, sent, received }));
        }
        if (sound && total > 0) PlayBottleSound(first);
        return { total, mismatch ? 2 : 0 };
    }

    // Return [total, form ID, count, ...] in stable order. A single inventory
    // pass deduplicates overlapping milk lists and protects quest stacks.
    std::vector<std::int32_t> BottleStock(RE::StaticFunctionTag*,
        std::vector<RE::BGSListForm*> lists, RE::TESForm* lactacid, RE::TESForm* jug)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !lactacid || !jug || lists.size() != 5 || std::ranges::find(lists, nullptr) != lists.end()) return {};
        auto stock = player->GetInventory([&](RE::TESBoundObject& item) {
            return &item != lactacid && &item != jug && item.Is(RE::FormType::AlchemyItem) &&
                   std::ranges::any_of(lists, [&](auto* list) { return list->HasForm(&item); });
        }, true);
        std::vector<std::pair<RE::FormID, std::int32_t>> held;
        std::int64_t total = 0;
        for (const auto& [item, data] : stock) {
            if (data.first <= 0 || !data.second || data.second->IsQuestObject()) continue;
            held.emplace_back(item->GetFormID(), data.first);
            total += data.first;
        }
        if (total > INT32_MAX) return {};
        std::ranges::sort(held);
        std::vector<std::int32_t> snapshot{ static_cast<std::int32_t>(total) };
        for (const auto& [id, count] : held) {
            snapshot.push_back(static_cast<std::int32_t>(id));
            snapshot.push_back(count);
        }
        return snapshot;
    }

    std::vector<std::int32_t> BottleTradeTotals(RE::StaticFunctionTag*, std::vector<std::int32_t> bases,
        std::vector<std::int32_t> bonuses, std::int32_t priceMod, std::int32_t multiplier)
    {
        return MME::BottleTrade::Totals(bases, bonuses, priceMod, multiplier);
    }

    bool PlayCollectionSound(RE::StaticFunctionTag*)
    {
        auto* coin = RE::TESForm::LookupByID<RE::TESObjectMISC>(0xF);
        auto* audio = RE::BSAudioManager::GetSingleton();
        return coin && coin->pickupSound && audio && audio->Play(coin->pickupSound);
    }

    template <bool service = false>
    std::vector<RE::Actor*> GetNearbyActors(RE::StaticFunctionTag*, float radius)
    {
        // Build one deduplicated, current-cell snapshot from ProcessLists. The
        // Player is always first so Papyrus can process Player/NPC uniformly.
        std::vector<RE::Actor*> result;
        auto* player = RE::PlayerCharacter::GetSingleton();
        auto* processLists = RE::ProcessLists::GetSingleton();
        if (!player || !processLists) {
            return result;
        }

        result.push_back(player);
        const auto playerPosition = player->GetPosition();
        const auto radiusSquared = radius * radius;
        const auto* playerCell = player->GetParentCell();
        std::unordered_set<RE::FormID> seen{ player->GetFormID() };

        processLists->ForAllActors([&](RE::Actor* actor) {
            // A disabled actor can keep its 3D while the cell unloads. Retire
            // its last prompt once instead of re-adding it on every scan.
            if (!actor || actor == player || actor->IsDeleted() || actor->IsDisabled() || !actor->Is3DLoaded()) {
                return RE::BSContainer::ForEachResult::kContinue;
            }
            // Traders and bottle buyers can see across an outdoor cell boundary.
            const auto* cell = actor->GetParentCell();
            if (cell != playerCell && (!service || !cell || !playerCell ||
                cell->IsInteriorCell() || playerCell->IsInteriorCell() ||
                !player->GetWorldspace() || player->GetWorldspace() != actor->GetWorldspace())) {
                return RE::BSContainer::ForEachResult::kContinue;
            }
            const auto delta = actor->GetPosition() - playerPosition;
            // Dropping a dead NPC from the next snapshot clears its old prompt once.
            if (delta.SqrLength() > radiusSquared || IsDeadOrDying(actor) || !seen.insert(actor->GetFormID()).second) {
                return RE::BSContainer::ForEachResult::kContinue;
            }
            result.push_back(actor);
            return RE::BSContainer::ForEachResult::kContinue;
        });

        // Arousal effects may request this shared snapshot every five seconds.
        // Keep successful scans below the production info threshold; failures
        // and feature-level state remain visible through gated Papyrus traces.
        SKSE::log::debug("Native nearby scan returned {} actors within {:.0f} units", result.size(), radius);
        return result;
    }

    // The broad caravan merchant faction also contains fences. Each
    // caravan has one trading leader and a separate global for its current camp.
    int BottleRole(RE::Actor* actor)
    {
        static const auto merchant = RE::TESForm::LookupByID<RE::TESFaction>(0x051596);
        if (!merchant || !actor->IsInFaction(merchant)) return 0;
        if (!actor->GetParentCell()->IsInteriorCell()) {
            struct Camp { RE::TESFaction* leader; RE::TESGlobal* camped; };
            static const Camp camps[] = {
                { RE::TESForm::LookupByID<RE::TESFaction>(0x074351), RE::TESForm::LookupByID<RE::TESGlobal>(0x073006) },
                { RE::TESForm::LookupByID<RE::TESFaction>(0x074352), RE::TESForm::LookupByID<RE::TESGlobal>(0x073C96) },
                { RE::TESForm::LookupByID<RE::TESFaction>(0x074354), RE::TESForm::LookupByID<RE::TESGlobal>(0x073C97) }
            };
            for (int i = 0; i < 3; ++i) {
                const auto& camp = camps[i];
                if (camp.leader && actor->IsInFaction(camp.leader))
                    return camp.camped && camp.camped->value > 0.0F ? 2 + i : -1;
            }
            return 0;
        }

        // Skyrim changes job ranks when a replacement shopkeeper takes over.
        // JobMisc alone would also select street food sellers and jewelers.
        static const auto inn = RE::TESForm::LookupByID<RE::TESFaction>(0x05091B);
        static const auto alchemist = RE::TESForm::LookupByID<RE::TESFaction>(0x05091C);
        static const auto wizard = RE::TESForm::LookupByID<RE::TESFaction>(0x05091E);
        static const auto misc = RE::TESForm::LookupByID<RE::TESFaction>(0x051599);
        const bool specialist = (inn && actor->IsInFaction(inn)) ||
            (alchemist && actor->IsInFaction(alchemist)) || (wizard && actor->IsInFaction(wizard));
        if (!specialist && (!misc || !actor->IsInFaction(misc))) return 0;
        const auto* calendar = RE::Calendar::GetSingleton();
        if (!calendar) return 0;
        const auto hour = calendar->GetHour();
        // The barter cache can be empty even with an active shopkeeper. Visit
        // both base and runtime memberships, checking the current rank so a
        // removed service or an off-duty replacement never wins on base data.
        return actor->VisitFactions([&](RE::TESFaction* vendor, std::int8_t rank) {
            if (!vendor || rank < 0 || !vendor->IsVendor() || vendor->GetFormID() == 0x05C84E ||
                actor->GetFactionRank(vendor, false) < 0) return false;
            const auto& data = vendor->vendorData;
            const auto* list = data.vendorSellBuyList;
            if (!list || !data.merchantContainer) return false;
            if (!specialist && list->GetFormID() != 0x06CB48 && list->GetFormID() != 0x0B9C1F) return false;
            const auto start = data.vendorValues.startHour, end = data.vendorValues.endHour;
            if (start <= end ? (hour < start || hour >= end) : (hour < start && hour >= end)) return false;
            const auto* where = data.vendorLocation;
            if (where && where->locType == RE::PackageLocation::Type::kInCell) {
                if (where->data.object != actor->GetParentCell()) return false;
            } else if (where && where->locType != RE::PackageLocation::Type::kNearSelf) {
                // Keep Skyrim's own check for services tied to a marker or alias.
                if (actor->GetVendorFaction() != vendor && actor->GetActorRuntimeData().vendorFaction != vendor) return false;
            }
            return !data.vendorConditions || data.vendorConditions->IsTrue(actor, RE::PlayerCharacter::GetSingleton());
        });
    }

    // The snapshot already checked that these actors are loaded and share
    // a room or outdoor world. Avoid repeating those checks for each buyer.
    int BottleCandidate(RE::Actor* player, RE::Actor* actor, bool wholesale)
    {
        if (actor == player || actor->IsDeleted() || actor->IsDisabled() || actor->IsChild() ||
            actor->IsPlayerTeammate() || actor->IsInCombat() || actor->IsOnMount() ||
            actor->GetCurrentScene()) return -1;
        const auto* state = actor->AsActorState();
        if (!state || state->GetLifeState() != RE::ACTOR_LIFE_STATE::kAlive ||
            state->IsSwimming() || state->IsWeaponDrawn() ||
            state->GetSitSleepState() >= RE::SIT_SLEEP_STATE::kWantToSleep) return -1;
        const int kind = BottleRole(actor);
        if (kind < 0 || (wholesale && kind == 0)) return -1;
        static const auto npc = RE::TESForm::LookupByID<RE::BGSKeyword>(0x013794);
        if (!npc || !actor->HasKeyword(npc) || !actor->CanTalkToPlayer() ||
            actor->IsHostileToActor(player) || player->IsHostileToActor(actor)) return -1;
        return kind;
    }

    int BottleBuyerKind(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !actor || !actor->Is3DLoaded() || actor->IsDead()) return -1;
        const auto* here = player->GetParentCell();
        const auto* there = actor->GetParentCell();
        if (!here || !there || (here != there && (here->IsInteriorCell() || there->IsInteriorCell() ||
            !player->GetWorldspace() || player->GetWorldspace() != actor->GetWorldspace()))) return -1;
        return BottleCandidate(player, actor, false);
    }

    std::vector<RE::Actor*> BottleBuyers(RE::StaticFunctionTag* tag, RE::Actor* player, float radius, bool wholesale)
    {
        if (!player || player != RE::PlayerCharacter::GetSingleton() || !player->GetParentCell() ||
            !(radius > 0.0F && radius <= 5000.0F)) return {};
        auto buyers = GetNearbyActors<true>(tag, radius);
        std::erase_if(buyers, [&](RE::Actor* actor) {
            return BottleCandidate(player, actor, wholesale) < 0 || MME::Patrons::Claimed(actor->GetFormID());
        });
        const auto origin = player->GetPosition();
        std::stable_sort(buyers.begin(), buyers.end(), [&](const auto* a, const auto* b) {
            return (a->GetPosition() - origin).SqrLength() < (b->GetPosition() - origin).SqrLength();
        });
        if (buyers.size() > 128) buyers.resize(128);
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("Bottle buyers: cell {:08X}, wholesale {}, radius {:.0f}, candidates {}",
                player->GetParentCell()->GetFormID(), wholesale, radius, buyers.size());
        }
        return buyers;
    }

    // Rank unclaimed actors once. Selection rechecks ownership before committing.
    // Preserve nearest-first order. Apply the same eligibility checks to either pool.
    std::vector<RE::Actor*> PatronPool(RE::StaticFunctionTag*, std::vector<RE::Actor*> actors, int sex)
    {
        std::erase_if(actors, [sex](RE::Actor* actor) {
            auto* base = actor ? actor->GetActorBase() : nullptr;
            return !base || static_cast<int>(base->GetSex()) != sex;
        });
        return actors;
    }

    constexpr float kPatronPlayerRange = 2000.0f;
    constexpr float kPatronMaidRange = 1500.0f;

    bool UnavailablePatron(RE::Actor* actor, RE::TESFaction* excludedMaids)
    {
        const auto* state = actor->AsActorState();
        return !state || actor->IsDisabled() || actor->IsDeleted() || actor->IsChild() ||
            actor->IsInCombat() || actor->IsOnMount() || actor->GetCurrentScene() ||
            state->IsUnconscious() || state->GetSitSleepState() >= RE::SIT_SLEEP_STATE::kWantToSleep ||
            (excludedMaids && actor->IsInFaction(excludedMaids)) || MME::Patrons::Claimed(actor->GetFormID());
    }

    // One unsorted scan per wave. Hostility, preferences and ownership still require a live pair check.
    std::vector<RE::Actor*> WorkersNearPatrons(RE::StaticFunctionTag* tag, std::vector<RE::Actor*> workers,
                                             RE::TESFaction* excludedMaids)
    {
        auto nearby = GetNearbyActors(tag, kPatronPlayerRange);
        auto* player = RE::PlayerCharacter::GetSingleton();
        auto* npc = RE::TESForm::LookupByID<RE::BGSKeyword>(0x013794);
        std::erase_if(nearby, [&](RE::Actor* actor) {
            return actor == player || (npc && !actor->HasKeyword(npc)) || UnavailablePatron(actor, excludedMaids);
        });
        std::erase_if(workers, [&](RE::Actor* maid) {
            if (!maid || maid->IsDeleted() || !maid->Is3DLoaded()) return true;
            const auto origin = maid->GetPosition();
            return std::none_of(nearby.begin(), nearby.end(), [&](RE::Actor* actor) {
                return actor != maid && (actor->GetPosition() - origin).SqrLength() <= kPatronMaidRange * kPatronMaidRange;
            });
        });
        return workers;
    }

    std::vector<RE::Actor*> PatronCandidates(RE::StaticFunctionTag* tag, RE::Actor* maid, RE::Actor* excluded,
                                              RE::TESFaction* excludedMaids, float playerRadius, float maidRadius)
    {
        if (!maid) return {};
        auto nearby = GetNearbyActors(tag, playerRadius);
        const auto origin = maid->GetPosition();
        auto* player = RE::PlayerCharacter::GetSingleton();
        std::erase_if(nearby, [&](RE::Actor* actor) {
            return actor == maid || actor == excluded || actor == player ||
                (actor->GetPosition() - origin).SqrLength() > maidRadius * maidRadius ||
                UnavailablePatron(actor, excludedMaids) ||
                actor->IsHostileToActor(maid) || maid->IsHostileToActor(actor);
        });
        std::stable_sort(nearby.begin(), nearby.end(), [&](const auto* a, const auto* b) {
            return (a->GetPosition() - origin).SqrLength() < (b->GetPosition() - origin).SqrLength();
        });
        return nearby;
    }

    std::vector<RE::Actor*> GetPatronCandidates(RE::StaticFunctionTag* tag, RE::Actor* maid, RE::Actor* excluded, RE::TESFaction* excludedMaids)
    {
        return PatronCandidates(tag, maid, excluded, excludedMaids, kPatronPlayerRange, kPatronMaidRange);
    }

    std::vector<RE::Actor*> PlayerPatronsInRange(RE::StaticFunctionTag* tag, RE::Actor* player, RE::Actor* excluded,
                                                 RE::TESFaction* maids, bool preferNamed, int radius)
    {
        if (radius <= 0 || radius > 5000) return {};
        const auto distance = static_cast<float>(radius);
        auto actors = PatronCandidates(tag, player, excluded, maids, distance, distance);
        std::erase_if(actors, [player](RE::Actor* actor) {
            return actor->IsPlayerTeammate() || actor->GetParentCell() != player->GetParentCell();
        });
        if (preferNamed) {
            std::stable_partition(actors.begin(), actors.end(), [](RE::Actor* actor) {
                auto* base = actor->GetActorBase();
                return base && base->IsUnique();
            });
        }
        return actors;
    }

    std::vector<RE::Actor*> PlayerPatrons(RE::StaticFunctionTag* tag, RE::Actor* player, RE::Actor* excluded,
                                          RE::TESFaction* maids, bool preferNamed)
    {
        return PlayerPatronsInRange(tag, player, excluded, maids, preferNamed, 1500);
    }

    std::vector<RE::Actor*> GetShoutActors(RE::StaticFunctionTag* tag, float radius, float halfAngle)
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player || !std::isfinite(radius) || radius <= 0 || radius > 10000 ||
            !std::isfinite(halfAngle) || halfAngle <= 0 || halfAngle > 90) return {};
        auto actors = GetNearbyActors(tag, radius);
        const auto origin = player->GetPosition();
        const float yaw = player->GetAngleZ();
        std::erase_if(actors, [&](RE::Actor* actor) {
            if (actor == player) return false; // Caster may participate once.
            const auto delta = actor->GetPosition() - origin;
            return !MME::ShoutTargeting::InsideCone(delta.x, delta.y, yaw, halfAngle);
        });
        return actors; // Frozen facing/position snapshot; visibility checked by caller.
    }

    RE::TESForm* GetFormByEditorID(RE::StaticFunctionTag*, RE::BSFixedString editorID)
    {
        if (editorID.empty()) {
            return nullptr;
        }
        return RE::TESForm::LookupByEditorID(editorID.data());
    }

    std::vector<RE::TESForm*> GetTopicInfos(RE::StaticFunctionTag*, RE::TESForm* form)
    {
        std::vector<RE::TESForm*> result;
        auto* topic = form && form->GetFormType() == RE::FormType::Dialogue ?
                          static_cast<RE::TESTopic*>(form) :
                          nullptr;
        if (!topic || !topic->topicInfos) {
            return result;
        }
        result.reserve(topic->numTopicInfos);
        for (std::uint32_t i = 0; i < topic->numTopicInfos; ++i) {
            if (topic->topicInfos[i]) {
                result.push_back(topic->topicInfos[i]);
            }
        }
        return result;
    }

    RE::TESForm* GetPreviousTopicInfo(RE::StaticFunctionTag*, RE::TESForm* form)
    {
        auto* info = form && form->GetFormType() == RE::FormType::Info ?
                         static_cast<RE::TESTopicInfo*>(form) :
                         nullptr;
        return info ? info->dataInfo : nullptr;
    }

    bool EvaluateTopicInfo(RE::StaticFunctionTag*, RE::TESForm* form, RE::Actor* subject, RE::Actor* target)
    {
        auto* info = form && form->GetFormType() == RE::FormType::Info ?
                         static_cast<RE::TESTopicInfo*>(form) :
                         nullptr;
        // Preserve engine role order exactly: dialogue speaker is Subject and
        // Player is Target. Papyrus callers provide both explicitly.
        return info && subject && target && info->objConditions.IsTrue(subject, target);
    }

    std::vector<std::int32_t> EvaluateTopicInfoConditions(
        RE::StaticFunctionTag*, RE::TESForm* form, RE::Actor* subject, RE::Actor* target)
    {
        std::vector<std::int32_t> result;
        auto* info = form && form->GetFormType() == RE::FormType::Info ?
                         static_cast<RE::TESTopicInfo*>(form) :
                         nullptr;
        if (!info || !subject || !target) {
            return result;
        }

        // Return each CTDA result in record order. The aggregate engine result is
        // exposed separately so OR chains retain Skyrim's real semantics.
        for (auto* condition = info->objConditions.head; condition; condition = condition->next) {
            RE::ConditionCheckParams params(subject, target);
            result.push_back(condition->IsTrue(params) ? 1 : 0);
        }
        return result;
    }

    std::vector<RE::BSFixedString> DescribeTopicInfoConditions(RE::StaticFunctionTag*, RE::TESForm* form)
    {
        std::vector<RE::BSFixedString> result;
        auto* info = form && form->GetFormType() == RE::FormType::Info ?
                         static_cast<RE::TESTopicInfo*>(form) :
                         nullptr;
        if (!info) {
            return result;
        }

        // Descriptions are diagnostic-only. Prefer EditorID, then source/local ID
        // so overridden and master records remain identifiable in Papyrus logs.
        const auto formLabel = [](RE::TESForm* parameter) {
            if (!parameter) {
                return std::string("<none>");
            }
            const auto* editorID = parameter->GetFormEditorID();
            if (editorID && editorID[0] != '\0') {
                return std::string(editorID);
            }
            auto* file = parameter->GetFile(0);
            return fmt::format(
                "{}:{:06X}", file ? file->GetFilename().data() : "<dynamic>",
                parameter->GetLocalFormID());
        };
        const auto objectLabel = [](RE::CONDITIONITEMOBJECT object) {
            switch (object) {
            case RE::CONDITIONITEMOBJECT::kSelf:
                return "subject";
            case RE::CONDITIONITEMOBJECT::kTarget:
                return "target";
            case RE::CONDITIONITEMOBJECT::kRef:
                return "reference";
            default:
                return "run-on";
            }
        };
        const auto opLabel = [](RE::CONDITION_ITEM_DATA::OpCode op) {
            switch (op) {
            case RE::CONDITION_ITEM_DATA::OpCode::kEqualTo:
                return "==";
            case RE::CONDITION_ITEM_DATA::OpCode::kNotEqualTo:
                return "!=";
            case RE::CONDITION_ITEM_DATA::OpCode::kGreaterThan:
                return ">";
            case RE::CONDITION_ITEM_DATA::OpCode::kGreaterThanOrEqualTo:
                return ">=";
            case RE::CONDITION_ITEM_DATA::OpCode::kLessThan:
                return "<";
            case RE::CONDITION_ITEM_DATA::OpCode::kLessThanOrEqualTo:
                return "<=";
            default:
                return "?";
            }
        };

        for (auto* condition = info->objConditions.head; condition; condition = condition->next) {
            const auto functionID = condition->data.functionData.function.get();
            const char* functionName = "Function";
            bool formParameter = false;
            switch (functionID) {
            case RE::FUNCTION_DATA::FunctionID::kGetItemCount:
                functionName = "GetItemCount";
                formParameter = true;
                break;
            case RE::FUNCTION_DATA::FunctionID::kGetGlobalValue:
                functionName = "GetGlobalValue";
                formParameter = true;
                break;
            case RE::FUNCTION_DATA::FunctionID::kHasSpell:
                functionName = "HasSpell";
                formParameter = true;
                break;
            case RE::FUNCTION_DATA::FunctionID::kGetVMQuestVariable:
                functionName = "GetVMQuestVariable";
                formParameter = true;
                break;
            default:
                break;
            }
            std::string parameter;
            if (formParameter) {
                parameter = " " + formLabel(static_cast<RE::TESForm*>(condition->data.functionData.params[0]));
            } else {
                parameter = fmt::format(" #{}", static_cast<std::uint16_t>(functionID));
            }
            result.emplace_back(fmt::format(
                "{}{} on {} {} {:.2f}{}", functionName, parameter,
                objectLabel(condition->data.object.get()),
                opLabel(condition->data.flags.opCode),
                condition->data.comparisonValue.f,
                condition->data.flags.isOR ? " [OR]" : ""));
        }
        return result;
    }

    std::vector<RE::BSFixedString> GetFormSourceFiles(RE::StaticFunctionTag*, RE::TESForm* form)
    {
        std::vector<RE::BSFixedString> result;
        if (!form || !form->sourceFiles.array) {
            return result;
        }
        result.reserve(form->sourceFiles.array->size());
        for (auto* file : *form->sourceFiles.array) {
            if (file) {
                result.emplace_back(file->GetFilename());
            }
        }
        return result;
    }

    RE::TESForm* GetParentTopic(RE::StaticFunctionTag*, RE::TESForm* form)
    {
        auto* info = form && form->GetFormType() == RE::FormType::Info ?
                         static_cast<RE::TESTopicInfo*>(form) : nullptr;
        return info ? info->parentTopic : nullptr;
    }

    bool IsActorMovingOnFoot(RE::StaticFunctionTag*, RE::Actor* player)
    {
        auto* ui = RE::UI::GetSingleton();
        if (!player || !ui || ui->GameIsPaused() ||
            ui->IsMenuOpen("Dialogue Menu") || player->IsDead() || player->IsDisabled() ||
            !player->Is3DLoaded() || player->IsOnMount() || player->IsInMidair()) {
            return false;
        }
        // Use the versioned base accessor: ActorState moves across SE/AE/VR.
        // Direction flags cover walking, running, sneaking, analog sticks and
        // auto-move without depending on physical keyboard mappings.
        const auto* state = player->AsActorState();
        if (!state || state->IsSwimming() || state->IsUnconscious() ||
            state->GetKnockState() != RE::KNOCK_STATE_ENUM::kNormal ||
            state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal) {
            return false;
        }
        const auto& movement = state->actorState1;
        return movement.movingForward || movement.movingBack ||
               movement.movingLeft || movement.movingRight;
    }

    bool IsPlayerMovingOnFoot(RE::StaticFunctionTag* tag)
    {
        return IsActorMovingOnFoot(tag, RE::PlayerCharacter::GetSingleton());
    }

    // Optional RaceMenu bridge. No NiOverride script or plugin master is shipped.
    // Each callback starts the next operation, so clear/set/refresh cannot race.
    constexpr auto MaidMorphKey = "MMEExtensions.MaidLevel";

    bool IsBodyMorphAvailable(RE::StaticFunctionTag*)
    {
        return SKSE::GetPluginInfo("skee") != nullptr;
    }

    enum class MaidMorphPhase { Clear, VerifyClear, Set, Readback, Refresh, Done };

    struct MaidMorphRequest
    {
        RE::ActorHandle actor;
        std::int32_t token;
        std::uint32_t session = gMovementSlapSession.load();
        std::vector<RE::BSFixedString> names;
        std::vector<float> values;
        std::size_t index = 0;
        MaidMorphPhase phase = MaidMorphPhase::Clear;
        std::string normalized;
        std::string verified;
    };

    std::mutex gMaidMorphFailureMutex;
    std::unordered_map<RE::FormID, std::pair<std::int32_t, std::string>> gMaidMorphFailures;

    void SetMaidMorphFailure(RE::Actor* actor, std::int32_t token, const std::string& reason)
    {
        if (!actor) return;
        std::scoped_lock lock(gMaidMorphFailureMutex);
        gMaidMorphFailures[actor->GetFormID()] = { token, reason };
    }

    RE::BSFixedString GetMaidBodyFailureReason(RE::StaticFunctionTag*, RE::Actor* actor, std::int32_t token)
    {
        std::scoped_lock lock(gMaidMorphFailureMutex);
        if (actor) {
            auto found = gMaidMorphFailures.find(actor->GetFormID());
            if (found != gMaidMorphFailures.end() && found->second.first == token)
                return RE::BSFixedString(found->second.second);
        }
        return RE::BSFixedString("failure details unavailable for this request token");
    }

    void FinishMaidMorphs(const std::shared_ptr<MaidMorphRequest>& request, bool success, const std::string& reason = "")
    {
        auto actor = request->actor.get();
        if (!actor || request->session != gMovementSlapSession.load()) return;
        if (!success) SetMaidMorphFailure(actor.get(), request->token, reason);
        else {
            std::scoped_lock lock(gMaidMorphFailureMutex);
            gMaidMorphFailures.erase(actor->GetFormID());
        }
        SKSE::ModCallbackEvent event{
            RE::BSFixedString("MMEExtensions_MaidBodyComplete"),
            RE::BSFixedString(std::to_string(request->token)),
            success ? 1.0F : 0.0F, actor.get()};
        if (auto source = SKSE::GetModCallbackEventSource()) source->SendEvent(&event);
    }

    void AdvanceMaidMorphs(const std::shared_ptr<MaidMorphRequest>& request);

    class MaidMorphCallback final : public RE::BSScript::IStackCallbackFunctor
    {
    public:
        explicit MaidMorphCallback(std::shared_ptr<MaidMorphRequest> request) : request_(std::move(request)) {}
        void operator()(RE::BSScript::Variable result) override
        {
            // A pre-load callback must not inspect an actor from the new session.
            if (request_->session != gMovementSlapSession.load()) return;
            switch (request_->phase) {
            case MaidMorphPhase::Clear:
                request_->phase = MaidMorphPhase::VerifyClear;
                break;
            case MaidMorphPhase::VerifyClear:
                if (!result.IsBool() || result.GetBool()) {
                    FinishMaidMorphs(request_, false, "owned key remained after clear, or HasBodyMorphKey returned the wrong type");
                    return;
                }
                request_->phase = request_->names.empty() ? MaidMorphPhase::Refresh : MaidMorphPhase::Set;
                if (gMasterTraceEnabled.load() && request_->names.empty()) request_->verified = "cleanup readback verified | owned key absent";
                break;
            case MaidMorphPhase::Set:
                request_->phase = MaidMorphPhase::Readback;
                break;
            case MaidMorphPhase::Readback: {
                const float expected = request_->values[request_->index];
                if (!result.IsFloat() || !std::isfinite(result.GetFloat()) || std::fabs(result.GetFloat() - expected) > 0.0001F) {
                    FinishMaidMorphs(request_, false, "readback mismatch | morph=" + std::string(request_->names[request_->index].c_str()) +
                        " | expected=" + std::to_string(expected) + " | actual=" + (result.IsFloat() ? std::to_string(result.GetFloat()) : "non-float"));
                    return;
                }
                if (gMasterTraceEnabled.load()) request_->verified += " " + std::string(request_->names[request_->index].c_str()) + "=" + std::to_string(result.GetFloat());
                ++request_->index;
                request_->phase = request_->index < request_->names.size() ? MaidMorphPhase::Set : MaidMorphPhase::Refresh;
                break;
            }
            case MaidMorphPhase::Refresh:
                request_->phase = MaidMorphPhase::Done;
                break;
            case MaidMorphPhase::Done:
                return;
            }
            AdvanceMaidMorphs(request_);
        }
        void SetObject(const RE::BSTSmartPointer<RE::BSScript::Object>&) override {}
    private:
        std::shared_ptr<MaidMorphRequest> request_;
    };

    void AdvanceMaidMorphs(const std::shared_ptr<MaidMorphRequest>& request)
    {
        SKSE::GetTaskInterface()->AddTask([request]() {
            if (request->session != gMovementSlapSession.load()) return;
            auto vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            auto actor = request->actor.get();
            if (!actor) return; // invalidated references are pruned by Papyrus recovery
            if (!IsBodyMorphAvailable(nullptr)) {
                FinishMaidMorphs(request, false, "RaceMenu became unavailable during request");
                return;
            }
            if (request->phase == MaidMorphPhase::Done) {
                if (gMasterTraceEnabled.load())
                    SKSE::log::info("[MME Extensions Body] actor={:08X} token={} {}{}", actor->GetFormID(),
                        request->token, request->names.empty() ? "" : "apply readback verified |", request->verified);
                FinishMaidMorphs(request, true);
                return;
            }
            RE::BSScript::IFunctionArguments* args = nullptr;
            RE::BSFixedString function;
            RE::TESObjectREFR* ref = actor.get();
            RE::BSFixedString key(MaidMorphKey);
            switch (request->phase) {
            case MaidMorphPhase::Clear:
                if (gMasterTraceEnabled.load() && !request->normalized.empty())
                    SKSE::log::info("[MME Extensions Body] token={} name normalization |{}", request->token, request->normalized);
                function = "ClearBodyMorphKeys";
                args = RE::MakeFunctionArguments(std::move(ref), std::move(key));
                break;
            case MaidMorphPhase::VerifyClear:
                function = "HasBodyMorphKey";
                args = RE::MakeFunctionArguments(std::move(ref), std::move(key));
                break;
            case MaidMorphPhase::Set:
                function = "SetBodyMorph";
                args = RE::MakeFunctionArguments(std::move(ref), RE::BSFixedString(request->names[request->index]),
                    std::move(key), float(request->values[request->index]));
                break;
            case MaidMorphPhase::Readback:
                function = "GetBodyMorph";
                args = RE::MakeFunctionArguments(std::move(ref), RE::BSFixedString(request->names[request->index]), std::move(key));
                break;
            case MaidMorphPhase::Refresh:
                function = "UpdateModelWeight";
                args = RE::MakeFunctionArguments(std::move(ref));
                break;
            case MaidMorphPhase::Done:
                return;
            }
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback(new MaidMorphCallback(request));
            if (!vm->DispatchStaticCall("NiOverride", function, args, callback))
                FinishMaidMorphs(request, false, "NiOverride dispatch rejected | function=" + std::string(function.c_str()));
        });
    }

    bool ApplyMaidBodyMorphs(RE::StaticFunctionTag*, RE::Actor* actor,
        std::vector<RE::BSFixedString> names, std::vector<float> values, std::int32_t token)
    {
        auto reject = [&](const std::string& reason) {
            SetMaidMorphFailure(actor, token, reason);
            return false;
        };
        if (!actor) return reject("target actor is None");
        if (!IsBodyMorphAvailable(nullptr)) return reject("optional RaceMenu plugin unavailable");
        std::vector<std::string_view> incoming;
        for (const auto& name : names) incoming.emplace_back(name.c_str());
        auto prepared = MaidMorphValidation::Prepare(incoming, values);
        if (!prepared.error.empty()) return reject(prepared.error);
        auto request = std::make_shared<MaidMorphRequest>();
        request->token = token;
        request->actor = actor->GetHandle();
        request->normalized = std::move(prepared.normalized);
        // BSFixedString is case-insensitive and may retain an earlier spelling.
        // Validate by content, never by its intern pool's spelling.
        for (auto canonical : prepared.canonical) request->names.emplace_back(std::string(canonical));
        request->values = std::move(values);
        AdvanceMaidMorphs(request);
        return true; // accepted; success follows readback through the completion event
    }

    RE::BSFixedString Localize(RE::StaticFunctionTag*, RE::BSFixedString english)
    { return MME::Localization::Text(english.c_str()).c_str(); }
    void ReloadLocalization(RE::StaticFunctionTag*) { MME::Localization::Reload(); }
    RE::BSFixedString GetLocalizationLanguage(RE::StaticFunctionTag*) { return MME::Localization::Language().c_str(); }
    RE::BSFixedString GetLocalizationError(RE::StaticFunctionTag*) { return MME::Localization::Error().c_str(); }

    bool SameToolValue(RE::StaticFunctionTag*, RE::BSFixedString left, RE::BSFixedString right)
    {
        return MME::Tools::SameValue(left.c_str(), right.c_str());
    }

    bool ToolValueAllowed(RE::StaticFunctionTag*, RE::BSFixedString value, RE::BSFixedString choices)
    {
        return MME::Tools::ValueAllowed(value.c_str(), choices.c_str());
    }

    RE::BSFixedString ToolCatalog(RE::StaticFunctionTag*)
    {
        static const auto catalog = MME::Tools::Catalog();
        return catalog.c_str();
    }

    std::vector<RE::BSFixedString> PlanTool(RE::StaticFunctionTag*, RE::BSFixedString name, RE::BSFixedString arguments)
    {
        std::vector<RE::BSFixedString> result;
        for (const auto& part : MME::Tools::Plan(name.c_str(), arguments.c_str())) result.emplace_back(part.c_str());
        return result;
    }

    RE::BSFixedString FinishTool(RE::StaticFunctionTag*, RE::BSFixedString name, RE::BSFixedString arguments,
                                 std::vector<RE::BSFixedString> replies)
    {
        std::vector<std::string> values;
        for (const auto& part : replies) values.emplace_back(part.c_str());
        return MME::Tools::Finish(name.c_str(), arguments.c_str(), values).c_str();
    }

    std::int32_t MilkFXTriggers(RE::StaticFunctionTag*, std::int32_t index, std::int32_t state)
    {
        const auto directory = SKSE::log::log_directory();
        if (!directory) return -2;
        return MME::MilkFX::access("Data/SKSE/Plugins/MilkFX.ini", *directory / "MilkFX_Tuning.ini", index, state);
    }

    bool DiagnosticsEnabled(RE::StaticFunctionTag*) { return MME::Diagnostics::Enabled(); }

    bool WriteDiagnostic(RE::StaticFunctionTag*, RE::BSFixedString text, std::int32_t severity, bool alarm)
    {
        if (alarm || MME::Diagnostics::Enabled())
            MME::Diagnostics::Write(MME::Diagnostics::Origin::Papyrus, text.c_str(), severity, alarm);
        return true;
    }

    RE::BSFixedString DiagnosticStats(RE::StaticFunctionTag*) { return MME::Diagnostics::Stats().c_str(); }
    RE::BSFixedString DiagnosticSummary(RE::StaticFunctionTag*) { return MME::Diagnostics::Summary().c_str(); }
    RE::BSFixedString ExportPapyrusLog(RE::StaticFunctionTag*) { return MME::Diagnostics::Export().c_str(); }

    const char* SavedMasterLoggingState()
    {
        const std::filesystem::path path = "Data/SKSE/Plugins/StorageUtilData/MMEAlerts/Settings.json";
        std::ifstream input(path);
        if (!input) {
            std::error_code error;
            const bool exists = std::filesystem::exists(path, error);
            return !exists && !error ? "OFF (default)" : "unknown (settings unreadable)";
        }
        const auto settings = nlohmann::json::parse(input, nullptr, false);
        if (!settings.is_object()) return "unknown (invalid settings)";
        const auto ints = settings.find("int");
        if (ints == settings.end()) return "OFF (default)";
        if (!ints->is_object()) return "unknown (invalid settings)";
        const auto flag = ints->find("enablepapyrustrace");
        if (flag == ints->end()) return "OFF (default)";
        if (!flag->is_number_integer()) return "unknown (invalid setting)";
        return *flag == 1 ? "ON" : "OFF";
    }

    void ReportMasterLoggingState(RE::StaticFunctionTag*, bool enabled, RE::BSFixedString reason)
    {
        if (enabled && !gMasterTraceEnabled.load()) gLastArousalKind.store(-2);
        MME::Diagnostics::SetEnabled(enabled);
        spdlog::default_logger()->set_level(enabled ? spdlog::level::info : spdlog::level::warn);
        if (enabled) SKSE::log::info("[MME Settings] Diagnostic Logging enabled | {}", reason.c_str());
    }

    bool IsBossTrapChest(RE::StaticFunctionTag*, RE::TESObjectREFR* chest)
    {
        return chest && IsCuratedDungeonBossChest(chest->GetBaseObject());
    }

    void ReportBossChestLoggingSetting(RE::StaticFunctionTag*, RE::BSFixedString chest, bool enabled)
    {
        if (enabled && gMasterTraceEnabled.load()) SKSE::log::info("[MME Boss Chest] settings: chest={}", chest.c_str());
    }
    bool SelectCreationEffects(RE::StaticFunctionTag*, RE::EffectSetting* spell, RE::EffectSetting* potion)
    {
        const auto first = spell ? spell->GetFormID() : 0;
        const auto second = potion ? potion->GetFormID() : 0;
        const bool ready = gCreationEffects.Select(first, second);
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("MME conversion filter active={} spell={:08X} lactacid={:08X}", ready, first, second);
        }
        return ready;
    }

    bool RegisterPapyrus(RE::BSScript::IVirtualMachine* vm)
    {
        vm->RegisterFunction("SelectCreationEffects", "MMEExtensionsNative", SelectCreationEffects);
        MME::ActorPreparation::Register(vm);
        MME::Patrons::Register(vm);
        MME::LockProtection::Register(vm);
        MME::DwemerAttachments::Register(vm);
        MME::FittingReply::Register(vm);
        MME::FollowerTrade::Register(vm);
        vm->RegisterFunction("QueueNarrationEditorRequest", "MMEExtensionsNative", MME::NarrationEditor::Queue);
        vm->RegisterFunction("GetGeneralLoreOverride", "MMEExtensionsNative", MME::NarrationEditor::GeneralLore);
        vm->RegisterFunction("GetNarrationOverrideValues", "MMEExtensionsNative", MME::NarrationEditor::Values);
        vm->RegisterFunction("HasNarrationPoolOverrides", "MMEExtensionsNative", MME::NarrationEditor::HasPools);
        vm->RegisterFunction("GetNarrationRevision", "MMEExtensionsNative", MME::NarrationEditor::Revision);
        vm->RegisterFunction("GetNarrationEditorFailure", "MMEExtensionsNative", MME::NarrationEditor::Failure);
        vm->RegisterFunction("ReloadNarrationEditor", "MMEExtensionsNative", MME::NarrationEditor::Reload);
        vm->RegisterFunction("DescribeNarrationEditorReply", "MMEExtensionsNative", MME::NarrationEditor::Describe);
        vm->RegisterFunction("SameToolValue", "MMEExtensionsNative", SameToolValue);
        vm->RegisterFunction("ToolValueAllowed", "MMEExtensionsNative", ToolValueAllowed);
        vm->RegisterFunction("ToolCatalog", "MMEExtensionsNative", ToolCatalog);
        vm->RegisterFunction("PlanTool", "MMEExtensionsNative", PlanTool);
        vm->RegisterFunction("FinishTool", "MMEExtensionsNative", FinishTool);
        MME::NativeRegression::Register(vm);
        vm->RegisterFunction("DiagnosticsEnabled", "MMEExtensionsNative", DiagnosticsEnabled, true);
        vm->RegisterFunction("WriteDiagnostic", "MMEExtensionsNative", WriteDiagnostic, true);
        vm->RegisterFunction("DiagnosticStats", "MMEExtensionsNative", DiagnosticStats);
        vm->RegisterFunction("DiagnosticSummary", "MMEExtensionsNative", DiagnosticSummary);
        vm->RegisterFunction("ExportPapyrusLog", "MMEExtensionsNative", ExportPapyrusLog);
        vm->RegisterFunction("Localize", "MMEExtensionsNative", Localize);
        vm->RegisterFunction("ReloadLocalization", "MMEExtensionsNative", ReloadLocalization);
        vm->RegisterFunction("GetLocalizationLanguage", "MMEExtensionsNative", GetLocalizationLanguage);
        vm->RegisterFunction("GetLocalizationError", "MMEExtensionsNative", GetLocalizationError);
        // Keep registration names synchronized with MMEExtensionsNative.psc.
        // Renaming either side is an API break for existing compiled scripts.
        vm->RegisterFunction("PatronTown", "MMEExtensionsNative", PatronTown);
        vm->RegisterFunction("BottleBuyers", "MMEExtensionsNative", BottleBuyers);
        vm->RegisterFunction("BottleBuyerKind", "MMEExtensionsNative", BottleBuyerKind);
        vm->RegisterFunction("PlayerPatrons", "MMEExtensionsNative", PlayerPatrons);
        vm->RegisterFunction("PlayerPatronsInRange", "MMEExtensionsNative", PlayerPatronsInRange);
        vm->RegisterFunction("PatronPool", "MMEExtensionsNative", PatronPool);
        vm->RegisterFunction("GetPatronCandidates", "MMEExtensionsNative", GetPatronCandidates);
        vm->RegisterFunction("WorkersNearPatrons", "MMEExtensionsNative", WorkersNearPatrons);
        vm->RegisterFunction("NearbyServiceActor", "MMEExtensionsNative", NearbyServiceActor);
        vm->RegisterFunction("ActorPoseState", "MMEExtensionsNative", ActorPoseState);
        vm->RegisterFunction("RoomMaidFacts", "MMEExtensionsNative", RoomMaidFacts);
        vm->RegisterFunction("MilkMagicRoom", "MMEExtensionsNative", MME::Spray::MilkMagicRoom);
        vm->RegisterFunction("CollectMilk", "MMEExtensionsNative", CollectMilk);
        vm->RegisterFunction("BottleStock", "MMEExtensionsNative", BottleStock);
        vm->RegisterFunction("BottleTradeTotals", "MMEExtensionsNative", BottleTradeTotals, true);
        vm->RegisterFunction("PlayCollectionSound", "MMEExtensionsNative", PlayCollectionSound);
        vm->RegisterFunction("ChangedOutfits", "MMEExtensionsNative", ChangedOutfits);
        vm->RegisterFunction("LeakWatchActors", "MMEExtensionsNative", LeakWatchActors);
        vm->RegisterFunction("GetNearbyActors", "MMEExtensionsNative", GetNearbyActors<false>);
        vm->RegisterFunction("GetNearbyServiceActors", "MMEExtensionsNative", GetNearbyActors<true>);
        vm->RegisterFunction("GetShoutActors", "MMEExtensionsNative", GetShoutActors);
        vm->RegisterFunction("GetFormByEditorID", "MMEExtensionsNative", GetFormByEditorID);
        vm->RegisterFunction("GetTopicInfos", "MMEExtensionsNative", GetTopicInfos);
        vm->RegisterFunction("GetPreviousTopicInfo", "MMEExtensionsNative", GetPreviousTopicInfo);
        vm->RegisterFunction("EvaluateTopicInfo", "MMEExtensionsNative", EvaluateTopicInfo);
        vm->RegisterFunction("EvaluateTopicInfoConditions", "MMEExtensionsNative", EvaluateTopicInfoConditions);
        vm->RegisterFunction("DescribeTopicInfoConditions", "MMEExtensionsNative", DescribeTopicInfoConditions);
        vm->RegisterFunction("GetFormSourceFiles", "MMEExtensionsNative", GetFormSourceFiles);
        vm->RegisterFunction("GetParentTopic", "MMEExtensionsNative", GetParentTopic);
        vm->RegisterFunction("IsPlayerMovingOnFoot", "MMEExtensionsNative", IsPlayerMovingOnFoot);
        vm->RegisterFunction("IsActorMovingOnFoot", "MMEExtensionsNative", IsActorMovingOnFoot);
        vm->RegisterFunction("GetMovementAudioAPIVersion", "MMEExtensionsNative", MME::MovementPlayback::APIVersion, true);
        vm->RegisterFunction("GetMovementSoundIDs", "MMEExtensionsNative", MME::MovementPlayback::SoundIDs);
        vm->RegisterFunction("GetMovementSoundIDsForPace", "MMEExtensionsNative", MME::MovementPlayback::SoundIDsForPace);
        vm->RegisterFunction("GetMovementSoundNames", "MMEExtensionsNative", MME::MovementPlayback::SoundNames);
        vm->RegisterFunction("GetMovementSoundName", "MMEExtensionsNative", MME::MovementPlayback::SoundName);
        vm->RegisterFunction("GetMovementSoundForm", "MMEExtensionsNative", MME::MovementPlayback::SoundForm);
        vm->RegisterFunction("ReportMasterLoggingState", "MMEExtensionsNative", ReportMasterLoggingState);
        vm->RegisterFunction("IsBossTrapChest", "MMEExtensionsNative", IsBossTrapChest);
        vm->RegisterFunction("ReportBossChestLoggingSetting", "MMEExtensionsNative", ReportBossChestLoggingSetting);
        vm->RegisterFunction("WatchMilkImpacts", "MMEExtensionsNative", MME::MovementPlayback::WatchImpacts);
        vm->RegisterFunction("TrackSpray", "MMEExtensionsNative", MME::Spray::Track);
        vm->RegisterFunction("BeginMilkMageOrders", "MMEExtensionsNative", MME::Spray::BeginMageOrders);
        vm->RegisterFunction("BeginMilkMageMovement", "MMEExtensionsNative", MME::Spray::BeginMageMovement);
        vm->RegisterFunction("BeginMilkMage", "MMEExtensionsNative", MME::Spray::BeginMage);
        vm->RegisterFunction("CheckMilkCast", "MMEExtensionsNative", CheckMilkCast);
        vm->RegisterFunction("MilkCastReady", "MMEExtensionsNative", MilkCastReady);
        vm->RegisterFunction("MilkNeedsAid", "MMEExtensionsNative", MilkNeedsAid);
        vm->RegisterFunction("MilkSpellPower", "MMEExtensionsNative", MilkSpellPower, true);
        vm->RegisterFunction("MilkVolleyLimit", "MMEExtensionsNative", MilkVolleyLimit);
        vm->RegisterFunction("StartMilkVolley", "MMEExtensionsNative", StartMilkVolley);
        vm->RegisterFunction("MilkVolleyResult", "MMEExtensionsNative", MilkVolleyResult);
        vm->RegisterFunction("AimMilkStream", "MMEExtensionsNative", AimMilkStream);
        vm->RegisterFunction("MilkShotBlocked", "MMEExtensionsNative", MilkShotBlocked);
        vm->RegisterFunction("ClearMilkCover", "MMEExtensionsNative", ClearMilkCover);
        vm->RegisterFunction("RearmMilkMage", "MMEExtensionsNative", MME::Spray::RearmMage);
        vm->RegisterFunction("WatchMilkCombat", "MMEExtensionsNative", MME::Spray::WatchCombat);
        vm->RegisterFunction("TakeSpraySeconds", "MMEExtensionsNative", MME::Spray::TakeSeconds);
        vm->RegisterFunction("TakeSprayHands", "MMEExtensionsNative", MME::Spray::TakeHands);
        vm->RegisterFunction("ListenSprayFrames", "MMEExtensionsNative", MME::Spray::ListenFrames);
        vm->RegisterFunction("NextSprayFrame", "MMEExtensionsNative", MME::Spray::NextFrame, true);
        vm->RegisterFunction("TakeSprayHit", "MMEExtensionsNative", MME::Spray::TakeFrameHit);
        vm->RegisterFunction("CancelSprayFrame", "MMEExtensionsNative", MME::Spray::CancelFrame);
        vm->RegisterFunction("ProbeSprayHand", "MMEExtensionsNative", MME::Spray::ProbeHand);
        vm->RegisterFunction("StopMilkHand", "MMEExtensionsNative", MME::Spray::StopHand);
        vm->RegisterFunction("NextMilkBlast", "MMEExtensionsNative", MME::Spray::NextBlast, true);
        vm->RegisterFunction("MilkBlastHand", "MMEExtensionsNative", MME::Spray::BlastHand, true);
        vm->RegisterFunction("MilkBlastPartner", "MMEExtensionsNative", MME::Spray::BlastPartner, true);
        vm->RegisterFunction("TakeMilkJetContact", "MMEExtensionsNative", MME::Spray::TakeJetContact);
        vm->RegisterFunction("FireMilkLance", "MMEExtensionsNative", MME::Spray::Lance);
        vm->RegisterFunction("AimMilkAttack", "MMEExtensionsNative", MME::Spray::Aim);
        vm->RegisterFunction("MilkAttackResult", "MMEExtensionsNative", MME::Spray::Result);
        vm->RegisterFunction("ProbeMilkHit", "MMEExtensionsNative", MME::Spray::Probe);
        vm->RegisterFunction("MilkHitReady", "MMEExtensionsNative", MME::Spray::HitReady);
        vm->RegisterFunction("TakeMilkHit", "MMEExtensionsNative", MME::Spray::TakeHit);
        vm->RegisterFunction("SprayHands", "MMEExtensionsNative", MME::Spray::Hands);
        vm->RegisterFunction("MilkCastingReady", "MMEExtensionsNative", MME::Spray::MilkCastingReady);
        vm->RegisterFunction("PlayerAttackReady", "MMEExtensionsNative", MME::Spray::PlayerAttackReady);
        vm->RegisterFunction("PlayerMilkHit", "MMEExtensionsNative", PlayerMilkHit);
        vm->RegisterFunction("StartMilkReaction", "MMEExtensionsNative", MME::Spray::StartReaction);
        vm->RegisterFunction("ClaimMilkPush", "MMEExtensionsNative", MME::Spray::ClaimPush);
        vm->RegisterFunction("SprayImpact", "MMEExtensionsNative", MME::Spray::Impact);
        vm->RegisterFunction("SprayFear", "MMEExtensionsNative", MME::Spray::Fear);
        vm->RegisterFunction("SprayFearTimed", "MMEExtensionsNative", MME::Spray::FearTimed);
        vm->RegisterFunction("SprayKnock", "MMEExtensionsNative", MME::Spray::Knock);
        vm->RegisterFunction("PlaceSprayPuddle", "MMEExtensionsNative", MME::MovementPlayback::SprayPuddle);
        vm->RegisterFunction("PlaceMilkPuddle", "MMEExtensionsNative", MME::MovementPlayback::Puddle);
        vm->RegisterFunction("RenewMovementAudio", "MMEExtensionsNative", MME::MovementPlayback::Renew, true);
        vm->RegisterFunction("InvalidateMovementAudio", "MMEExtensionsNative", MME::MovementPlayback::Invalidate, true);
        vm->RegisterFunction("ConfigureMovementAudio", "MMEExtensionsNative", MME::MovementPlayback::Configure);
        vm->RegisterFunction("RemoveMovementAudio", "MMEExtensionsNative", MME::MovementPlayback::Remove);
        vm->RegisterFunction("GetMovementAudioInstance", "MMEExtensionsNative", MME::MovementPlayback::Instance, true);
        MME::Fullness::Register(vm);
        MME::PlayerMilkBar::Register(vm, gMasterTraceEnabled);
        vm->RegisterFunction("IsOrdinaryMimicChest", "MMEExtensionsNative", MME::MimicSafety::Ordinary);
        vm->RegisterFunction("SetMimicPathSprint", "MMEExtensionsNative", MME::MimicSafety::SetPathSprint);
        vm->RegisterFunction("IsSafeMimicChest", "MMEExtensionsNative", MME::MimicSafety::Eligible);
        vm->RegisterFunction("GetWormChestBlockReason", "MMEExtensionsNative", MME::MimicSafety::WormReason);
        vm->RegisterFunction("IsSafeWormChest", "MMEExtensionsNative", MME::MimicSafety::WormEligible);
        vm->RegisterFunction("InspectFeeding", "MMEExtensionsNative", MME::Feeding::Inspect);
        // A session check only reads the atomic counter. It doesn't need the game thread.
        vm->RegisterFunction("MilkFXState", "MMEExtensionsNative", MME::MilkFXObserver::State);
        vm->RegisterFunction("ExpectMilkFX", "MMEExtensionsNative", MME::MilkFXObserver::Expect);
        vm->RegisterFunction("MilkFXTriggers", "MMEExtensionsNative", MilkFXTriggers);
        vm->RegisterFunction("RosterText", "MMEExtensionsNative", RosterText, true);
        vm->RegisterFunction("BodyMaid", "MMEExtensionsNative", BodyMaid);
        vm->RegisterFunction("RosterFacts", "MMEExtensionsNative", RosterFacts);
        vm->RegisterFunction("FollowerFacts", "MMEExtensionsNative", FollowerFacts);
        vm->RegisterFunction("OfferSmartNarration", "MMEExtensionsNative", OfferSmartNarration, true);
        vm->RegisterFunction("ClaimSmartNarration", "MMEExtensionsNative", ClaimSmartNarration, true);
        vm->RegisterFunction("FinishSmartNarration", "MMEExtensionsNative", FinishSmartNarration, true);
        vm->RegisterFunction("GetMovementSlapSession", "MMEExtensionsNative", GetMovementSlapSession, true);
        vm->RegisterFunction("SetMilkBlastSpeed", "MMEExtensionsNative", SetMilkBlastSpeed);
        vm->RegisterFunction("MilkLeakTime", "MMEExtensionsNative", MilkLeakTime);
        vm->RegisterFunction("BeginMilkLeak", "MMEExtensionsNative", BeginMilkLeak);
        vm->RegisterFunction("EndMilkLeak", "MMEExtensionsNative", EndMilkLeak);
        vm->RegisterFunction("IsArousalCandidate", "MMEExtensionsNative", IsArousalCandidate);
        vm->RegisterFunction("BeginBodyUpdate", "MMEExtensionsNative", BeginBodyUpdate, true);
        vm->RegisterFunction("EndBodyUpdate", "MMEExtensionsNative", EndBodyUpdate, true);
        vm->RegisterFunction("BeginNearbyScan", "MMEExtensionsNative", BeginNearbyScan);
        vm->RegisterFunction("EndNearbyScan", "MMEExtensionsNative", EndNearbyScan);
        vm->RegisterFunction("BeginActorPromptRefresh", "MMEExtensionsNative", BeginActorPromptRefresh);
        vm->RegisterFunction("EndActorPromptRefresh", "MMEExtensionsNative", EndActorPromptRefresh);
        vm->RegisterFunction("GetArousalFrameworkKind", "MMEExtensionsNative", GetArousalFrameworkKind);
        vm->RegisterFunction("GetMaidBodyFailureReason", "MMEExtensionsNative", GetMaidBodyFailureReason);
        vm->RegisterFunction("IsBodyMorphAvailable", "MMEExtensionsNative", IsBodyMorphAvailable);
        vm->RegisterFunction("ApplyMaidBodyMorphs", "MMEExtensionsNative", ApplyMaidBodyMorphs);
        SKSE::log::info("Native scanner registered");
        return true;
    }

    void SendLifecycleEvent(const char* reason)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        if (!source) {
            SKSE::log::error("Mod callback source unavailable for {}", reason);
            return;
        }

        SKSE::ModCallbackEvent event{
            RE::BSFixedString(kLifecycleEvent),
            RE::BSFixedString(reason),
            0.0F,
            RE::PlayerCharacter::GetSingleton()
        };
        source->SendEvent(&event);
        SKSE::log::info("Lifecycle event sent: {}", reason);
    }

    void SendMMEEffectEvent(RE::TESObjectREFR* target, RE::TESForm* effect, bool applied)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        if (!source || !target || !effect) {
            return;
        }

        // Preserve both public events for other mods and earlier saves. The
        // controller listens only for conversion once it supplies its effects.
        const auto local = effect->GetLocalFormID();
        SKSE::ModCallbackEvent event{
            RE::BSFixedString(applied ? kMMEEffectEvent : kMMEEffectRemovedEvent),
            RE::BSFixedString("MilkModNEW.esp"),
            static_cast<float>(local),
            target
        };
        source->SendEvent(&event);
        if (!gCreationEffects.Matches(effect->GetFormID())) return;
        event.eventName = RE::BSFixedString(applied ? kCreationApplied : kCreationRemoved);
        source->SendEvent(&event);
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("MME conversion {}: target {:08X}, effect {:06X}", applied ? "applied" : "removed", target->GetFormID(), local);
        }
    }

    std::uint64_t ActiveEffectKey(RE::TESObjectREFR* target, std::uint16_t uniqueID)
    {
        return (static_cast<std::uint64_t>(target->GetFormID()) << 16) | uniqueID;
    }

    std::unordered_map<std::uint64_t, RE::FormID> g_mmeActiveEffects;
    std::unordered_map<RE::FormID, RE::FormID> g_pendingMMEEffects;

    // MagicEffectApply identifies the base MGEF; ActiveEffectApplyRemove supplies
    // the unique runtime instance. Pairing both lets removal events name the exact
    // MME effect without unsafe VR ActiveEffect-list traversal.

    void SendPotionEvent(RE::Actor* actor, RE::TESForm* potion)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        auto* sourceFile = potion ? potion->GetFile(0) : nullptr;
        if (!source || !actor || !potion || !sourceFile) {
            return;
        }
        // Source filename + local ID survives arbitrary load order and is safely
        // reconstructed with Game.GetFormFromFile on the Papyrus side.
        SKSE::ModCallbackEvent event{
            RE::BSFixedString(kPotionEvent),
            RE::BSFixedString(sourceFile->GetFilename()),
            static_cast<float>(potion->GetLocalFormID()),
            actor
        };
        source->SendEvent(&event);
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("potion equip sent: actor {:08X}, {}:{:06X}", actor->GetFormID(), sourceFile->GetFilename(), potion->GetLocalFormID());
        }
    }

    void SendArmorEvent(RE::Actor* actor, RE::TESObjectARMO* armor, bool equipped)
    {
        auto* source = SKSE::GetModCallbackEventSource();
        auto* sourceFile = armor ? armor->GetFile(0) : nullptr;
        if (!source || !actor || !armor || !sourceFile) {
            return;
        }
        if (MME::Spray::IsMageShield(actor, armor)) return;
        if (MME::IsCreatureSkin(actor->GetFormID(), armor)) {
            if (gMasterTraceEnabled.load()) {
                const auto count = ++gSkippedSkins;
                if ((count & (count - 1)) == 0) {
                    SKSE::log::info("creature skin events skipped: {} | {} actor {:08X}, {}:{:06X}", count, equipped ? "equip" : "unequip", actor->GetFormID(), sourceFile->GetFilename(), armor->GetLocalFormID());
                }
            }
            return;
        }
        // Stop the event here. Returning from Papyrus would still start a stack.
        if (!gArmorEvents.Allow(actor->GetFormID(), armor->GetFormID(), equipped, IsDeadOrDying(actor))) {
            if (gMasterTraceEnabled.load()) {
                const auto count = ++gSkippedArmorEvents;
                if ((count & (count - 1)) == 0) {
                    SKSE::log::info("armor events skipped after death: {} | actor {:08X}, {}:{:06X}", count, actor->GetFormID(), sourceFile->GetFilename(), armor->GetLocalFormID());
                }
            }
            return;
        }
        SKSE::ModCallbackEvent event{
            RE::BSFixedString(equipped ? kArmorEvent : kArmorUnequippedEvent),
            RE::BSFixedString(sourceFile->GetFilename()),
            static_cast<float>(armor->GetLocalFormID()),
            actor
        };
        source->SendEvent(&event);
        if (gMasterTraceEnabled.load()) {
            SKSE::log::info("armor {} sent: actor {:08X}, {}:{:06X}", equipped ? "equip" : "unequip", actor->GetFormID(), sourceFile->GetFilename(), armor->GetLocalFormID());
        }
    }

    class LifecycleEventSink final :
        public RE::BSTEventSink<RE::BGSActorCellEvent>,
        public RE::BSTEventSink<RE::TESCombatEvent>,
        public RE::BSTEventSink<RE::TESDeathEvent>,
        public RE::BSTEventSink<RE::TESWaitStopEvent>,
        public RE::BSTEventSink<RE::TESSleepStopEvent>,
        public RE::BSTEventSink<RE::TESActorLocationChangeEvent>,
        public RE::BSTEventSink<RE::TESLoadGameEvent>,
        public RE::BSTEventSink<RE::TESMagicEffectApplyEvent>,
        public RE::BSTEventSink<RE::TESActiveEffectApplyRemoveEvent>,
        public RE::BSTEventSink<RE::TESEquipEvent>,
        public RE::BSTEventSink<RE::TESActivateEvent>,
        public RE::BSTEventSink<RE::MenuOpenCloseEvent>
    {
        RE::FormID playerJetEffect{};

    public:
        static LifecycleEventSink* GetSingleton()
        {
            static LifecycleEventSink singleton;
            return std::addressof(singleton);
        }

        void Register()
        {
            auto* files = RE::TESDataHandler::GetSingleton();
            if (files && files->LookupModByName("MMESprayTest.esp")) {
                if (auto* effect = files->LookupForm<RE::EffectSetting>(0x827, "MMESprayTest.esp"))
                    playerJetEffect = effect->GetFormID();
            }
            auto* holder = RE::ScriptEventSourceHolder::GetSingleton();
            if (auto* player = RE::PlayerCharacter::GetSingleton()) {
                player->AsBGSActorCellEventSource()->AddEventSink(this);
            }
            holder->AddEventSink<RE::TESCellFullyLoadedEvent>(MME::MimicSafety::CellSink::Get());
            holder->AddEventSink<RE::TESCombatEvent>(this);
            holder->AddEventSink<RE::TESDeathEvent>(this);
            holder->AddEventSink<RE::TESWaitStopEvent>(this);
            holder->AddEventSink<RE::TESSleepStopEvent>(this);
            holder->AddEventSink<RE::TESActorLocationChangeEvent>(this);
            holder->AddEventSink<RE::TESLoadGameEvent>(this);
            holder->AddEventSink<RE::TESMagicEffectApplyEvent>(this);
            holder->AddEventSink<RE::TESActiveEffectApplyRemoveEvent>(this);
            holder->AddEventSink<RE::TESEquipEvent>(this);
            holder->AddEventSink<RE::TESActivateEvent>(this);
            RE::UI::GetSingleton()->AddEventSink<RE::MenuOpenCloseEvent>(this);
            SKSE::log::info("Lifecycle event sinks registered");
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESDeathEvent* event, RE::BSTEventSource<RE::TESDeathEvent>*) override
        {
            if (event && event->dead && event->actorDying.get() == RE::PlayerCharacter::GetSingleton()) {
                MME::PlayerMilkBar::Reset();
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        // A shop can share its parent location with the street. Only the player
        // crossing into a cell matters, not the other cells loading around it.
        RE::BSEventNotifyControl ProcessEvent(
            const RE::BGSActorCellEvent* event, RE::BSTEventSource<RE::BGSActorCellEvent>*) override
        {
            if (event && event->flags.get() == RE::BGSActorCellEvent::CellFlag::kEnter &&
                event->actor.get().get() == RE::PlayerCharacter::GetSingleton()) {
                auto* source = SKSE::GetModCallbackEventSource();
                auto* cell = RE::TESForm::LookupByID<RE::TESObjectCELL>(event->cellID);
                if (source && cell) {
                    SKSE::ModCallbackEvent wake{ RE::BSFixedString("MMEExt_BottleCellEntered"), {}, 0.0F, cell };
                    source->SendEvent(&wake);
                }
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        // Player aliases can miss combat start. An enemy targeting the player wakes the roster too.
        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESCombatEvent* event, RE::BSTEventSource<RE::TESCombatEvent>*) override
        {
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (player && event && (event->actor.get() == player || event->targetActor.get() == player)) {
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent wake{ RE::BSFixedString("MMEExt_CombatChanged"), {}, 0.0F, player };
                    source->SendEvent(&wake);
                }
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESWaitStopEvent*, RE::BSTEventSource<RE::TESWaitStopEvent>*) override
        {
            SendLifecycleEvent("wait");
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESSleepStopEvent*, RE::BSTEventSource<RE::TESSleepStopEvent>*) override
        {
            SendLifecycleEvent("sleep");
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESActorLocationChangeEvent* event,
            RE::BSTEventSource<RE::TESActorLocationChangeEvent>*) override
        {
            if (event && event->actor.get() == RE::PlayerCharacter::GetSingleton() && event->oldLoc != event->newLoc) {
                const auto oldVenue = FindSocialVenue(event->oldLoc);
                const auto newVenue = FindSocialVenue(event->newLoc);
                if (oldVenue.location != newVenue.location) {
                    // Publish the destination first. Papyrus can retain one
                    // shared pending drink across city/inn/palace boundaries,
                    // then safely ignore the following exit for the old venue.
                    SendSocialVenueEvent(kInnPalaceEnteredEvent, newVenue);
                    SendSocialVenueEvent(kInnPalaceExitedEvent, oldVenue);
                }
                SendLifecycleEvent("location");
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESLoadGameEvent*, RE::BSTEventSource<RE::TESLoadGameEvent>*) override
        {
            // Runtime ActiveEffect unique IDs do not survive load. Clear both
            // pairing maps before asking Papyrus to rebuild controller state.
            g_mmeActiveEffects.clear();
            g_pendingMMEEffects.clear();
            SendLifecycleEvent("load");
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESMagicEffectApplyEvent* event,
            RE::BSTEventSource<RE::TESMagicEffectApplyEvent>*) override
        {
            if (!event || !event->target) {
                return RE::BSEventNotifyControl::kContinue;
            }

            if (playerJetEffect && event->magicEffect == playerJetEffect && event->caster && event->caster->IsPlayerRef()) {
                MME::Spray::ConfirmJetEffect(event->target->As<RE::Actor>());
                return RE::BSEventNotifyControl::kContinue;
            }

            // Publish immediately and cache per actor. The following active-effect
            // event may need this base form, especially on VR.
            auto* effect = RE::TESForm::LookupByID(event->magicEffect);
            auto* sourceFile = effect ? effect->GetFile(0) : nullptr;
            if (sourceFile && _stricmp(sourceFile->GetFilename().data(), "MilkModNEW.esp") == 0) {
                g_pendingMMEEffects[event->target->GetFormID()] = effect->GetFormID();
                SendMMEEffectEvent(event->target.get(), effect, true);
            } else if (sourceFile && _stricmp(sourceFile->GetFilename().data(), "DW.esp") == 0 &&
                       (effect->GetLocalFormID() == 0x8B5 || effect->GetLocalFormID() == 0x8B6)) {
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent signal{RE::BSFixedString("MMEExtensions_DWMilk"), RE::BSFixedString("DW.esp"),
                                                   0.0F, event->target.get()};
                    source->SendEvent(&signal);
                }
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESActiveEffectApplyRemoveEvent* event,
            RE::BSTEventSource<RE::TESActiveEffectApplyRemoveEvent>*) override
        {
            if (!event || !event->target) {
                return RE::BSEventNotifyControl::kContinue;
            }

            const auto key = ActiveEffectKey(event->target.get(), event->activeEffectUniqueID);
            if (event->isApplied) {
                bool tracked = false;
                // CommonLibSSE-NG documents active-effect traversal as unsafe
                // on VR. TESMagicEffectApplyEvent has already published and
                // cached the exact MME effect, so VR pairs that cache with this
                // unique active-effect ID instead of touching the incompatible
                // ActiveEffect list layout.
                if (!REL::Module::IsVR()) {
                    auto* actor = event->target->As<RE::Actor>();
                    auto* magicTarget = actor ? actor->AsMagicTarget() : nullptr;
                    auto* effects = magicTarget ? magicTarget->GetActiveEffectList() : nullptr;
                    if (effects) {
                        for (auto* activeEffect : *effects) {
                            if (!activeEffect || activeEffect->usUniqueID != event->activeEffectUniqueID) {
                                continue;
                            }
                            auto* effect = activeEffect->GetBaseObject();
                            auto* sourceFile = effect ? effect->GetFile(0) : nullptr;
                            if (sourceFile && _stricmp(sourceFile->GetFilename().data(), "MilkModNEW.esp") == 0) {
                                g_mmeActiveEffects[key] = effect->GetFormID();
                                tracked = true;
                            }
                            break;
                        }
                    }
                }
                const auto pending = g_pendingMMEEffects.find(event->target->GetFormID());
                if (!tracked && pending != g_pendingMMEEffects.end()) {
                    g_mmeActiveEffects[key] = pending->second;
                    tracked = true;
                }
                if (pending != g_pendingMMEEffects.end()) {
                    g_pendingMMEEffects.erase(pending);
                }
            } else {
                const auto found = g_mmeActiveEffects.find(key);
                if (found != g_mmeActiveEffects.end()) {
                    auto* effect = RE::TESForm::LookupByID(found->second);
                    SendMMEEffectEvent(event->target.get(), effect, false);
                    g_mmeActiveEffects.erase(found);
                }
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESEquipEvent* event,
            RE::BSTEventSource<RE::TESEquipEvent>*) override
        {
            if (!event || !event->actor) {
                return RE::BSEventNotifyControl::kContinue;
            }
            // Player potion consumption is owned by the quest alias because the
            // engine does not consistently publish it through TESEquipEvent.
            // This global sink covers NPC consumables plus all armor candidates.
            auto* actor = event->actor->As<RE::Actor>();
            auto* item = RE::TESForm::LookupByID(event->baseObject);
            if (event->equipped && actor && item && item->GetFormType() == RE::FormType::AlchemyItem &&
                actor != RE::PlayerCharacter::GetSingleton()) {
                SendPotionEvent(actor, item);
            } else if (actor && item && item->GetFormType() == RE::FormType::Armor) {
                auto* armor = item->As<RE::TESObjectARMO>();
                if (armor && armor->GetSlotMask().any(RE::BIPED_MODEL::BipedObjectSlot::kBody))
                    InvalidateOutfit(actor->GetFormID());
                SendArmorEvent(actor, armor, event->equipped);
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::TESActivateEvent* event,
            RE::BSTEventSource<RE::TESActivateEvent>*) override
        {
            if (!event || !event->objectActivated || !event->actionRef) {
                return RE::BSEventNotifyControl::kContinue;
            }
            auto* activator = event->actionRef->As<RE::Actor>();
            // Player activation fires before lockpicking succeeds. Dispatch the
            // player's trap only when ContainerMenu proves the chest opened.
            if (activator && activator != RE::PlayerCharacter::GetSingleton()) {
                ProcessOpenedDungeonChest(event->objectActivated.get(), activator);
            }
            return RE::BSEventNotifyControl::kContinue;
        }

        RE::BSEventNotifyControl ProcessEvent(
            const RE::MenuOpenCloseEvent* event,
            RE::BSTEventSource<RE::MenuOpenCloseEvent>*) override
        {
            if (event && event->menuName == "Dialogue Menu")
                MME::DialogueTrace::Menu(event->opening, gMasterTraceEnabled);
            // Papyrus OnUpdate pauses with the game. Publish menu entry so the
            // owned movement loop is stopped even while its watchdog is paused.
            if (event && event->opening) {
                SKSE::GetTaskInterface()->AddTask([] { MME::MovementPlayback::Pause(); });
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    const SKSE::ModCallbackEvent pauseEvent{
                        "MMEExtensions_MovementSlapPause", event->menuName, 0.0F, nullptr };
                    source->SendEvent(&pauseEvent);
                }
            }
            if (!event || event->menuName != RE::ContainerMenu::MENU_NAME) {
                return RE::BSEventNotifyControl::kContinue;
            }
            MME::FollowerTrade::Menu(event->opening, gMasterTraceEnabled.load());
            if (!event->opening) return RE::BSEventNotifyControl::kContinue;
            const auto targetHandle = RE::ContainerMenu::GetTargetRefHandle();
            RE::NiPointer<RE::TESObjectREFR> target;
            RE::LookupReferenceByHandle(targetHandle, target);
            ProcessOpenedDungeonChest(target.get(), RE::PlayerCharacter::GetSingleton());
            return RE::BSEventNotifyControl::kContinue;
        }
    };

    class DiagnosticSink final : public spdlog::sinks::base_sink<spdlog::details::null_mutex>
    {
        // Diagnostics orders both sources under the same lock.
        void sink_it_(const spdlog::details::log_msg& message) override
        {
            const int severity = message.level >= spdlog::level::err ? 2 : (message.level >= spdlog::level::warn ? 1 : 0);
            MME::Diagnostics::Write(MME::Diagnostics::Origin::Native,
                {message.payload.data(), message.payload.size()}, severity, severity > 0);
        }
        void flush_() override {}
    };

    void InitializeLogging(const SKSE::LoadInterface* skse)
    {
        const auto runtime = "DLL " + SKSE::GetPluginVersion().string() + " | runtime " + skse->RuntimeVersion().string();
        MME::Diagnostics::Initialize(SKSE::log::log_directory().value_or(std::filesystem::path{}), runtime);
        spdlog::set_default_logger(std::make_shared<spdlog::logger>("MME", std::make_shared<DiagnosticSink>()));
        const auto saved = std::string_view(SavedMasterLoggingState());
        ReportMasterLoggingState(nullptr, saved == "ON", "startup");
        if (saved.starts_with("unknown")) SKSE::log::warn("[MME Settings] {}", saved);
        if (gMasterTraceEnabled.load()) SKSE::log::info("[MME Startup] {}", runtime);
    }

    // Preserve the winning guard dialogue, including its voice and translations.
    // The spray pose faction follows the equipped spell, even before the first hit.
    void InstallSprayGreetings()
    {
        auto* data = RE::TESDataHandler::GetSingleton();
        if (!data || !data->LookupModByName("MMESprayTest.esp")) {
            return;
        }
        auto* pose = data->LookupForm<RE::TESFaction>(0x806, "MMESprayTest.esp");
        if (!pose || !data->LookupForm<RE::SpellItem>(0x804, "MMESprayTest.esp")) {
            SKSE::log::warn("[Milk Spray] Missing pose marker, leaving greetings unchanged");
            return;
        }
        for (auto id : { 0xD27E1u, 0xD27E2u }) {
            auto* info = RE::TESForm::LookupByID<RE::TESTopicInfo>(id);
            if (!info || !info->objConditions.head) {
                SKSE::log::warn("[Milk Spray] Missing guard conditions for {:08X}", id);
                continue;
            }
            auto* check = new RE::TESConditionItem();
            check->data.object = RE::CONDITIONITEMOBJECT::kTarget;
            check->data.functionData.function = RE::FUNCTION_DATA::FunctionID::kGetInFaction;
            check->data.functionData.params[0] = pose;
            check->data.comparisonValue.f = 0.0F;
            check->next = info->objConditions.head;
            info->objConditions.head = check;
            if (gMasterTraceEnabled.load()) {
                SKSE::log::info("[Milk Spray] Guard greeting {:08X} skips spray pose", id);
            }
        }
    }

    void OnSKSEMessage(SKSE::MessagingInterface::Message* message)
    {
        if (message->type == SKSE::MessagingInterface::kPostLoad) MME::Fullness::RegisterOAR();
        if (message->type == SKSE::MessagingInterface::kPreLoadGame ||
            message->type == SKSE::MessagingInterface::kNewGame) {
            gArmorEvents.Reset();
            if (message->type == SKSE::MessagingInterface::kPreLoadGame) gCreationEffects.PrepareLoad();
            else gCreationEffects.Select(0, 0);
            gSkippedArmorEvents.store(0);
            gSkippedSkins.store(0);
            MME::ActorPreparation::Reset();
            InvalidateOutfit(0);
            MME::Fullness::Reset();
            MME::PlayerMilkBar::Reset();
            MME::Spray::Reset();
            MME::Cover::Reset();
            MME::Combat::Reset();
            MME::MilkFXObserver::Reset();
            MME::MovementPlayback::Reset();
            MME::DwemerAttachments::Invalidate();
            MME::FittingReply::Reset();
            MME::FollowerTrade::Reset();
            gMovementSlapSession.fetch_add(1);
            MME::NativeRegression::Reset();
            MME::Diagnostics::BeginSession(GetMovementSlapSession(nullptr));
            MME::Patrons::Reset(gMovementSlapSession.load());
            gMilkLeakGate.Reset(gMovementSlapSession.load());
            gNearbyScanGate.Reset(gMovementSlapSession.load());
            gBodyGate.Reset(gMovementSlapSession.load());
            gSmartNarration.Reset();
            gPromptRefreshGate.Reset(gMovementSlapSession.load());
            MME::LockProtection::ResetSession();
            MME::NarrationEditor::ResetSession();
            std::scoped_lock lock(gMaidMorphFailureMutex);
            gMaidMorphFailures.clear();
        }
        // Event sources and loaded forms are ready only after DataLoaded.
        if (message->type == SKSE::MessagingInterface::kDataLoaded) {
            MME::NarrationEditor::Invalidate();
            InstallSprayGreetings();
            MME::Spray::Initialize(gMasterTraceEnabled);
            InitializeSocialVenueForms();
            InitializeCreatureArmor();
            MME::MilkSurvival::Initialize(gMasterTraceEnabled.load());
            MME::MilkFXObserver::Initialize(gMasterTraceEnabled);
            MME::MovementPlayback::Initialize();
            LifecycleEventSink::GetSingleton()->Register();
            MME::DwemerAttachments::Initialize();
            MME::FittingReply::Install(gMasterTraceEnabled);
            MME::FollowerTrade::Install();
        }
    }
}

bool MME::IsCreatureSkin(std::uint32_t actor, const RE::TESObjectARMO* armor)
{
    return gCreatureArmor.Matches(actor, armor);
}

SKSEPluginLoad(const SKSE::LoadInterface* skse)
{
    // CommonLib's default logger truncates the file even when diagnostics are off.
    SKSE::Init(skse, SKSE::InitInfo{ .log = false });
    InitializeLogging(skse);

    SKSE::GetMessagingInterface()->RegisterListener(OnSKSEMessage);
    SKSE::GetPapyrusInterface()->Register(RegisterPapyrus);
    return true;
}
