#pragma once

#include <atomic>
#include <cstdint>
#include <filesystem>
#include <string>
#include <string_view>

namespace MME::Diagnostics
{
    enum class Origin { Native, Papyrus };
    extern std::atomic_bool enabled;
    inline bool Enabled() noexcept { return enabled.load(std::memory_order_relaxed); }

    void Initialize(const std::filesystem::path& skse, std::string runtime);
    void SetEnabled(bool active);
    void BeginSession(std::int32_t session);
    void Write(Origin source, std::string_view message, int severity = 0, bool alarm = false);
    void RecordRegression(std::string_view summary);
    std::string Stats();
    std::string Summary();
    std::string Export();
}
