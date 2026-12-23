#include "../include/MilkSurvival.h"
#include <RE/A/AlchemyItem.h>
#include <RE/B/BGSListForm.h>
#include <RE/E/Effect.h>
#include <RE/E/EffectSetting.h>
#include <RE/T/TESDataHandler.h>
#include <SKSE/SKSE.h>

namespace MME::MilkSurvival
{
    // Keep a patch's choice of hunger benefit, even if it differs from plain milk.
    static bool HasHunger(const RE::AlchemyItem& milk, const RE::EffectSetting* small)
    {
        for (auto* effect : milk.effects) {
            if (!effect || !effect->baseEffect) continue;
            const auto id = effect->baseEffect->GetFormID();
            if (id >= small->GetFormID() && id <= small->GetFormID() + 3) return true;
        }
        return false;
    }

    void Initialize(bool trace)
    {
        auto* data = RE::TESDataHandler::GetSingleton();
        if (!data) return;
        constexpr auto sun = "SunHelmSurvival.esp";
        const bool thirst = data->LookupModByName(sun) != nullptr;
        const bool survival = data->LookupModByName("ccQDRSSE001-SurvivalMode.esl") != nullptr;
        if (!thirst && !survival) {
            if (trace) SKSE::log::info("[MME Survival] no survival plugins active");
            return;
        }
        auto* milks = data->LookupForm<RE::BGSListForm>(0x5C81C, "MilkModNEW.esp");
        if (!milks || milks->forms.empty()) {
            SKSE::log::error("[MME Survival] Missing MME milk list. Check MilkModNEW.esp.");
            return;
        }
        // Same hunger effect as a Hearthfire jug. The active overhaul sets its value.
        auto* hunger = survival ? data->LookupForm<RE::EffectSetting>(0x2EE1, "Update.esm") : nullptr;
        if (survival && !hunger) SKSE::log::error("[MME Survival] Missing milk hunger effect in Update.esm.");
        auto* drinks = thirst ? data->LookupForm<RE::BGSListForm>(0x2A7941, sun) : nullptr;
        if (thirst && !drinks) SKSE::log::error("[MME Survival] SunHelm drink list unavailable.");
        std::vector<RE::BGSListForm*> lists;
        if (drinks) {
            // Water, no bottle, alcohol, wine, mead and sujamma.
            for (auto id : { 0x2A7941, 0x497B97, 0x33F759, 0x07FB9A, 0x07FB9B, 0x326253 }) {
                if (auto* list = data->LookupForm<RE::BGSListForm>(id, sun)) lists.push_back(list);
            }
        }
        int bottles = 0, fed = 0, hydrated = 0;
        for (auto* form : milks->forms) {
            auto* milk = form ? form->As<RE::AlchemyItem>() : nullptr;
            if (!milk || !milk->IsFood()) continue;
            ++bottles;
            if (hunger && !HasHunger(*milk, hunger)) {
                auto* effect = new RE::Effect();
                effect->baseEffect = hunger;
                milk->effects.push_back(effect);
                ++fed;
            }
            if (!drinks) continue;
            bool covered = false;
            for (auto* list : lists) {
                if (list->HasForm(milk)) { covered = true; break; }
            }
            if (covered) continue;
            for (auto key : { "_SH_DrinkKeyword", "_SH_AlcoholDrinkKeyword", "_SHSaltWaterKeyword",
                     "_SH_MeadBottleKeyword", "_SH_WineBottleKeyword", "_SH_SujammaBottleKeyword",
                     "_SH_MeadWATERBottleKeyword", "_SH_WineWATERBottleKeyword", "_SH_SujammaWATERBottleKeyword" }) {
                if (milk->HasKeywordString(key)) { covered = true; break; }
            }
            if (!covered) {
                // Like Hearthfire milk. Only change the loaded list, never the save's script additions.
                drinks->forms.push_back(milk);
                ++hydrated;
            }
        }
        if (trace) SKSE::log::info("[MME Survival] bottles={} | hunger added={} | SunHelm added={} | SMI={} | Starfrost={}",
            bottles, fed, hydrated, data->LookupModByName("SurvivalModeImproved.esp") != nullptr,
            data->LookupModByName("Starfrost.esp") != nullptr);
    }
}
