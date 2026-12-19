#pragma once
namespace RE::BSScript { class IVirtualMachine; }
namespace SKSE { class SerializationInterface; }

namespace MME::FollowerTrade
{
    void Register(RE::BSScript::IVirtualMachine* vm);
    void Install();
    void Save(SKSE::SerializationInterface* io);
    bool Load(SKSE::SerializationInterface* io, std::uint32_t type, std::uint32_t version, std::uint32_t size);
    void Menu(bool opening, bool trace);
    void Reset();
}
