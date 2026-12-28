#include "../include/MilkSpellPower.h"
#include <iostream>

int main()
{
    using MME::Combat::SpellPower;
    int checked = 0, failed = 0;
    const auto check = [&](const char* name, float value, float expected) {
        ++checked;
        if (std::abs(value - expected) <= .0001f) return;
        ++failed;
        std::cerr << name << " expected " << expected << " got " << value << '\n';
    };
    constexpr struct {
        int level, maid;
        float spray, jet;
    } cases[] = {
        {1, 0, 8.f, 20.f},
        {10, 2, 12.76f, 28.93f},
        {30, 5, 24.5f, 50.375f},
        {60, 10, 47.4f, 91.95f},
        {100, 20, 95.2f, 178.6f},
        {201, 40, 264.f, 480.f}
    };
    for (const auto& [level, maid, spray, jet] : cases) {
        check("Player Spray", SpellPower(level, maid, 8.f, 40, 50), spray);
        check("Player Jet", SpellPower(level, maid, 20.f, 70, 50), jet);
        check("NPC Spray", SpellPower(level, maid, 4.f, 20, 50), spray / 2.f);
        check("NPC Jet", SpellPower(level, maid, 10.f, 35, 50), jet / 2.f);
        check("Disabled", SpellPower(level, maid, 0.f, 200, 200), 0.f);
    }
    constexpr int low = std::numeric_limits<int>::min(), high = std::numeric_limits<int>::max();
    check("Zero level", SpellPower(0, 2, 8.f, 40, 50), 8.8f);
    check("Negative levels", SpellPower(low, low, 8.f, 40, 50), 8.f);
    check("Flat rate", SpellPower(high, high, 3.25f, 0, 0), 3.25f);
    check("Fractional rates", SpellPower(6, 5, 1.25f, 1, 1), 1.3065f);
    check("Negative rates", SpellPower(50, 10, 8.f, low, low), 8.f);
    check("High rates", SpellPower(3, 5, 8.f, high, high), 24.f);
    check("Extreme levels", SpellPower(high, high, 4.f, 200, 200), 1.84467441e18f);
    check("Negative base", SpellPower(60, 10, -1.f, 40, 50), 0.f);
    check("NaN base", SpellPower(60, 10, std::numeric_limits<float>::quiet_NaN(), 40, 50), 0.f);
    check("Infinite base", SpellPower(60, 10, std::numeric_limits<float>::infinity(), 40, 50), 0.f);
    check("Overflow", SpellPower(60, 10, std::numeric_limits<float>::max(), 40, 50), 0.f);

    std::cout << "Milk spell power checks " << checked << ", failures " << failed << '\n';
    return failed ? 1 : 0;
}
