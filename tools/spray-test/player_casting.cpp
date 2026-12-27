// Run with the MSVC developer shell. No game, SKSE or save is required.
#include "../../include/PlayerCasting.h"
#include <cassert>
#include <cmath>
#include <limits>

static void TestFlow()
{
    using namespace MME::Spray;
    using Buffer = SprayFrames<int>;
    Buffer queue;
    SprayClock clock;
    std::array<Buffer::Hit,2> hits{Buffer::Hit{41,700.f},Buffer::Hit{42,300.f}};
    const auto send = [&](std::uint32_t now, int mask) {
        const auto slice = clock.Step(now,mask);
        return slice.serial && queue.Push({slice,hits});
    };

    // Reproduce stream 13 ending after 2.128 s with the next press
    // arriving during its cleanup. Both start and stop before the VM drains.
    clock.serial = 12;
    assert(send(1000,1));
    auto frame = queue.Next(1100);
    assert(frame[0] == 13 && frame[1] == 0 && frame[3] == 1 && !frame[4] && frame[6] == 100);
    int charged = 0;
    for (unsigned now = 1200; now <= 3000; now += 200) {
        assert(!send(now-1,1));
        assert(send(now,1));
        frame = queue.Next(now);
        assert(frame[0] == 13 && frame[1] == 200 && frame[2] == 0 && frame[3] == 1);
        assert(queue.Take(frame[4],768.f,now) == 41 && !queue.Take(frame[4],768.f,now));
        charged += frame[1];
    }
    assert(send(3128,0));
    hits[0].target = 90;
    assert(send(3299,1) && !send(3380,0));
    frame = queue.Next(3500);
    assert(frame[0] == 13 && charged + frame[1] == 2128 && frame[3] == 0);
    assert(queue.Take(frame[4],768.f,3500) == 41);
    frame = queue.Next(3500);
    assert(frame[0] == 14 && frame[3] == 1 && frame[6] == 201);
    frame = queue.Next(3500);
    assert(frame[0] == 14 && frame[1] == 81 && !frame[3] && queue.Take(frame[4],768.f,3500) == 90);
    assert(!queue.Next(3500)[0]);

    // One hand joins, one leaves, the remaining hand keeps its own clock.
    assert(send(4000,1) && !send(4100,3) && !send(4150,2) && !send(4200,0));
    frame = queue.Next(4201);
    assert(frame[0] == 15);
    frame = queue.Next(4201);
    assert(frame[0] == 15 && frame[1] == 100 && !frame[2] && frame[3] == 3 && frame[4] && !frame[5]);
    const int orphan = frame[4];
    frame = queue.Next(4201);
    assert(!queue.Take(orphan,768.f,4201));
    assert(frame[1] == 50 && frame[2] == 50 && frame[3] == 2 && frame[4] && frame[5]);
    assert(!queue.Take(frame[4],699.f,4201) && queue.Take(frame[5],300.f,4201) == 42);
    frame = queue.Next(4201);
    assert(!frame[1] && frame[2] == 50 && !frame[3]);
    queue.Clear();
    assert(!queue.Take(frame[5],768.f,4201));

    // Cancelling the old flow must not discard an already queued recast.
    assert(send(5000,1) && !send(5100,0) && send(5150,2));
    queue.Cancel(16);
    assert(queue.Next(5200)[0] == 17);
    queue.Cancel(17);
    assert(!send(5350,2) && !send(5390,0) && !queue.Next(5400)[0]);
    assert(send(6000,3) && !send(6100,0) && send(8100,2));
    frame = queue.Next(8150);
    assert(frame[0] == 18 && !frame[1] && !frame[2] && !frame[3] && !frame[4] && !frame[5]);
    assert(queue.Next(8150)[0] == 19);
    assert(send(8200,0));
    frame = queue.Next(8200);
    assert(!queue.Take(frame[5],768.f,10200));

    // An abandoned listener has bounded storage and cannot replay stale hits.
    for (unsigned i = 0; i < 500; ++i) {
        send(11000+i*200,3);
        assert(queue.pending.size() <= Buffer::capacity);
    }
    assert(!queue.Next(111000)[3]);
    queue.Clear();
    assert(!queue.Next(0)[0]);
    clock.active = 0;
    assert(send(std::numeric_limits<std::uint32_t>::max()-99,3) && !send(100,0));
    frame = queue.Next(100);
    assert(frame[6] == 200);
    frame = queue.Next(100);
    assert(frame[1] == 200 && frame[2] == 200 && !frame[3]);

    // Save/load invalidates both the pending packet and a claimed ticket.
    const auto oldSerial = clock.serial;
    const auto oldTicket = frame[5];
    assert(send(400,2));
    clock.active = 0;
    queue.Clear();
    assert(send(0,2) && !send(35,0));
    frame = queue.Next(45);
    assert(frame[0] > oldSerial && !frame[1] && !frame[2]);
    frame = queue.Next(45);
    assert(!queue.Take(oldTicket,768.f,45));
    assert(!frame[3] && frame[2] == 35 && queue.Take(frame[5],768.f,45) == 42);

    // Sweep variable frame rates and button transitions across a timer wrap.
    std::uint32_t now = std::numeric_limits<std::uint32_t>::max()-1000;
    std::uint32_t state = 417;
    int previous = 0;
    std::array<unsigned,2> measured{}, expected{};
    for (int i = 0; i <= 50000; ++i) {
        state = state * 1664525u + 1013904223u;
        const unsigned delta = 1 + state % 50;
        const int mask = i == 50000 ? 0 : static_cast<int>((state >> 28) & 3);
        now += delta;
        if (previous & 1) expected[0] += delta;
        if (previous & 2) expected[1] += delta;
        send(now,mask);
        previous = mask;
        if (i % 15 && i != 50000) continue;
        for (auto sample = queue.Next(now); sample[0]; sample = queue.Next(now)) {
            measured[0] += sample[1];
            measured[1] += sample[2];
        }
    }
    assert(expected == measured);
}

int main()
{
    using namespace MME::Spray;
    TestFlow();
    HandMeter meter;
    const auto check = [&](std::uint32_t now, float left, float right) {
        const auto due = meter.Take(now);
        assert(std::abs(due[0]-left) < .00001f && std::abs(due[1]-right) < .00001f);
    };

    // A second hand starts midway through the first tick.
    meter.Update(1000,1);
    meter.Update(1100,3);
    check(1200,.2f,.1f);
    check(1200,0,0);
    // Releasing the first hand still bills its last partial interval.
    meter.Update(1250,2);
    meter.Update(1280,2);
    check(1400,.05f,.2f);
    meter.Update(1430,0);
    check(1790,0,.03f);
    check(36000,0,0);

    // Joining and stopping within one VM tick, with no intervening drain.
    meter.Update(40000,2);
    meter.Update(40020,1);
    meter.Update(40080,3);
    meter.Update(40150,0);
    check(40200,.13f,.09f);

    meter.Update(41000,3);
    meter.Update(41100,3);
    meter.Discard(1);
    check(41200,0,.2f);
    meter.Discard(3);
    check(42000,0,0);

    // Both hands pay a full five-second interval, including across timer wrap.
    meter.Update(std::numeric_limits<std::uint32_t>::max()-2499,3);
    check(2500,5,5);
    meter = {};
    check(0,0,0);

    BlastHistory shots;
    assert(!shots.Accept(0));
    assert(shots.Accept(73));
    assert(!shots.Accept(73));
    assert(shots.Accept(74));
    assert(!shots.Accept(73));
    for (std::uint32_t handle = 80; handle < 800; ++handle)
        assert(shots.Accept(handle) && !shots.Accept(handle));
    shots = {};
    assert(shots.Accept(799));  // Loading a save starts a new set of handles.
}
