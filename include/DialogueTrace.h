#pragma once

#include <RE/G/GFxMovieView.h>
#include <RE/M/MenuTopicManager.h>
#include <RE/U/UI.h>
#include <RE/I/IMenu.h>
#include <RE/T/TESTopicInfo.h>
#include <thread>

// Sample the displayed list independently of the conditions Papyrus expects to pass.
namespace MME::DialogueTrace
{
    inline std::atomic_uint generation{};
    inline std::atomic_bool pending{};

    inline void Sample(unsigned session, std::chrono::steady_clock::time_point start)
    {
        static unsigned lastSession{};
        static std::string previous;
        pending = false;
        if (session != generation) return;
        auto* ui = RE::UI::GetSingleton();
        if (!ui) return;
        auto menu = ui->GetMenu("Dialogue Menu");
        if (!menu || !menu->uiMovie) return;
        auto* manager = RE::MenuTopicManager::GetSingleton();
        if (!manager) return;
        const auto speaker = manager->speaker.get();
        const auto* speaking = manager->currentTopicInfo;
        auto state = fmt::format("speaker={:08X} greeting={} speakingInfo={:08X}",
            speaker ? speaker->GetFormID() : 0, manager->isGreetingPlayer, speaking ? speaking->GetFormID() : 0);
        RE::GFxValue list;
        if (menu->uiMovie->GetVariable(&list, "_root.DialogueMenu_mc.TopicListHolder.List_mc") && list.IsObject()) {
            RE::GFxValue index, entries;
            if (list.GetMember("selectedIndex", &index) && index.IsNumber())
                state += fmt::format(" selected={}", index.GetNumber());
            if (list.GetMember("entryList", &entries) && entries.IsArray()) {
                state += fmt::format(" choices={}", entries.GetArraySize());
                for (std::uint32_t i = 0; i < (std::min)(64u, entries.GetArraySize()); ++i) {
                    RE::GFxValue row, label;
                    if (entries.GetElement(i, &row) && row.IsObject() &&
                        row.GetMember("text", &label) && label.IsString())
                        state += fmt::format(" | {}:{:.96}", i, label.GetString());
                }
            } else state += " entries unavailable";
        } else state += " list unavailable";
        if (session == lastSession && state == previous) return;
        lastSession = session;
        previous = state;
        const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start);
        SKSE::log::info("[MME Dialogue] session={} +{}ms {}", session, ms.count(), state);
    }

    inline void Menu(bool open, const std::atomic_bool& enabled)
    {
        const auto session = generation.fetch_add(1) + 1;
        if (!enabled) return;
        if (!open) {
            SKSE::log::info("[MME Dialogue] session={} closed", session - 1);
            return;
        }
        SKSE::log::info("[MME Dialogue] session={} opened", session);
        // Only the game thread reads the menu. Never queue a backlog during a stall.
        std::thread([session, &enabled, start = std::chrono::steady_clock::now()] {
            for (int i = 0; i < 900 && session == generation && enabled; ++i) {
                if (auto* tasks = SKSE::GetTaskInterface(); tasks && !pending.exchange(true))
                    tasks->AddTask([session, start, &enabled] {
                        if (enabled) Sample(session, start);
                        else pending = false;
                    });
                std::this_thread::sleep_for(std::chrono::milliseconds(60));
            }
        }).detach();
    }
}
