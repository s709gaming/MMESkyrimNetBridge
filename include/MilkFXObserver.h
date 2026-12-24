#pragma once
#include <RE/Skyrim.h>
#include <atomic>

namespace MME::MilkFXObserver
{
    void Initialize(std::atomic_bool& trace);
    void Reset();
    std::int32_t State(RE::StaticFunctionTag*, RE::Actor* actor);
    void Expect(RE::StaticFunctionTag*, RE::Actor* actor, bool spurt);
}
