#include "../include/FeedingEvidence.h"
#include <cassert>
#include <fstream>
#include <iostream>
#include <iterator>

int main(int argc, char** argv)
{
    using namespace MME::Feeding;
    const auto ace = Clips("ACE", false, false);
    const auto shadow = Clips("Shadowman", true, false);
    const auto original = Clips("Original", true, false);
    const auto classic = Clips("Original", false, false);
    const auto variant = Clips("Original", false, true);
    assert(ace.source.size() == 4 && ace.drinker.size() == 4);
    assert(ace.drinker == Clips("ACE", true, false).drinker);
    assert(shadow.source.size() == 1 && shadow.drinker.size() == 1);
    assert(original.source.size() == 1 && original.drinker.size() == 4);
    assert(variant.source.size() == 3 && classic.source.size() == 4);
    assert(Clips("Random", true, false).source.empty());
    assert(Matches("MMEFeeding_MMEFeedAce1_1", ace.source));
    assert(!Matches("MMEFeeding_MMEFeedAce1_1", ace.drinker));
    assert(!Matches("MMEFeeding_MMEFeedAce1_1Transition", ace.source));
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
            assert(References(bytes, ace) == "all");
            assert(References(bytes, shadow) == "all");
        }
        std::cout << argv[i] << " ACE=" << References(bytes, ace)
                  << " Shadowman=" << References(bytes, shadow)
                  << " OStim=" << References(bytes, original)
                  << " Classic=" << References(bytes, classic)
                  << " Classic variant=" << References(bytes, variant) << '\n';
    }
}
