#include "../include/MilkFXObserver.h"
#include "../include/MilkFXEvidence.h"
#include <SKSE/SKSE.h>
#include <Windows.h>
#include <bcrypt.h>
#include <chrono>
#include <fstream>
#include <mutex>

namespace MME::MilkFXObserver
{
    namespace
    {
        using Clock = std::chrono::steady_clock;
        constexpr std::size_t limit = 64;
        // FluidManager::Get() in the 1.0.0 desktop DLL, plus its _reports field.
        constexpr std::uintptr_t reportsOffset = 0x15C090 + 0x98;
        struct Range { std::uintptr_t first, end, capacity; };
        struct Request { RE::ActorHandle handle; bool spurt; double expires; };
        std::uintptr_t reports{};
        std::atomic_bool* tracing{};
        std::mutex gate;
        std::array<Evidence, limit> samples{};
        std::size_t count{};
        std::vector<Request> requests;
        bool valid{};
        bool warned{};
        struct Timing { unsigned n{}; double total{}, peak{}; };
        Timing stats[2];
        std::atomic_uint epoch{};
        double Now() { return std::chrono::duration<double>(Clock::now().time_since_epoch()).count(); }

        bool Supported(HMODULE module)
        {
            wchar_t path[MAX_PATH]{};
            auto size = GetModuleFileNameW(module, path, MAX_PATH);
            if (!size || size >= MAX_PATH) return false;
            std::ifstream file(path, std::ios::binary | std::ios::ate);
            if (!file || file.tellg() != 1465344) return false;
            std::vector<unsigned char> data(1465344);
            if (!file.seekg(0).read(reinterpret_cast<char*>(data.data()), 1465344)) return false;
            constexpr std::array<unsigned char, 32> expected{
                0xeb,0x39,0xed,0xf4,0x82,0x9b,0x61,0x93,0xc4,0x08,0xbf,0x6b,0x01,0xac,0x16,0x40,
                0xbd,0x73,0x0b,0xa6,0xaf,0x4d,0x10,0xb8,0x13,0x10,0x4d,0xc8,0xdd,0xe4,0x38,0x12 };
            std::array<unsigned char, 32> digest{};
            BCRYPT_ALG_HANDLE algorithm{};
            if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, nullptr, 0) < 0) return false;
            BCRYPT_HASH_HANDLE hash{};
            auto result = BCryptCreateHash(algorithm, &hash, nullptr, 0, nullptr, 0, 0);
            if (result >= 0) result = BCryptHashData(hash, data.data(), static_cast<ULONG>(data.size()), 0);
            if (result >= 0) result = BCryptFinishHash(hash, digest.data(), 32, 0);
            if (hash) BCryptDestroyHash(hash);
            BCryptCloseAlgorithmProvider(algorithm, 0);
            return result >= 0 && digest == expected;
        }

        // Run on the same main-thread queue as Milk FX. Copy bounded values only.
        bool Read(std::uintptr_t from, void* to, std::size_t bytes)
        {
            SIZE_T copied{};
            return ReadProcessMemory(GetCurrentProcess(), reinterpret_cast<const void*>(from), to, bytes, &copied) && copied == bytes;
        }

        bool Snapshot(std::array<Report, limit>& rows, std::size_t& used)
        {
            Range range{};
            if (!Read(reports, &range, sizeof(range)) || range.end < range.first || range.capacity < range.end ||
                range.first % 8 || (range.end - range.first) % sizeof(Report)) return false;
            used = (range.end - range.first) / sizeof(Report);
            if (!used) return true;
            if (used > limit || !range.first || !Read(range.first, rows.data(), used * sizeof(Report))) return false;
            for (std::size_t i = 0; i < used; ++i)
                if (!rows[i].Valid()) return false;
            return true;
        }

        void Sample(unsigned generation)
        {
            auto* ui = RE::UI::GetSingleton();
            if (generation != epoch || !ui || ui->GameIsPaused()) return;
            const bool trace = tracing->load();
            const auto start = trace ? Clock::now() : Clock::time_point{};
            std::array<Report, limit> rows;
            std::size_t used{};
            const bool ok = Snapshot(rows, used);
            std::vector<RE::ActorHandle> notices;
            {
                std::scoped_lock lock(gate);
                if (generation != epoch) return;
                if (!ok) {
                    if (!warned) SKSE::log::warn("MME Milk FX | unreadable reports, confirmation unavailable");
                    warned = true;
                    valid = false;
                    count = 0;
                    requests.clear();
                    return;
                }
                valid = true;
                const auto now = Now();
                std::array<Evidence, limit> next{};
                std::size_t n = 0;
                for (std::size_t i = 0; i < used; ++i) {
                    const auto& r = rows[i];
                    if (r.ended >= 0) continue;
                    auto& item = next[n++];
                    for (std::size_t j = 0; j < count; ++j)
                        if (samples[j].id == r.id) { item = samples[j]; break; }
                    const bool fresh = !item.id;
                    const bool wasActive = item.active;
                    item.Sample(r, now);
                    if (trace && item.active && !wasActive)
                        SKSE::log::info("MME Milk FX | output handle={:08X} id={} drops={} film={} ml", r.actor, r.id, r.emitted, r.welled * 1e6f);
                    std::erase_if(requests, [&](const Request& req) {
                        if (req.handle.native_handle() != r.actor) return false;
                        if (!r.Matches(req.spurt) || req.expires < now || (!fresh && wasActive)) return true;
                        if (!item.active) return false;
                        notices.push_back(req.handle);
                        return true;
                    });
                }
                if (trace) {
                    for (std::size_t i = 0; i < count; ++i) {
                        const auto& last = samples[i];
                        if (last.active && std::none_of(next.begin(), next.begin() + n, [&](const auto& e) { return e.id == last.id && e.active; }))
                            SKSE::log::info("MME Milk FX | dry handle={:08X} id={}", last.actor, last.id);
                    }
                }
                std::erase_if(requests, [&](const Request& req) {
                    if (req.expires >= now) return false;
                    if (trace) SKSE::log::info("MME Milk FX | no confirmed output handle={:08X}", req.handle.native_handle());
                    return true;
                });
                count = n;
                std::copy_n(next.begin(), n, samples.begin());
            }
            if (trace) {
                auto& t = stats[used != 0];
                if (t.n < 100) {
                    double us = std::chrono::duration<double, std::micro>(Clock::now() - start).count();
                    t.total += us;
                    if (us > t.peak) t.peak = us;
                    if (++t.n == 100)
                        SKSE::log::info("MME Milk FX | {} samples=100 mean={:.2f}us peak={:.2f}us", used ? "tracking" : "idle", t.total / t.n, t.peak);
                }
            }
            for (auto& handle : notices) {
                const auto actor = handle.get();
                if (actor && generation == epoch) {
                    if (auto* events = SKSE::GetModCallbackEventSource()) {
                        SKSE::ModCallbackEvent event{ RE::BSFixedString("MMEExtensions_MilkFXConfirmed"), RE::BSFixedString(""), 0.f, actor.get() };
                        events->SendEvent(&event);
                    }
                }
            }
        }

        class Driver final : public RE::BSTEventSink<RE::InputEvent*>
        {
            std::atomic_bool queued{};
            Clock::time_point due{};
            RE::BSEventNotifyControl ProcessEvent(RE::InputEvent* const*, RE::BSTEventSource<RE::InputEvent*>*) override
            {
                const auto now = Clock::now();
                if (now >= due && !queued.exchange(true)) {
                    due = now + std::chrono::milliseconds(100);
                    SKSE::GetTaskInterface()->AddTask([this, generation = epoch.load()] {
                        Sample(generation);
                        queued = false;
                    });
                }
                return RE::BSEventNotifyControl::kContinue;
            }
        };
    }

    void Initialize(std::atomic_bool& trace)
    {
        auto module = GetModuleHandleW(L"MilkFX.dll");
        if (!module || REL::Module::IsVR()) return;
        auto* input = RE::BSInputDeviceManager::GetSingleton();
        if (!input || !Supported(module)) {
            if (trace) SKSE::log::info("MME Milk FX | no verified observer, using request-only mode");
            return;
        }
        tracing = &trace;
        reports = reinterpret_cast<std::uintptr_t>(module) + reportsOffset;
        static Driver driver;
        input->AddEventSink(&driver);
        if (trace) SKSE::log::info("MME Milk FX | read-only observer ready");
    }

    void Reset()
    {
        std::scoped_lock lock(gate);
        ++epoch;
        count = 0;
        requests.clear();
        valid = false;
    }

    std::int32_t State(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        if (!actor || !reports) return -1;
        const auto key = actor->GetHandle().native_handle();
        std::scoped_lock lock(gate);
        if (!valid) return -1;
        for (std::size_t i = 0; i < count; ++i)
            if (samples[i].actor == key && samples[i].active) return 1;
        for (const auto& req : requests)
            if (req.handle.native_handle() == key && req.expires > Now()) return 2;
        return 0;
    }

    void Expect(RE::StaticFunctionTag*, RE::Actor* actor, bool spurt)
    {
        if (!actor || !reports) return;
        const auto handle = actor->GetHandle();
        std::scoped_lock lock(gate);
        if (!valid || requests.size() >= limit) return;
        for (std::size_t i = 0; i < count; ++i)
            if (samples[i].actor == handle.native_handle()) return;
        std::erase_if(requests, [&](const Request& req) { return req.handle == handle; });
        requests.push_back({ handle, spurt, Now() + 2.0 });
    }
}
