#include "../include/MilkMagicRoom.h"

namespace MME::Spray
{
    // A doubtful reading must still let the caster do its normal target checks.
    static bool NeedsAid(RE::Actor* actor, float threshold)
    {
        if (!actor) return false;
        auto* values = actor->AsActorValueOwner();
        if (!values) return true;
        constexpr auto health = RE::ActorValue::kHealth;
        const float maximum = actor->GetActorValueMax(health);
        if (!(maximum > 0.f) || !std::isfinite(maximum)) return true;
        const float fraction = values->GetActorValue(health) / maximum;
        return !std::isfinite(fraction) ||
               (fraction < 1.f && (fraction <= threshold || actor->AsActorState()->IsBleedingOut()));
    }

    std::vector<int> MilkMagicRoom(RE::StaticFunctionTag*, std::vector<RE::Actor*> nearby,
        std::vector<RE::TESForm*> trained, float threshold)
    {
        // Keep the original order so the same healer gets first choice.
        std::vector<int> result{ 1 };
        for (auto it = trained.rbegin(); it != trained.rend(); ++it) {
            if (!*it) continue;
            auto pos = std::find(nearby.begin(), nearby.end(), *it);
            if (pos != nearby.end()) result.push_back(static_cast<int>(pos - nearby.begin()));
        }
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (result.size() <= 1 || !player || player->IsInCombat() || !std::isfinite(threshold)) return result;
        for (auto* actor : nearby) {
            if (NeedsAid(actor, threshold)) return result;
        }
        result[0] = 0;
        return result;
    }
}
