#pragma once
#include "ArmorEventGate.h"
#include "BottleTrade.h"
#include "CreationEffects.h"
#include "MaidMorphValidation.h"
#include "MilkFullnessState.h"
#include "MilkFXEvidence.h"
#include "MovementPlaybackPolicy.h"
#include "PatronChoices.h"
#include "PlayerCasting.h"
#include "PromptRefreshGate.h"
#include <chrono>
#include <nlohmann/json.hpp>

namespace MME::NativeRegression
{
    // MMENativeTests checks the version and exact count before adding anything.
    constexpr int version = 1;
    constexpr int expected = 24;
    constexpr std::array bindings{
        "room.absent", "room.match", "tools.numeric", "meter.revision", "sound.invalidPace"
    };
    constexpr int bindingCount = static_cast<int>(bindings.size());
    constexpr std::array suites{
        "soreness", "mimic", "trap.targets", "vendor.rescue", "drink", "sound",
        "travel", "core", "milkfx", "followers", "patron.services", "bottles",
        "patron.menu", "feeding", "mcm", "state", "actions", "prompt.flags", "prompt.sweep", "meter"
    };
    constexpr int suiteCount = static_cast<int>(suites.size());
    static_assert(bindingCount + suiteCount < 31);

    struct Checks
    {
        int total{};
        std::vector<std::string> failures;

        void Check(const char* id, bool passed)
        {
            ++total;
            if (!passed) failures.emplace_back(id);
        }
    };

    // Each check uses the shipping code with private state, never live inventories or actors.
    inline Checks RunCases()
    {
        Checks result;
        Fullness::Cache milk;
        milk.Enable(true);
        const auto epoch = milk.Epoch();
        result.Check("milk.half", milk.Publish(1, epoch, 2, 4, true, 5, 1) == Fullness::Unknown &&
            milk.Read(1, 1).state == Fullness::Half && !milk.IdleEligible(1, false, 1));
        result.Check("milk.refresh", milk.Publish(1, epoch, 2, 4, true, 5, 2) == -2 &&
            milk.Publish(1, epoch, 5, 4, true, 5, 3) == Fullness::Half && milk.IdleEligible(1, true, 3));
        milk.Block(1, epoch, "combat", true);
        result.Check("milk.block", !milk.IdleEligible(1, true, 4));
        milk.Block(1, epoch, "combat", false);
        result.Check("milk.expiry", milk.IdleEligible(1, true, 7) && milk.Read(1, 8).state == Fullness::Unknown);
        milk.Reset();
        result.Check("milk.reload", milk.Publish(1, epoch, 4, 4, true, 5, 9) == -3 &&
            milk.Read(1, 9).state == Fullness::Unknown);

        PromptRefresh::Gate refresh;
        const int owner = refresh.Begin(1, 1);
        result.Check("prompt.merge", owner > 0 && refresh.Begin(1, 1) == 0 && refresh.End(1, owner, 1, true) == 1);
        result.Check("prompt.retry", refresh.Begin(1, 1) == 0 && refresh.End(1, owner, 1, false) == 2);
        const int prior = refresh.Begin(1, 1);
        refresh.Reset(2);
        const int next = refresh.Begin(1, 2);
        result.Check("prompt.reload", prior > 0 && next > 0 && next != prior &&
            refresh.End(1, prior, 1, false) == -1 && refresh.End(1, next, 2, false) == 0);

        ArmorEventGate gear;
        result.Check("armor.repeat", gear.Allow(1, 2, false, true) && !gear.Allow(1, 2, false, true) &&
            gear.Allow(3, 2, false, true));
        result.Check("armor.revive", gear.Allow(1, 2, true, false) && gear.Allow(1, 2, false, true));
        CreationEffects effects;
        result.Check("effects.select", effects.Select(0xFE011011, 0xFE011012) &&
            effects.Matches(0xFE011012) && !effects.Matches(0xFE012012));
        effects.PrepareLoad();
        result.Check("effects.reload", effects.Matches(5) && !effects.Select(0, 0) && !effects.Matches(5));

        using namespace MovementPlayback;
        result.Check("sound.walk", Route(0, false, false, false) == 0 && Route(0, true, false, false) == 4 &&
            Route(0, true, false, true) == 0);
        result.Check("sound.travel", HasMotion(1, 0, .1) && !HasMotion(5000, 0, .1));
        result.Check("sound.expiry", !WantsSound(true, true, true, true, 8, 7.9, 8) && Expiry(8, true) > 8);
        Landing landing;
        result.Check("sound.landing", !landing.Update(false, 0, 1) && !landing.Update(true, 30, 1.2) &&
            landing.Update(false, 0, 1.4) && !landing.Update(false, 0, 1.5));

        Spray::SprayClock cast;
        const auto start = cast.Step(100, 1);
        const auto join = cast.Step(180, 3);
        const auto end = cast.Step(250, 0);
        result.Check("spray.hands", start.serial > 0 && start.serial == join.serial && end.serial == join.serial &&
            join.elapsed == std::array{80, 0} && end.elapsed == std::array{70, 70});
        result.Check("spray.recast", cast.Step(251, 2).serial != end.serial);
        Spray::BlastHistory shots;
        result.Check("jet.repeat", shots.Accept(10) && !shots.Accept(10) && shots.Accept(11));
        Spray::JetContacts hits;
        hits.Record(5, 2, 1);
        result.Check("jet.contact", hits.Take(3, 1) == 0 && hits.Take(2, 1) == 5 && hits.Take(2, 1) == 0);

        result.Check("patron.disabled", Patrons::balance({50, 0, 50}, 0, 30) == Patrons::Weights{30, 0, 70} &&
            Patrons::choose({30, 0, 70}, 2, 0) == 0);
        result.Check("trade.premium", BottleTrade::Totals({5}, {50}, 2, 20) == std::vector<int>{30, 30} &&
            BottleTrade::Totals({5}, {201}, 2, 20).empty());
        MilkFXObserver::Evidence fx;
        MilkFXObserver::Report pulse{};
        pulse.id = 1;
        pulse.actor = 2;
        pulse.ended = -1;
        pulse.emitted = 1;
        fx.Sample(pulse, 1);
        const bool emitted = fx.active;
        pulse.actor = 3;
        pulse.emitted = 0;
        fx.Sample(pulse, 1.1);
        result.Check("fx.owner", emitted && !fx.active);
        result.Check("morph.duplicate", !MaidMorphValidation::Prepare(
            std::array<std::string_view, 2>{"Hips", "hips"}, std::array{.5f, .5f}).error.empty());
        return result;
    }

    // The same run must own the start, DLL response and combined result, even across save loads.
    class Session
    {
        using Clock = std::chrono::steady_clock;
        std::uint32_t sequence = static_cast<std::uint32_t>(Clock::now().time_since_epoch().count());
        int active{};
        Clock::time_point started;
        Checks checks;
    public:
        void Reset() { active = 0; checks = {}; }
        int Begin()
        {
            Reset();
            started = Clock::now();
            sequence = (sequence + 1) & 0x7FFFFFFFU;
            if (!sequence) ++sequence;
            return active = static_cast<int>(sequence);
        }
        std::vector<int> Run(int id)
        {
            if (!active || active != id || checks.total) return {};
            checks = RunCases();
            if (checks.total != expected) return {};
            return {version, id, checks.total, static_cast<int>(checks.failures.size())};
        }
        nlohmann::json Finish(int id, int total, int failed, int failedChecks)
        {
            if (!active || active != id || checks.total != expected) return nullptr;
            active = 0;
            if (failedChecks < 0 || failedChecks >= (1 << (bindingCount + suiteCount)) ||
                total <= expected + bindingCount || total >= 1000000 || failed < 0 || failed > total) return nullptr;
            for (int i = 0; i < bindingCount; ++i)
                if (failedChecks & (1 << i)) checks.failures.emplace_back(bindings[i]);
            const int nativeFailed = static_cast<int>(checks.failures.size());
            const int nativePassed = expected + bindingCount - nativeFailed;
            if (failed < nativeFailed || total - failed < nativePassed) return nullptr;
            // A failing Papyrus suite can contain more than one failed assertion.
            for (int i = 0; i < suiteCount; ++i)
                if (failedChecks & (1 << (bindingCount + i))) checks.failures.emplace_back(suites[i]);
            if (static_cast<int>(checks.failures.size()) > failed ||
                (failed > nativeFailed && static_cast<int>(checks.failures.size()) == nativeFailed)) return nullptr;
            const auto elapsed = std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now() - started);
            return {{"run", id}, {"passed", total - failed}, {"failed", failed},
                {"nativePassed", nativePassed}, {"nativeFailed", nativeFailed},
                {"failures", checks.failures}, {"elapsedMs", elapsed.count()}};
        }
    };
}
