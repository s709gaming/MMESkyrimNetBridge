#pragma once

#include <filesystem>
#include <string>
#include <string_view>
#include <vector>

namespace MME::Tools {
    bool SameValue(std::string_view left, std::string_view right);
    bool ValueAllowed(std::string_view value, std::string_view choices);
    std::string Catalog();
    std::vector<std::string> Plan(std::string name, std::string_view raw);
    std::string Finish(std::string name, std::string_view raw, const std::vector<std::string>& replies,
                       const std::filesystem::path& log);
}
