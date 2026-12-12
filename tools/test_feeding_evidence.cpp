#include "../include/FeedingEvidence.h"
#include <cassert>
#include <fstream>
#include <iostream>
#include <iterator>

int main(int argc, char** argv)
{
    using namespace MME::Feeding;
    const auto shadow = Clips("Shadowman", true, false);
    const auto original = Clips("Original", true, false);
    const auto classic = Clips("Original", false, false);
    const auto variant = Clips("Original", false, true);
    assert(shadow.drinker == Clips("Shadowman", false, false).drinker);
    assert(shadow.source.size() == 1 && shadow.drinker.size() == 1);
    assert(MatchesFile(R"(Animations\OStim\OStim2PStandingNippleSuckingMF_S1_1.hkx)", original.source));
    assert(MatchesFile("folder/OStim2PStandingNippleSuckingMF_S3_0.hkx", original.drinker));
    assert(!MatchesFile("OStim2PStandingNippleSuckingMF_S1_1.hkx", original.drinker));
    assert(!MatchesFile("other_OStim2PStandingNippleSuckingMF_S1_1.hkx", original.source));
    assert(!MatchesFile("OStim2PStandingNippleSuckingMF_S1_1.hkx.bak", original.source));
    assert(original.source.size() == 1 && original.drinker.size() == 4);
    assert(variant.source.size() == 3 && classic.source.size() == 4);
    assert(Clips("Random", true, false).source.empty());
    assert(Matches("MMEFeeding_MMEFeedShadowman1_1", shadow.source));
    assert(!Matches("MMEFeeding_MMEFeedShadowman1_1", shadow.drinker));
    assert(!Matches("MMEFeeding_MMEFeedShadowman1_1Transition", shadow.source));
    assert(Matches("SexLab_3j_BreastFeedingvar_A1_S1", variant.source));
    assert(!Matches("SexLab_3j_BreastFeedingvar_A1_S1", classic.source));
    assert(References("", shadow) == "unknown");
    assert(References("OStimOnly", shadow) == "not_found");
    assert(References("MMEFeedShadowman1_0", shadow) == "partial");
    assert(References("FNIS_MMEFeeding_Behavior.hkx", shadow) == "linked");
    std::string both("MMEFeedShadowman1_0");
    both.push_back('\0');
    both += "MMEFeedShadowman1_1";
    assert(References(both, shadow) == "all");
    // Verify the actual animation pack shipped with both installers.
    assert(argc >= 2);
    for (int i = 1; i < argc; ++i) {
        std::ifstream file(argv[i], std::ios::binary);
        assert(file);
        std::string bytes(std::istreambuf_iterator<char>{file}, {});
        if (i == 1) {
            assert(bytes.find("MMEFeedAce") == std::string::npos);
            assert(References(bytes, shadow) == "all");
        }
        std::cout << argv[i]
                  << " Shadowman=" << References(bytes, shadow)
                  << " OStim=" << References(bytes, original)
                  << " Classic=" << References(bytes, classic)
                  << " Classic variant=" << References(bytes, variant) << '\n';
    }
}
