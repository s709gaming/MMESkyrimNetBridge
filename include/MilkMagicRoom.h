#pragma once
#include <RE/Skyrim.h>

namespace MME::Spray
{
    std::vector<int> MilkMagicRoom(RE::StaticFunctionTag*, std::vector<RE::Actor*> nearby,
        std::vector<RE::TESForm*> trained, float threshold);
}
