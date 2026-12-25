#pragma once
#include <RE/Skyrim.h>

namespace MME::Spray
{
    void Initialize(std::atomic_bool&);
    void Reset();
    void Track(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*, bool);
    void Lance(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, bool);
    float TakeSeconds(RE::StaticFunctionTag*);
    int Hands(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*);
    float Impact(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, bool);
    bool Origin(RE::Actor*, RE::NiPoint3&);
}
