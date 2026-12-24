#include "../include/MilkFXEvidence.h"
#include <cassert>
#include <cstring>
#include <limits>

using namespace MME::MilkFXObserver;

int main()
{
    Report r{};
    r.id = 1;
    r.actor = 11;
    r.ended = -1;
    r.capacity = 15;
    r.length = 14;
    std::memcpy(r.cause, "mod event leak", 14);
    assert(r.Valid() && r.Matches(false) && !r.Matches(true));
    Evidence a{}, b{};
    a.Sample(r, 1);
    assert(!a.active);
    r.welled = 0.000001f;
    a.Sample(r, 2);
    assert(a.active);
    r.welled *= 2;
    a.Sample(r, 3);
    assert(a.active);
    r.actor = 22;
    r.id = 2;
    r.welled = 0;
    r.length = 15;
    std::memcpy(r.cause, "mod event spurt", 15);
    assert(r.Matches(true) && !r.Matches(false));
    b.Sample(r, 3);
    assert(!b.active && a.active);
    r.emitted = 1;
    b.Sample(r, 3.1);
    assert(b.active);
    r.capacity = 31;
    r.length = 28;
    assert(!r.Matches(true));
    b.Sample(r, 3.6);
    assert(!b.active);
    ++r.emitted;
    b.Sample(r, 4);
    assert(b.active);
    r.ended = 4;
    b.Sample(r, 4.01);
    assert(!b.active);
    r.id++;
    r.emitted = 0;
    r.ended = -1;
    b.Sample(r, 4.02);
    assert(!b.active);
    r.welled = std::numeric_limits<float>::quiet_NaN();
    assert(!r.Valid());
}
