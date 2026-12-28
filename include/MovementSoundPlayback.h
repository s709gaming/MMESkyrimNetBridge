#pragma once
#include <RE/Skyrim.h>
namespace MME::MovementPlayback
{
    void WatchImpacts(RE::StaticFunctionTag*, std::vector<RE::Actor*> actors);
    void Puddle(RE::StaticFunctionTag*, RE::Actor* actor, float lifetime, bool trace);
    void SprayPuddle(RE::StaticFunctionTag*, RE::Actor*, float range, float lifetime, bool fx, bool trace);
    void Initialize();
    std::int32_t APIVersion(RE::StaticFunctionTag*);
    std::vector<std::int32_t> SoundIDs(RE::StaticFunctionTag*);
    std::vector<std::int32_t> SoundIDsForPace(RE::StaticFunctionTag*, std::int32_t pace);
    std::vector<std::string> SoundNames(RE::StaticFunctionTag*);
    std::string SoundName(RE::StaticFunctionTag*, std::int32_t);
    RE::TESSound* SoundForm(RE::StaticFunctionTag*, std::int32_t);
    void Reset();
    void Pause();
    bool Renew(RE::StaticFunctionTag*, RE::Actor*, std::int32_t, std::int32_t, bool, bool);
    void Invalidate(RE::StaticFunctionTag*);
    void Configure(RE::StaticFunctionTag*, RE::Actor*, std::vector<std::int32_t>,
                   std::vector<float>, std::vector<float>, std::int32_t, bool, bool);
    void Remove(RE::StaticFunctionTag*, RE::Actor*);
    std::int32_t Instance(RE::StaticFunctionTag*, RE::Actor*);
}
