#pragma once

#include <string>
#include <string_view>
#include <vector>

namespace MME::Feeding
{
    struct Pose
    {
        std::string folder;
        std::string behavior;
        std::vector<std::string> source;
        std::vector<std::string> drinker;
    };

    // The OStim original uses the same source clip at all four speeds.
    inline Pose Clips(std::string_view pose, bool ostim, bool variant)
    {
        Pose clips;
        if (pose == "Shadowman") {
            clips.folder = "MMEFeeding\\";
            clips.behavior = "FNIS_MMEFeeding_Behavior.hkx";
            clips.source.push_back("MMEFeedShadowman1_1");
            clips.drinker.push_back("MMEFeedShadowman1_0");
        } else if (pose == "Original" && ostim) {
            clips.folder = "OStim\\OStim2P\\MF\\sexual\\StandingNippleSucking\\";
            clips.source.push_back("OStim2PStandingNippleSuckingMF_S1_1");
            for (int i = 1; i <= 4; ++i) {
                clips.drinker.push_back("OStim2PStandingNippleSuckingMF_S" + std::to_string(i) + "_0");
            }
        } else if (pose == "Original") {
            clips.folder = "SexLab\\";
            clips.behavior = "FNIS_SexLab_Behavior.hkx";
            const std::string prefix = variant ? "3j_BreastFeedingvar" : "3j_BreastFeeding";
            for (int i = 1; i <= (variant ? 3 : 4); ++i) {
                clips.source.push_back(prefix + "_A1_S" + std::to_string(i));
                clips.drinker.push_back(prefix + "_A2_S" + std::to_string(i));
            }
        }
        return clips;
    }

    inline bool Matches(std::string_view node, const std::vector<std::string>& names)
    {
        for (const auto& name : names) {
            if (node.ends_with(name) && (node.size() == name.size() ||
                node[node.size() - name.size() - 1] == '_')) {
                return true;
            }
        }
        return false;
    }

    // Nemesis can give an active OStim clip a numbered name. Check its file instead.
    inline bool MatchesFile(std::string_view path, const std::vector<std::string>& names)
    {
        path.remove_prefix(path.find_last_of("/\\") + 1);
        if (!path.ends_with(".hkx")) {
            return false;
        }
        path.remove_suffix(4);
        for (const auto& name : names) {
            if (path == name) {
                return true;
            }
        }
        return false;
    }

    // A reference in a generated file is evidence of installation only.
    inline std::string References(std::string_view data, const Pose& clips)
    {
        if (data.empty() || clips.source.empty()) {
            return "unknown";
        }
        std::size_t count = 0;
        for (const auto* role : { &clips.source, &clips.drinker }) {
            for (const auto& name : *role) {
                if (data.find(name) != std::string_view::npos) {
                    ++count;
                }
            }
        }
        if (count == clips.source.size() + clips.drinker.size()) {
            return "all";
        }
        if (count) {
            return "partial";
        }
        if (!clips.behavior.empty() && data.find(clips.behavior) != std::string_view::npos) {
            return "linked";
        }
        return "not_found";
    }
}
