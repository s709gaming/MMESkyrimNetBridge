#include "../include/FittingReply.h"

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

        struct Reply
        {
            Info* info{};
            std::string name;
            Clock::time_point until{};
            int ticket{};
            bool read{};
        };

        std::array<Reply, 24> replies{};
        int nextTicket{};
        constexpr unsigned TopicID(unsigned index)
        {
            return index < 18 ? 0xFB3 + 2 * index : 0xF82 + 2 * (index - 18);
        }

        // Skyrim and SkyrimNet read the same response separately. Edit each transient copy.
        Lines* Load(Info* info, Lines* list)
        {
            auto* result = original(info, list);
            if (!info || !result || !result->head) return result;
            // Reject unrelated dialogue before taking a lock. Local IDs alone are not unique.
            const auto id = info->GetFormID() & 0xFFF;
            if (id < 0xF83 || id > 0xFD6) return result;
            const auto index = id >= 0xFB4 ? (id - 0xFB4) / 2 : 18 + (id - 0xF83) / 2;
            if (index >= replies.size() || info != replies[index].info) return result;

            std::scoped_lock lock(mutex);
            auto& reply = replies[index];
            if (Clock::now() >= reply.until) return result;
            auto& text = result->head->responseText;
            if (!reply.name.empty() && !text.empty()) {
                const std::string named = reply.name + "? " + text.c_str();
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
        vm->RegisterFunction("PrepareFittingReply", "MMEExtensionsNative", Prepare);
        vm->RegisterFunction("FittingReplyUnread", "MMEExtensionsNative", Unread);
    }

    void Reset()
    {
        std::scoped_lock lock(mutex);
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
