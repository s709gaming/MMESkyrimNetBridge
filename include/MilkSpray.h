#pragma once
#include <RE/Skyrim.h>

namespace MME::Spray
{
    void Initialize(std::atomic_bool&);
    void Reset();
    void Track(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*, bool);
    void BeginMageOrders(RE::StaticFunctionTag*, RE::Actor*, RE::TESObjectARMO*, bool, float, bool);
    void BeginMage(RE::StaticFunctionTag*, RE::Actor*, RE::TESObjectARMO*, bool, float);
    bool IsMageShield(RE::Actor*, RE::TESObjectARMO*);
    void RearmMage(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*);
    void WatchCombat(RE::StaticFunctionTag*, RE::Actor*, bool, bool);
    void Lance(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, bool);
    int Aim(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, bool, bool);
    int Result(RE::StaticFunctionTag*, int, bool);
    int Probe(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, float, bool);
    bool HitReady(RE::StaticFunctionTag*, int);
    RE::Actor* TakeHit(RE::StaticFunctionTag*, int);
    float TakeSeconds(RE::StaticFunctionTag*);
    int Hands(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*);
    float Impact(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, bool);
    int Fear(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, bool);
    int FearTimed(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, bool, int);
    int Knock(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, int, int, int, bool);
    bool Origin(RE::Actor*, RE::NiPoint3&);
}
