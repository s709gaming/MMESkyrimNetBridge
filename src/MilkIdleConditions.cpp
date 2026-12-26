#include <RE/Skyrim.h>
#include <SKSE/SKSE.h>
#include "../include/MilkFullnessNative.h"
#include "../include/MilkSpray.h"
#include "../extern/oar-api/OpenAnimationReplacerAPI-Conditions.h"

namespace MME::Fullness
{
    namespace {
        std::array<std::atomic<RE::FormID>, 19> covers{};
        bool registered = false;
    }
    bool Cover(RE::StaticFunctionTag*, int slot, RE::Actor* actor)
    {
        if (slot < 1 || slot > static_cast<int>(covers.size())) return false;
        covers[slot - 1] = registered && actor ? actor->GetFormID() : 0;
        return registered;
    }
    void ClearCover()
    {
        for (auto& id : covers) id = 0;
    }
    class CoverCondition final : public Conditions::CustomCondition
    {
    public:
        static constexpr std::string_view CONDITION_NAME = "MMEFollowerCover";
        RE::BSString GetName() const override { return CONDITION_NAME.data(); }
        RE::BSString GetDescription() const override { return "A Milk Maid taking cover while following the player."; }
        REL::Version GetRequiredVersion() const override { return {0,5,0,0}; }
    protected:
        bool EvaluateImpl(RE::TESObjectREFR* actor, RE::hkbClipGenerator*, void*) const override
        {
            if (!actor) return false;
            const auto id = actor->GetFormID();
            for (const auto& cover : covers) if (cover.load() == id) return true;
            return false;
        }
    };
    template<bool Full> class MilkIdleCondition final : public Conditions::CustomCondition
    {
    public:
        static constexpr std::string_view CONDITION_NAME = Full ? "MMEFullMilkIdle" : "MMEAboveHalfMilkIdle";
        RE::BSString GetName() const override { return CONDITION_NAME.data(); }
        RE::BSString GetDescription() const override { return "Fresh, valid MME Milk Maid fullness and cooperative idle eligibility."; }
        REL::Version GetRequiredVersion() const override { return {0,5,0,0}; }
    protected:
        bool EvaluateImpl(RE::TESObjectREFR* actor, RE::hkbClipGenerator*, void*) const override
        {
            return IdleEligible(actor, Full);
        }
    };
    template<std::uint32_t Hands> class PlayerMilkCondition final : public Conditions::CustomCondition
    {
    public:
        static constexpr std::string_view CONDITION_NAME = Hands == 1 ? "MMEPlayerMilkLeft" :
            Hands == 2 ? "MMEPlayerMilkRight" : "MMEPlayerMilkBoth";
        RE::BSString GetName() const override { return CONDITION_NAME.data(); }
        RE::BSString GetDescription() const override
        {
            return Hands == 1 ? "The player has Milk Magic equipped only on the left." :
                   Hands == 2 ? "The player has Milk Magic equipped only on the right." :
                                "The player has Milk Magic equipped in both hands.";
        }
        REL::Version GetRequiredVersion() const override { return {0,5,0,0}; }
    protected:
        bool EvaluateImpl(RE::TESObjectREFR* actor, RE::hkbClipGenerator*, void*) const override
        {
            auto* player = RE::PlayerCharacter::GetSingleton();
            return player && actor == player && MME::Spray::PlayerMilkHands(player) == Hands;
        }
    };
    void RegisterOAR()
    {
        // Optional DLL discovery only. Never statically link or require OAR for status API users.
        if (!GetModuleHandleA("OpenAnimationReplacer.dll")) return;
        registered = OAR_API::Conditions::AddCustomCondition<CoverCondition>() == OAR_API::Conditions::APIResult::OK;
        const auto full = OAR_API::Conditions::AddCustomCondition<MilkIdleCondition<true>>();
        const auto half = OAR_API::Conditions::AddCustomCondition<MilkIdleCondition<false>>();
        const auto left = OAR_API::Conditions::AddCustomCondition<PlayerMilkCondition<1>>();
        const auto right = OAR_API::Conditions::AddCustomCondition<PlayerMilkCondition<2>>();
        const auto both = OAR_API::Conditions::AddCustomCondition<PlayerMilkCondition<3>>();
        if (left != OAR_API::Conditions::APIResult::OK || right != OAR_API::Conditions::APIResult::OK ||
            both != OAR_API::Conditions::APIResult::OK)
            SKSE::log::error("[Spray] OAR condition registration failed | left={} right={} both={}",
                static_cast<int>(left), static_cast<int>(right), static_cast<int>(both));
        if (full != OAR_API::Conditions::APIResult::OK || half != OAR_API::Conditions::APIResult::OK)
            SKSE::log::error("[MME Fullness] optional OAR condition registration failed | full={} half={}", static_cast<int>(full), static_cast<int>(half));
        else SKSE::log::info("[MME Fullness] OAR fullness idle conditions registered");
    }
}
