#include "../include/VolleyFlight.h"
#include <iostream>
#include <limits>
#include <stdexcept>

int main()
{
    using namespace MME::Spray;
    const auto check = [](bool ok, const char* name) {
        if (!ok) throw std::runtime_error(name);
    };
    const auto near = [](float a, float b) { return std::abs(a - b) < .0001f; };
    check(LeadTime(10000,0,0,2500) == 0, "stationary");
    check(near(LeadTime(1000000,500000,250000,2500), .5f), "receding");
    check(near(LeadTime(1000000,-500000,250000,2500), 1.f / 3.f), "approaching");
    check(near(LeadTime(1000000,0,250000,2500), 1.f / std::sqrt(6.f)), "crossing");
    check(near(LeadTime(1000000,-500000,250000,500), 1.f), "equal speed");
    check(LeadTime(1000000,500000,250000,500) == 0, "unreachable target");
    check(LeadTime(1000000,0,250000,100) == 0, "slow jet vs fast target");
    check(LeadTime(4000000,0,100,1000) == 0, "no distant extrapolation");
    check(LeadTime(40960000,640000,10000,5000) == 0, "beyond reach");
    check(LeadTime(1000000,0,std::numeric_limits<float>::quiet_NaN(),2500) == 0, "invalid velocity");
    check(VolleyTrail(200,.01f,-1.f).tip == 200, "tip at swept distance");
    check(VolleyTrail(80,.28f,.03f).scale > 0, "short shot overlaps next release");
    check(VolleyTrail(80,.4f,.03f).scale == 0, "close trail cleared");
    check(VolleyTrail(5000,2.f,-1.f).scale == 1, "distant flight");
    check(VolleyTrail(5000,2.04f,2.f).scale > 0 && VolleyTrail(5000,2.09f,2.f).scale == 0, "long trail cleared");
    for (int speed = 100; speed <= 5000; speed += 100) {
        const float age = 212.f / speed;
        for (int frame = 0; frame < 60; ++frame) {
            const float travel = (std::min)(212.f,speed * frame / 60.f);
            const auto pose = VolleyTrail(travel,frame / 60.f,age);
            check(pose.tip <= 212.f && pose.scale * 446.48f <= pose.tip + .001f, "trail stays between muzzle and impact");
        }
    }
    std::cout << "NPC jet lead, speed and paired trail checks passed\n";
}
