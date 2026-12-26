#include "../include/FittingReply.h"
#include <algorithm>
#include <unordered_set>

#include <SKSE/SKSE.h>
#include <RE/Skyrim.h>
#include <RE/N/NativeFunction.h>
#include <array>
#include <chrono>
#include <mutex>
#include <string>

#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#include <MinHook.h>

namespace MME::FittingReply
{
    namespace
    {
        using Info = RE::TESTopicInfo;
        using Lines = Info::TESResponseList;
        using Clock = std::chrono::steady_clock;

        Lines* (*original)(Info*, Lines*);
        const std::atomic_bool* debug{};
        std::atomic_bool installed{};
        std::mutex mutex;

        // Only the ten bottled-offer greetings in the patron plugin may use this
        // one reserved quote. Change the temporary response, never the INFO.
        std::array<Info*, 10> bottleGreetings{};
        Info* activeGreeting{};
        std::string bottleQuote;
        int quoteOwner{};
        bool quoteRead{};

        bool BottleLine(RE::StaticFunctionTag*, int ticket, int index, std::string line)
        {
            if (!installed || ticket <= 0) return false;
            std::scoped_lock lock(mutex);
            if (index <= 0) {
                if (ticket != quoteOwner) return false;
                if (index == 0) return quoteRead;
                activeGreeting = nullptr;
                quoteOwner = 0;
                bottleQuote.clear();
                return true;
            }
            if (index > 10 || !bottleGreetings[index-1] || line.empty() ||
                line.size() > 900 || line.find_first_of("<>{}\r\n") != std::string::npos) return false;
            activeGreeting = bottleGreetings[index-1];
            quoteOwner = ticket;
            quoteRead = false;
            bottleQuote = std::move(line);
            return true;
        }

        struct Reply
        {
            Info* info{};
            std::string name;
            Clock::time_point until{};
            int ticket{};
            bool read{};
        };

        std::array<Reply, 27> replies{};
        int nextTicket{};
        Clock::time_point quietUntil{};

        // A short deadline also releases priority if the caller is interrupted.
        bool Window(RE::StaticFunctionTag*, int seconds)
        {
            std::scoped_lock lock(mutex);
            const auto now = Clock::now();
            if (seconds < 0) quietUntil = {};
            if (seconds > 0 && seconds <= 15) quietUntil = now + std::chrono::seconds(seconds);
            return now < quietUntil;
        }

        // Only rank the supplied roster. The final fitting still checks the chosen garment.
        std::vector<RE::Actor*> Wearers(RE::StaticFunctionTag*, RE::Actor* vendor, std::vector<RE::Actor*> roster)
        {
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!vendor || !player) return {};
            std::unordered_set<RE::Actor*> seen{player};
            std::vector<std::pair<float, RE::Actor*>> ordered;
            for (auto* actor : roster) {
                if (!actor || !seen.insert(actor).second || !actor->Is3DLoaded() ||
                    actor->IsDead() || actor->IsDisabled() || actor->IsInCombat()) continue;
                const auto distance = (actor->GetPosition() - player->GetPosition()).SqrLength();
                if (distance <= 4000000.f && (actor->GetPosition() - vendor->GetPosition()).SqrLength() <= 4000000.f)
                    ordered.emplace_back(distance, actor);
            }
            std::stable_sort(ordered.begin(), ordered.end(), [](const auto& a, const auto& b) {
                return a.first < b.first;
            });
            std::vector<RE::Actor*> result;
            for (const auto& entry : ordered) result.push_back(entry.second);
            return result;
        }

        constexpr unsigned TopicID(unsigned index)
        {
            if (index >= 24) return 0xF78 + 2 * (index - 24);
            return index < 18 ? 0xFB3 + 2 * index : 0xF82 + 2 * (index - 18);
        }

        // Skyrim and SkyrimNet read the same response separately. Edit each transient copy.
        Lines* Load(Info* info, Lines* list)
        {
            auto* result = original(info, list);
            if (!info || !result || !result->head) return result;
            // Reject unrelated dialogue before taking a lock. Local IDs alone are not unique.
            const auto id = info->GetFormID() & 0xFFF;
            if (id >= 0xF9A && id <= 0xFA3 && info == bottleGreetings[id-0xF9A]) {
                std::scoped_lock lock(mutex);
                if (info == activeGreeting) {
                    result->head->responseText = bottleQuote.c_str();
                    quoteRead = true;
                }
                return result;
            }
            if (id < 0xF79 || id > 0xFD6) return result;
            unsigned index;
            if (id >= 0xFB4) index = (id - 0xFB4) / 2;
            else if (id >= 0xF83) index = 18 + (id - 0xF83) / 2;
            else index = 24 + (id - 0xF79) / 2;
            if (index >= replies.size() || info != replies[index].info) return result;

            std::scoped_lock lock(mutex);
            auto& reply = replies[index];
            if (Clock::now() >= reply.until) return result;
            auto& text = result->head->responseText;
            if (!reply.name.empty() && !text.empty()) {
                // Keep complete fallback sentences for VR and other languages.
                std::string named = text.c_str();
                if (auto pos = named.find("She's "); pos != std::string::npos)
                    named.replace(pos, 3, reply.name);
                else if (named.starts_with("There, she's ")) named.replace(7, 3, reply.name);
                else if (named.starts_with("Her ")) named.replace(0, 3, reply.name + "'s");
                else if (named.starts_with("I've taken her ")) named.replace(11, 3, reply.name + "'s");
                else if (named.starts_with("Oh, it likes her ")) named.replace(13, 3, reply.name);
                else named = reply.name + "? " + named;
                text = named.c_str();
            }
            if (!reply.read && *debug)
                SKSE::log::info("[MME Fittings] read ticket={} info={:08X} wearer={}", reply.ticket, info->GetFormID(), reply.name);
            reply.read = true;
            return result;
        }

        // A second request must never change a line that is still being read.
        int Prepare(RE::StaticFunctionTag*, RE::TESTopic* topic, RE::BSFixedString name)
        {
            if (!installed || !topic) return 0;
            for (unsigned i = 0; i < replies.size(); ++i) {
                auto& reply = replies[i];
                if (topic != reply.info->parentTopic) continue;
                std::scoped_lock lock(mutex);
                const auto now = Clock::now();
                if (now < reply.until) return -1;
                reply.name.clear();
                const std::string_view value = name.c_str();
                if (i % 3 == 2 && value.size() <= 120 && value.find_first_of("<>{}[]\r\n") == value.npos)
                    reply.name = value;
                reply.until = now + std::chrono::seconds(5);
                reply.read = false;
                if (nextTicket == INT_MAX) nextTicket = 0;
                return reply.ticket = ++nextTicket;
            }
            return 0;
        }

        // Expired, replaced or pre-load tickets never authorize another Say.
        bool Unread(RE::StaticFunctionTag*, int ticket)
        {
            if (ticket <= 0) return false;
            std::scoped_lock lock(mutex);
            for (const auto& reply : replies)
                if (reply.ticket == ticket) return !reply.read && Clock::now() < reply.until;
            return false;
        }
    }

    void Register(RE::BSScript::IVirtualMachine* vm)
    {
        vm->RegisterFunction("BottleLine", "MMEExtensionsNative", BottleLine);
        vm->RegisterFunction("NearbyWearers", "MMEExtensionsNative", Wearers);
        vm->RegisterFunction("FittingWindow", "MMEExtensionsNative", Window);
        vm->RegisterFunction("PrepareFittingReply", "MMEExtensionsNative", Prepare);
        vm->RegisterFunction("FittingReplyUnread", "MMEExtensionsNative", Unread);
    }

    void Reset()
    {
        std::scoped_lock lock(mutex);
        quietUntil = {};
        activeGreeting = nullptr;
        quoteOwner = 0;
        bottleQuote.clear();
        for (auto& reply : replies) {
            // The hook reads info without locking. Keep it immutable after installation.
            reply.name.clear();
            reply.until = {};
            reply.ticket = 0;
            reply.read = false;
        }
    }

    void Install(const std::atomic_bool& trace)
    {
        debug = &trace;
        auto* data = RE::TESDataHandler::GetSingleton();
        for (unsigned i = 0; i < replies.size(); ++i) {
            auto* info = data->LookupForm<Info>(TopicID(i) + 1, "MMEAlert.esp");
            auto* topic = data->LookupForm<RE::TESTopic>(TopicID(i), "MMEAlert.esp");
            if (!info || !topic || info->parentTopic != topic ||
                topic->formEditorID != fmt::format("MMEExt_FittingReply{:02}", i).c_str()) {
                SKSE::log::error("[MME Fittings] unexpected reply {:03X}, using original lines", TopicID(i) + 1);
                return;
            }
            replies[i].info = info;
        }

        constexpr auto plugin = "MME Extensions - Patron Encounters.esp";
        const auto topic = data->LookupForm<RE::TESTopic>(0xF99, plugin);
        if (topic && topic->formEditorID == "MMEExt_BottleGreeting") {
            for (unsigned i = 0; i < bottleGreetings.size(); ++i) {
                auto* info = data->LookupForm<Info>(0xF9A + i, plugin);
                if (info && info->parentTopic == topic) bottleGreetings[i] = info;
            }
        }

        // CommonLib TESTopicInfo::GetResponseList. Leave the original localized line on failure.
        if (REL::Module::IsVR()) return;
        REL::Relocation<std::uintptr_t> address{ RELOCATION_ID(25083, 25626) };
        auto* fn = reinterpret_cast<void*>(address.address());
        if (MH_Initialize() != MH_OK ||
            MH_CreateHook(fn, reinterpret_cast<void*>(&Load), reinterpret_cast<void**>(&original)) != MH_OK ||
            MH_EnableHook(fn) != MH_OK) {
            SKSE::log::error("[MME Fittings] named replies unavailable, using original lines");
            return;
        }
        installed = true;
    }
}
