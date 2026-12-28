#pragma once

#include <RE/Skyrim.h>
#include <atomic>

namespace MME::PlayerMilkBar
{
    void Register(RE::BSScript::IVirtualMachine* vm, const std::atomic_bool& trace);
    void Reset();
    void Observe(RE::Actor* actor, float amount, float maximum);
}
