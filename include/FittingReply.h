#pragma once
#include <atomic>
namespace RE::BSScript { class IVirtualMachine; }

namespace MME::FittingReply
{
    void Register(RE::BSScript::IVirtualMachine* vm);
    void Install(const std::atomic_bool& trace);
    void Reset();
}
