#include "../include/NpcSpray.h"
#include <iostream>
#include <limits>
#include <stdexcept>

int main()
{
    using namespace MME::Spray;
    const auto check = [](bool ok, const char* name) {
        if (!ok) throw std::runtime_error(name);
    };
    const auto pose = [](float left, float right, float scale = 1.f) {
        return PoseState(left,right,scale,100.f);
    };
    check(pose(3,2) == 1 && pose(5,3) == 1, "both hands ready");
    check(pose(11,6) == 0 && pose(6,11) == 0, "transition");
    check(pose(30,19) == 0 && pose(39,38) == 0, "ordinary combat stance");
    check(pose(-1,2) == -1 && pose(3,-1) == -1, "missing anchor or hand");
    check(pose(18,18,2) == 1 && pose(5,3,.5f) == 0, "skeleton scale");
    check(PoseState(0,0,1,0) == 0 && pose(0,0,0) == 0, "uninitialized skeleton");
    check(pose(std::numeric_limits<float>::quiet_NaN(),0) == 0, "invalid transform");

    int reads = 0;
    const auto chest = [&] { ++reads; return -50.f; };
    check(AboveWater(-std::numeric_limits<float>::max(),-100,chest), "dry cell");
    check(AboveWater(-100,-100,chest) && reads == 0, "dry ground avoids node read");
    check(AboveWater(-51,-100,chest), "shallow water");
    check(!AboveWater(-50,-100,chest) && !AboveWater(-49,-100,chest), "submerged chest");
    std::cout << "NPC pose and water checks passed\n";
}
