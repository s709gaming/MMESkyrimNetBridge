#include "../include/MilkCover.h"
#include <iostream>
#include <limits>
#include <stdexcept>

int main()
{
    auto check = [](bool ok, const char* name) {
        if (!ok) throw std::runtime_error(name);
    };
    MME::Cover::Window w;
    check(!w.Confirm(0, 1) && !w.Confirm(1, -1) &&
        !w.Confirm(1, std::numeric_limits<float>::quiet_NaN()) && !w.target, "invalid input");
    check(!w.Confirm(1, 0) && !w.Confirm(1, 0) && !w.Confirm(1, .24f), "same miss");
    check(w.Confirm(1, .25f), "second sample");
    check(!w.Confirm(1, 4) && w.Confirm(1, 4.25f), "time to move");
    check(!w.Confirm(1, 8.25f) && !w.Confirm(1, 16.25f), "persistent cover retry limit");
    check(!w.Confirm(1, 25) && w.Confirm(1, 25.55f), "quiet gap starts fresh");
    check(!w.Confirm(2, 26) && !w.Confirm(1, 27) && w.Confirm(1, 28), "target changed");
    check(!w.Confirm(1, 1) && w.Confirm(1, 2), "clock reset");
    w = {};
    check(!w.Confirm(1, 3) && w.Confirm(1, 4), "clear after successful shot");
    std::cout << "Milk cover recovery checks passed\n";
}
