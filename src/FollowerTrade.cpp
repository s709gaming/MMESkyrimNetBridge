#include "../include/FollowerTrade.h"
#include <SKSE/SKSE.h>
#include <RE/Skyrim.h>
#include <RE/E/ExtraOutfitItem.h>
#include <RE/N/NativeFunction.h>
#include <chrono>
#include <map>
#include <mutex>
#include <set>
#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <MinHook.h>

namespace MME::FollowerTrade
{
    namespace
    {
        using Clock = std::chrono::steady_clock;
        using MenuType = RE::ContainerMenu;
        constexpr std::uint32_t recordType = 0x54524445; // TRDE
        constexpr std::uint32_t takenType = 0x54414B45; // TAKE
        struct Taken
        {
            RE::FormID actor;
            RE::FormID outfit;
            RE::FormID armor;
            auto operator<=>(const Taken&) const = default;
        };
        struct Outfit
        {
            RE::FormID actor;
            RE::FormID outfit;
            RE::FormID replacement;
            bool operator==(const Outfit&) const = default;
        };
        std::mutex outfitMutex;
        std::map<RE::FormID, Outfit> traded;
        // Dismissal lets Skyrim dress her again. Never offer those free replacements twice.
        std::set<Taken> taken;
        unsigned session{};
        void RestoreReplacement(Outfit saved, unsigned epoch);
        bool installed{};
        using InitOutfit = void (*)(RE::InventoryChanges*, RE::BGSOutfit*, std::uint16_t);
        InitOutfit original{};

        // Skyrim can recreate the entire default outfit when the last piece leaves the NPC.
        void Init(RE::InventoryChanges* inv, RE::BGSOutfit* outfit, std::uint16_t level)
        {
            if (inv && inv->owner && outfit) {
                std::scoped_lock lock(outfitMutex);
                const auto it = traded.find(inv->owner->GetFormID());
                if (it != traded.end() && it->second.outfit == outfit->GetFormID()) {
                    // The engine can unequip an existing replacement during this rebuild.
                    if (it->second.replacement)
                        SKSE::GetTaskInterface()->AddTask([saved = it->second, epoch = session] {
                            RestoreReplacement(saved, epoch);
                        });
                    return;
                }
            }
            original(inv, outfit, level);
        }

        void Release(RE::StaticFunctionTag*, RE::Actor* actor)
        {
            if (!actor) return;
            std::scoped_lock lock(outfitMutex);
            traded.erase(actor->GetFormID());
        }
        struct Piece
        {
            RE::FormID armor;
            RE::FormID owner;
            std::uint16_t serial;
            bool temporaryID;
            std::unique_ptr<RE::ExtraOutfitItem> tag;
        };
        struct Request
        {
            RE::FormID actor{};
            bool reveal{};
            Clock::time_point start{};
        };
        std::mutex mutex;
        Request pending;
        // Only menu events and game lifecycle callbacks touch the open trade.
        Request active;
        std::vector<Piece> pieces;
        std::vector<RE::FormID> previousArmor;
        std::uint64_t generation{};

        bool BodyArmor(RE::TESBoundObject& item)
        {
            auto* armor = item.As<RE::TESObjectARMO>();
            return armor && armor->GetPlayable() && armor->GetSlotMask().any(RE::BIPED_MODEL::BipedObjectSlot::kBody);
        }

        // Non-teammates can stay undressed after a swap. Only fill an empty slot
        // when the player gave one unambiguous replacement in this trade.
        RE::FormID WearReplacement(RE::Actor* actor, RE::FormID expected = 0)
        {
            if (actor->IsDead() || actor->GetWornArmor(RE::BIPED_MODEL::BipedObjectSlot::kBody)) return 0;
            RE::TESBoundObject* gift = nullptr;
            for (const auto& [item, data] : actor->GetInventory(BodyArmor, true)) {
                if (data.first < 1) continue;
                if (expected ? item->GetFormID() != expected :
                    std::ranges::find(previousArmor, item->GetFormID()) != previousArmor.end()) continue;
                if (gift || data.first != 1 || !data.second || data.second->IsQuestObject()) return 0;
                if (data.second->extraLists) {
                    for (auto* list : *data.second->extraLists) {
                        if (list && (list->HasType<RE::ExtraCannotWear>() || list->HasType<RE::ExtraOutfitItem>())) return 0;
                    }
                }
                gift = item;
            }
            if (!gift) return 0;
            RE::ActorEquipManager::GetSingleton()->EquipObject(actor, gift);
            return gift->GetFormID();
        }

        void RestoreReplacement(Outfit saved, unsigned epoch)
        {
            {
                std::scoped_lock lock(outfitMutex);
                const auto it = traded.find(saved.actor);
                if (epoch != session || it == traded.end() || it->second != saved) return;
            }
            auto* actor = RE::TESForm::LookupByID<RE::Actor>(saved.actor);
            if (!actor || actor->IsDisabled() || actor->IsDeleted()) return;
            auto* base = actor->GetActorBase();
            if (base && base->defaultOutfit && base->defaultOutfit->GetFormID() == saved.outfit)
                WearReplacement(actor, saved.replacement);
        }

        bool Prepare(RE::StaticFunctionTag*, RE::Actor* actor, bool reveal)
        {
            if (!actor || actor->IsPlayerRef()) return false;
            std::scoped_lock lock(mutex);
            if (active.actor || (pending.actor && Clock::now() - pending.start < 2s)) return false;
            pending = { actor->GetFormID(), reveal && installed, Clock::now() };
            return true;
        }

        void Reveal(RE::Actor* actor)
        {
            auto* base = actor->GetActorBase();
            auto* outfit = base ? base->defaultOutfit : nullptr;
            auto* inv = actor->GetInventoryChanges();
            if (!outfit || !inv || !inv->entryList) return;
            for (auto* entry : *inv->entryList) {
                if (!entry || !entry->object || !entry->extraLists || !entry->object->IsArmor() ||
                    !entry->object->GetPlayable() || entry->IsQuestObject()) continue;
                for (auto* list : *entry->extraLists) {
                    if (!list || list->GetCount() != 1 || list->HasType<RE::ExtraCannotWear>()) continue;
                    auto* tag = list->GetByType<RE::ExtraOutfitItem>();
                    if (!tag || tag->id != outfit->GetFormID()) continue;
                    {
                        std::scoped_lock lock(outfitMutex);
                        if (taken.contains({active.actor, tag->id, entry->object->GetFormID()})) continue;
                    }
                    // Identify the actual piece even when the player gives her an identical one.
                    auto* id = list->GetByType<RE::ExtraUniqueID>();
                    if (id && !id->uniqueID) continue;
                    const bool temporary = !id;
                    if (temporary) {
                        const auto serial = inv->GetNextUniqueID();
                        if (!serial) continue;
                        id = new RE::ExtraUniqueID(actor->GetFormID(), serial);
                        list->Add(id);
                    }
                    if (!list->Remove(RE::ExtraDataType::kOutfitItem, tag)) {
                        if (temporary) list->RemoveByType(RE::ExtraDataType::kUniqueID);
                        continue;
                    }
                    tag->next = nullptr;
                    pieces.push_back({ entry->object->GetFormID(), id->baseID, id->uniqueID, temporary,
                        std::unique_ptr<RE::ExtraOutfitItem>(tag) });
                }
            }
        }

        void Restore(bool trace)
        {
            auto* actor = RE::TESForm::LookupByID<RE::Actor>(active.actor);
            auto* inv = actor ? actor->GetInventoryChanges() : nullptr;
            std::size_t restored = 0;
            if (inv && inv->entryList && !pieces.empty()) {
                // Re-read the inventory. A transfer may have freed the original list.
                for (auto* entry : *inv->entryList) {
                    if (!entry || !entry->object || !entry->extraLists) continue;
                    for (auto* list : *entry->extraLists) {
                        auto* id = list ? list->GetByType<RE::ExtraUniqueID>() : nullptr;
                        if (!id) continue;
                        for (auto& piece : pieces) {
                            if (!piece.tag || piece.armor != entry->object->GetFormID() ||
                                piece.owner != id->baseID || piece.serial != id->uniqueID) continue;
                            if (!list->HasType<RE::ExtraOutfitItem>()) {
                                list->Add(piece.tag.release());
                                if (!list->HasType<RE::ExtraOutfitItem>()) {
                                    SKSE::log::error("[MME Trade] restore failed actor={:08X} armor={:08X} missing outfit tag", active.actor, piece.armor);
                                    break;
                                }
                            } else piece.tag.reset();
                            if (piece.temporaryID) list->RemoveByType(RE::ExtraDataType::kUniqueID);
                            ++restored;
                            break;
                        }
                    }
                }
            } else if (!pieces.empty()) {
                SKSE::log::error("[MME Trade] restore failed actor={:08X} inventory unavailable", active.actor);
            }
            if (actor && inv && active.reveal) {
                auto* worn = actor->GetWornArmor(RE::BIPED_MODEL::BipedObjectSlot::kBody);
                auto replacement = worn ? worn->GetFormID() : WearReplacement(actor);
                std::scoped_lock lock(outfitMutex);
                for (const auto& piece : pieces) {
                    if (!piece.tag) continue;
                    taken.insert({active.actor, piece.tag->id, piece.armor});
                    auto& saved = traded[active.actor];
                    if (saved.outfit != piece.tag->id) saved = {active.actor, piece.tag->id, 0};
                }
                if (auto it = traded.find(active.actor); it != traded.end()) {
                    if (!worn) it->second.replacement = replacement;
                    else if (it->second.replacement != replacement) it->second.replacement = 0;
                }
            }
            if (trace) SKSE::log::info("[MME Trade] closed actor={:08X} revealed={} restored={}", active.actor, pieces.size(), restored);
            previousArmor.clear();
            pieces.clear();
            active = {};
            ++generation;
        }
    }

    void Menu(bool opening, bool trace)
    {
        std::scoped_lock lock(mutex);
        if (!opening) {
            if (active.actor) Restore(trace);
            return;
        }
        const auto request = std::exchange(pending, Request{});
        if (!request.actor || Clock::now() - request.start > 2s || active.actor) return;
        const auto token = ++generation;
        active = request;
        active.reveal = false;
        // SkyUI builds the list on open. Refresh once after it has a verified NPC target.
        SKSE::GetTaskInterface()->AddTask([token, trace, reveal = request.reveal] {
            auto menu = RE::UI::GetSingleton()->GetMenu<MenuType>();
            std::scoped_lock guard(mutex);
            if (token != generation) return;
            RE::NiPointer<RE::TESObjectREFR> ref;
            RE::LookupReferenceByHandle(MenuType::GetTargetRefHandle(), ref);
            auto* actor = ref ? ref->As<RE::Actor>() : nullptr;
            if (!menu || !actor || actor->GetFormID() != active.actor || actor->IsDead() ||
                MenuType::GetContainerMode() != MenuType::ContainerMode::kNPCMode) {
                SKSE::log::error("[MME Trade] skipped reveal actor={:08X} unexpected menu or target", active.actor);
                return;
            }
            auto* list = menu->GetRuntimeData().itemList;
            if (reveal && list) {
                for (const auto& [item, data] : actor->GetInventory(BodyArmor, true))
                    if (data.first > 0) previousArmor.push_back(item->GetFormID());
                active.reveal = true;
                Reveal(actor);
            }
            if (!pieces.empty()) list->Update(actor);
            if (trace) SKSE::log::info("[MME Trade] opened actor={:08X} reveal={} pieces={} ms={}",
                active.actor, active.reveal, pieces.size(), std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now() - active.start).count());
        });
    }

    void Reset()
    {
        std::scoped_lock lock(mutex, outfitMutex);
        traded.clear();
        taken.clear();
        ++session;
        previousArmor.clear();
        pending = {};
        active = {};
        pieces.clear();
        ++generation;
    }

    void Register(RE::BSScript::IVirtualMachine* vm)
    {
        vm->RegisterFunction("PrepareFollowerTrade", "MMEExtensionsNative", Prepare);
        vm->RegisterFunction("ReleaseFollowerOutfit", "MMEExtensionsNative", Release);
    }

    void Install()
    {
        auto* data = RE::TESDataHandler::GetSingleton();
        if (!data || !data->LookupForm<RE::TESQuest>(0x800, "MME Extensions - Followers.esp")) return;
        const auto status = MH_Initialize();
        REL::Relocation<std::uintptr_t> init{ RELOCATION_ID(15833, 16072) };
        auto* fn = reinterpret_cast<void*>(init.address());
        installed = (status == MH_OK || status == MH_ERROR_ALREADY_INITIALIZED) &&
            MH_CreateHook(fn, reinterpret_cast<void*>(&Init), reinterpret_cast<void**>(&original)) == MH_OK &&
            MH_EnableHook(fn) == MH_OK;
        if (!installed) SKSE::log::error("[MME Trade] default outfit protection unavailable, using standard trade");
    }

    void Save(SKSE::SerializationInterface* io)
    {
        std::scoped_lock lock(outfitMutex);
        for (const auto& [actor, outfit] : traded)
            if (!io->WriteRecord(recordType, 2, outfit))
                SKSE::log::error("[MME Trade] could not save outfit actor={:08X}", actor);
        for (const auto& piece : taken)
            if (!io->WriteRecord(takenType, 1, piece))
                SKSE::log::error("[MME Trade] could not save transferred piece actor={:08X}", piece.actor);
    }

    bool Load(SKSE::SerializationInterface* io, std::uint32_t type, std::uint32_t version, std::uint32_t size)
    {
        if (type == takenType) {
            Taken saved{}, current{};
            if (version != 1 || size != sizeof(saved) || io->ReadRecordData(saved) != size) {
                SKSE::log::error("[MME Trade] invalid transferred piece record");
            } else if (io->ResolveFormID(saved.actor, current.actor) && io->ResolveFormID(saved.outfit, current.outfit) &&
                       io->ResolveFormID(saved.armor, current.armor)) {
                std::scoped_lock lock(outfitMutex);
                taken.insert(current);
            }
            return true;
        }
        if (type != recordType) return false;
        Outfit saved{}, current{};
        if (version != 2 || size != sizeof(saved) || io->ReadRecordData(saved) != size) {
            SKSE::log::error("[MME Trade] invalid outfit record");
        } else if (installed && io->ResolveFormID(saved.actor, current.actor) && io->ResolveFormID(saved.outfit, current.outfit)) {
            if (saved.replacement && !io->ResolveFormID(saved.replacement, current.replacement)) current.replacement = 0;
            std::scoped_lock lock(outfitMutex);
            traded[current.actor] = current;
        }
        return true;
    }
}
