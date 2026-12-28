#pragma once
#include <RE/Skyrim.h>
namespace MME::Fullness
{
    void Register(RE::BSScript::IVirtualMachine*);
    void Reset();
    void Changed(RE::FormID actor, float current, float maximum);
    void RegisterOAR();
    bool IdleEligible(RE::TESObjectREFR*, bool full);
}
