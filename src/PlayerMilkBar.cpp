#include "../include/PlayerMilkBar.h"
#include "../include/MilkFullnessNative.h"
#include <SKSE/SKSE.h>
#include <chrono>
#include <mutex>

namespace MME::PlayerMilkBar
{
    namespace
    {
        using Clock = std::chrono::steady_clock;
        const std::atomic_bool* diagnostics{};
        std::mutex gate;
        std::uint32_t revision{};
        std::uint32_t session{};

        struct Binding
        {
            bool listening{};
            bool queued{};
            bool refreshing{};
            bool retrying{};
            float observedAmount{ -1.0F };
            float observedCapacity{ -1.0F };
            std::string root;
            std::array<float, 8> args{};
            float amount{ -1.0F };
            float capacity{ -1.0F };
            float paintedCapacity{ -1.0F };
        } bar;

        // Callers hold gate. Never keep a movie or actor pointer across frames.
        void RequestSample()
        {
            if (bar.refreshing) return;
            bar.refreshing = true;
            SKSE::GetTaskInterface()->AddTask([ticket = session] {
                {
                    std::scoped_lock lock(gate);
                    if (ticket != session || !bar.refreshing) return;
                    bar.refreshing = false;
                }
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent event{ RE::BSFixedString("MME_PlayerBarRefresh"), {}, 0.0F, nullptr };
                    source->SendEvent(&event);
                }
            });
        }

        void QueuePaint()
        {
            if (bar.queued) return;
            bar.queued = true;
            SKSE::GetTaskInterface()->AddUITask([ticket = session, start = diagnostics && diagnostics->load() ? Clock::now() : Clock::time_point{}] {
                std::string root;
                std::array<float, 8> values;
                {
                    std::scoped_lock lock(gate);
                    if (ticket != session) return;
                    bar.queued = false;
                    if (bar.root.empty()) return;
                    root = bar.root;
                    values = bar.args;
                    values[0] = bar.amount * 100.0F / bar.capacity;
                    values[4] = bar.capacity != bar.paintedCapacity ? 1.0F : 0.0F;
                    bar.paintedCapacity = bar.capacity;
                }
                auto* ui = RE::UI::GetSingleton();
                auto movie = ui ? ui->GetMovieView("HUD Menu") : RE::GPtr<RE::GFxMovieView>{};
                RE::GFxValue args[8];
                for (std::size_t i = 0; i < values.size(); ++i) args[i].SetNumber(values[i]);
                const bool sent = movie && movie->Invoke((root + ".setMilk").c_str(), nullptr, args, 8);
                {
                    std::scoped_lock lock(gate);
                    if (ticket != session) return;
                    if (!sent) {
                        bar.paintedCapacity = -1.0F;
                        if (!bar.retrying) RequestSample();
                    }
                    bar.retrying = !sent;
                }
                if (start != Clock::time_point{} && diagnostics && diagnostics->load()) {
                    const auto elapsed = std::chrono::duration<double, std::milli>(Clock::now() - start).count();
                    SKSE::log::info("Player Milk Bar sent={} percent={:.2f} queueMs={:.2f}", sent, values[0], elapsed);
                }
            });
        }

        void Unbind(bool listen)
        {
            ++session;
            ++revision;
            if (!bar.root.empty()) {
                SKSE::GetTaskInterface()->AddUITask([root = std::move(bar.root)] {
                    auto* ui = RE::UI::GetSingleton();
                    if (!ui) return;
                    if (auto movie = ui->GetMovieView("HUD Menu")) {
                        RE::GFxValue hidden;
                        hidden.SetBoolean(false);
                        movie->Invoke((root + ".showBar").c_str(), nullptr, &hidden, 1);
                    }
                });
            }
            Binding next;
            next.listening = listen;
            if (listen) {
                next.observedAmount = bar.observedAmount;
                next.observedCapacity = bar.observedCapacity;
            }
            bar = std::move(next);
        }

        void Clear(RE::StaticFunctionTag*) { Reset(); }

        int Revision(RE::StaticFunctionTag*)
        {
            std::scoped_lock lock(gate);
            return static_cast<int>(revision);
        }

        bool Sync(RE::StaticFunctionTag*, int expected, std::string root, float amount, float maximum, std::vector<float> layout)
        {
            std::scoped_lock lock(gate);
            if (static_cast<std::uint32_t>(expected) != revision ||
                root.empty() || layout.size() != bar.args.size()) return false;
            if (amount < 0 || maximum <= 0) {
                Unbind(true);
                return true;
            }
            ++revision;
            bar.listening = true;
            bar.refreshing = false;
            if (root == bar.root && amount == bar.amount && maximum == bar.capacity &&
                bar.paintedCapacity > 0 && std::ranges::equal(layout, bar.args)) return true;
            bar.root = std::move(root);
            std::ranges::copy(layout, bar.args.begin());
            bar.observedAmount = bar.amount = amount;
            bar.observedCapacity = bar.capacity = maximum;
            QueuePaint();
            return true;
        }

        void Changed(RE::StaticFunctionTag*, RE::Actor* actor, float amount, float maximum)
        {
            if (actor) MME::Fullness::Changed(actor->GetFormID(), amount, maximum);
            if (!actor || actor->GetFormID() != 0x14) return;
            std::scoped_lock lock(gate);
            // Even a first bind may be racing a payment.
            ++revision;
            if (!bar.listening) return;
            if (amount < 0 || bar.root.empty()) {
                RequestSample();
                return;
            }
            if (maximum <= 0) maximum = bar.capacity;
            if (amount == bar.amount && maximum == bar.capacity) return;
            bar.observedAmount = bar.amount = amount;
            bar.observedCapacity = bar.capacity = maximum;
            QueuePaint();
        }
    }

    // The existing fullness feed can detect third-party writes. It can also
    // arrive late, so a disagreement only requests an authoritative read.
    void Observe(RE::Actor* actor, float amount, float maximum)
    {
        if (!actor || actor->GetFormID() != 0x14) return;
        std::scoped_lock lock(gate);
        if (!bar.listening) return;
        if (amount < 0 || maximum <= 0) amount = maximum = -1.0F;
        const bool changed = amount != bar.observedAmount || maximum != bar.observedCapacity;
        bar.observedAmount = amount;
        bar.observedCapacity = maximum;
        if (changed && (amount != bar.amount || maximum != bar.capacity)) RequestSample();
    }

    void Reset()
    {
        std::scoped_lock lock(gate);
        Unbind(false);
    }

    void Register(RE::BSScript::IVirtualMachine* vm, const std::atomic_bool& trace)
    {
        diagnostics = &trace;
        constexpr auto script = "MMEExtensionsNative";
        vm->RegisterFunction("MilkBarChanged", script, Changed, true);
        vm->RegisterFunction("ResetMilkBar", script, Clear, true);
        vm->RegisterFunction("MilkBarRevision", script, Revision, true);
        vm->RegisterFunction("SyncMilkBar", script, Sync, true);
    }
}
