#pragma once
#include <RE/Skyrim.h>

namespace MME::Spray
{
    void Initialize(std::atomic_bool&);
    void Reset();
    void Track(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*, bool);
    void AimStream(RE::Actor* caster, RE::Actor* target);
    // Main thread. A positive receipt produces one asynchronous Combat::Impact.
    int VolleyShot(RE::Actor* caster, RE::Actor* enemy, bool trace);
    void BeginMageOrders(RE::StaticFunctionTag*, RE::Actor*, RE::TESObjectARMO*, bool, float, bool);
    void BeginMageMovement(RE::StaticFunctionTag*, RE::Actor*, RE::TESObjectARMO*, bool, float, bool);
    void BeginMage(RE::StaticFunctionTag*, RE::Actor*, RE::TESObjectARMO*, bool, float);
    bool IsMageShield(RE::Actor*, RE::TESObjectARMO*);
    int NpcPose(RE::Actor* caster, bool trace);
    bool WaterSafe(RE::Actor* caster, RE::Actor* target);
    void RearmMage(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*);
    void WatchCombat(RE::StaticFunctionTag*, RE::Actor*, bool, bool);
    void Lance(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, bool);
    int Aim(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, bool, bool);
    int Result(RE::StaticFunctionTag*, int, bool);
    int Probe(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, float, bool);
    bool HitReady(RE::StaticFunctionTag*, int);
    RE::Actor* TakeHit(RE::StaticFunctionTag*, int);
    float TakeSeconds(RE::StaticFunctionTag*);
    std::vector<float> TakeHands(RE::StaticFunctionTag*);
    void ListenFrames(RE::StaticFunctionTag*, bool);
    std::vector<int> NextFrame(RE::StaticFunctionTag*);
    RE::Actor* TakeFrameHit(RE::StaticFunctionTag*, int, float);
    void CancelFrame(RE::StaticFunctionTag*, int);
    int ProbeHand(RE::StaticFunctionTag*, int, float, bool);
    void StopHand(RE::StaticFunctionTag*, RE::SpellItem*, int);
    int NextBlast(RE::StaticFunctionTag*);
    int BlastHand(RE::StaticFunctionTag*, int);
    int BlastPartner(RE::StaticFunctionTag*, int);
    void ConfirmJetEffect(RE::Actor* target);
    int TakeJetContact(RE::StaticFunctionTag*, RE::Actor*);
    std::uint32_t PlayerMilkHands(RE::Actor*);
    bool MilkCastingReady(RE::StaticFunctionTag*, RE::Actor*);
    bool PlayerAttackReady(RE::StaticFunctionTag*, RE::Actor*);
    int Hands(RE::StaticFunctionTag*, RE::Actor*, RE::SpellItem*);
    float Impact(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, bool);
    int Fear(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, bool);
    int FearTimed(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, bool, int);
    int Knock(RE::StaticFunctionTag*, RE::Actor*, RE::Actor*, int, int, int, int, int, bool);
    bool StartReaction(RE::StaticFunctionTag*, RE::Actor*, int, std::vector<int>, bool, int);
    bool ClaimPush(RE::StaticFunctionTag*, RE::Actor*, int);
    bool Origin(RE::Actor*, RE::NiPoint3&);
}
