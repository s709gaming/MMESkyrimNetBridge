// Run with the MSVC developer shell. No game, SKSE or save is required.
#include "../../include/PlayerCasting.h"
#include "../../include/BlastPose.h"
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

static void TestBlastReleases()
{
    using Queue = MME::Spray::BlastQueue<int>;
    Queue shots;
    // A second press happens before the first projectile reaches the manager.
    *shots.Start(1000,1,false) = 500;
    shots.Finish(1016);
    *shots.Start(1032,1,false) = 600;
    assert(shots.Claim(1048,1,48)->capture == 500);
    shots.Finish(1048);
    assert(shots.pending.size() == 1 && shots.Claim(1064,1,32)->capture == 600);
    shots.Finish(1064);
    assert(shots.pending.empty());

    // Two same-hand projectiles can appear in reverse order, even within
    // one manager scan. When projectile age is unavailable, use FIFO.
    for (bool ageKnown : {false,true}) {
        *shots.Start(2000,2,false) = 41;
        *shots.Start(2030,2,false) = 42;
        assert(shots.Claim(2040,2,ageKnown ? 10 : 0)->capture == (ageKnown ? 42 : 41));
        assert(shots.Claim(2040,2,ageKnown ? 40 : 0)->capture == (ageKnown ? 41 : 42));
        shots.Finish(2040);
        assert(shots.pending.empty());
    }

    // Different hands have independent aim, cancellation and release order.
    *shots.Start(3000,1,false) = 11;
    *shots.Start(3030,2,false) = 12;
    shots.pending.front().cancelled = 1;
    const auto* right = shots.Claim(3050,2,0);
    assert(right && right->capture == 12 && !right->cancelled);
    const auto* left = shots.Claim(3050,1,0);
    assert(left && left->capture == 11 && left->cancelled == 1);
    shots.Finish(3050);
    assert(shots.pending.empty());

    // A cleared spell can leave only the wrong hand in the event.
    *shots.Start(3500,1,false) = 91;
    assert(!shots.Claim(3510,2,10));
    shots.Finish(3510);
    assert(shots.Claim(3520,2,20)->capture == 91);
    shots.Finish(3520);
    assert(shots.pending.empty());

    // Same-tick callbacks share their aim. Either hand can arrive one frame late.
    *shots.Start(4000,1,false) = 13;
    assert(!shots.Start(4000,2,false));
    assert(shots.Claim(4016,2,0)->capture == 13);
    shots.Finish(4016);
    assert(shots.Claim(4032,1,0)->capture == 13);
    shots.Finish(4032);
    assert(shots.pending.empty());
    *shots.Start(5000,3,true) = 14;
    assert(!shots.Start(5000,3,true));
    assert(shots.Claim(5016,2,16)->dual);
    shots.Finish(5016);
    assert(shots.pending.empty());

    // Duplicate events with only one projectile must not steal the next shot.
    *shots.Start(6000,2,false) = 15;
    shots.Start(6000,2,false);
    assert(shots.Claim(6016,2,16)->capture == 15);
    shots.Finish(6016);
    *shots.Start(6032,2,false) = 16;
    assert(shots.Claim(6048,2,0)->capture == 16);
    shots.Finish(6048);
    for (int i = 0; i < 3; ++i) shots.Finish(6064);
    assert(shots.pending.empty());

    *shots.Start(7000,3,false) = 99;
    assert(!shots.Claim(7251,1,0));
    shots.Finish(7251);
    assert(shots.pending.empty());
    *shots.Start(std::numeric_limits<std::uint32_t>::max()-10,0,false) = 77;
    assert(shots.Claim(7,1,18)->capture == 77);
    shots.Finish(7);
    assert(shots.pending.empty());
    for (unsigned i = 0; i < 100; ++i) shots.Start(i,3,false);
    assert(shots.pending.size() == 8);
    shots.pending.clear();
    assert(!shots.Claim(105,1,16));
}

static void TestJetContacts()
{
    MME::Spray::JetContacts contacts;
    contacts.Record(1,42,1.f); // The first shot hits a wall.
    contacts.Record(2,75,1.1f);
    assert(contacts.Take(75,1.2f) == 2);
    assert(contacts.Take(75,1.2f) == 0);
    // A later, shorter shot can land first, even on the same actor.
    contacts.Record(4,75,1.3f);
    contacts.Record(3,75,1.4f);
    assert(contacts.Take(75,1.5f) == 4);
    assert(contacts.Take(75,1.5f) == 3);
    contacts.Record(-5,75,1.6f);
    assert(contacts.Take(75,1.6f) == -5);
    assert(contacts.Take(75,1.6f) == 0);
    contacts.Record(7,0,1.7f);
    contacts.Record(8,0,1.8f);
    assert(contacts.Take(75,1.9f) == 8);
    assert(contacts.Take(75,2.0f) == 0);
    contacts.Record(9,75,2.0f);
    assert(!contacts.Take(75,3.1f));

    // A short-lived missile with no surviving collidee. The Papyrus callback
    // can be delayed well beyond the anonymous quarter-second fallback.
    contacts.Record(10,0,4.f);
    contacts.Confirm(75,4.032f);
    assert(!contacts.Take(42,4.05f));
    assert(contacts.Take(75,6.026f) == 10);
    assert(!contacts.Take(75,6.026f));

    // Effect first. An old miss and an unrelated wall are not the receipt.
    contacts.Record(11,0,7.f);
    contacts.Confirm(75,7.18f);
    assert(!contacts.Take(75,7.19f));
    contacts.Record(12,42,7.20f);
    contacts.Record(-13,0,7.21f);
    assert(contacts.Take(75,7.65f) == -13);
    assert(contacts.Take(42,7.65f) == 12);
    assert(!contacts.Take(75,7.65f));

    // When two disappearances surround the event, pick the closer one.
    contacts.Record(14,0,8.f);
    contacts.Confirm(75,8.09f);
    contacts.Record(15,0,8.10f);
    assert(contacts.Take(75,8.6f) == 15);
    assert(!contacts.Take(75,8.6f));

    // A real collision with the named actor wins over a closer disappearance.
    contacts.Record(16,75,9.f);
    contacts.Record(17,0,9.05f);
    contacts.Confirm(75,9.06f);
    assert(contacts.Take(75,10.3f) == 16);
    assert(!contacts.Take(75,10.3f));

    // Both hands hit the same actor, with a poll on either side of the events.
    contacts.Record(18,0,11.f);
    contacts.Confirm(75,11.01f);
    contacts.Confirm(75,11.05f);
    contacts.Record(19,0,11.06f);
    assert(contacts.Take(75,11.8f) == 18);
    assert(contacts.Take(75,11.8f) == 19);
    assert(!contacts.Take(75,11.8f));

    contacts.Confirm(75,12.f);
    contacts.Record(20,0,12.01f);
    contacts.Record(21,0,12.05f);
    contacts.Confirm(42,12.06f);
    assert(contacts.Take(42,12.12f) == 21);
    assert(contacts.Take(75,12.12f) == 20);
    assert(!contacts.Take(42,12.12f));

    // Stale or invalid confirmations cannot lengthen a later miss.
    contacts.Confirm(75,13.f);
    contacts.Confirm(0,13.49f);
    contacts.Record(22,0,13.5f);
    assert(!contacts.Take(75,13.76f));
    contacts.Confirm(75,14.f);
    contacts.Record(23,0,14.f);
    assert(!contacts.Take(75,16.51f));
    contacts.Confirm(75,17.f);
    contacts = {};
    contacts.Record(24,0,17.03f);
    assert(!contacts.Take(75,17.5f));

    // If polling never finds a matching receipt, retrying must not turn
    // a stale miss into a hit once the pairing window expires.
    contacts.Record(25,0,18.f);
    contacts.Confirm(75,18.20f);
    assert(!contacts.Take(75,18.21f));
    assert(!contacts.Take(75,18.34f));
    contacts.Record(26,42,19.f);
    contacts.Confirm(75,19.01f);
    assert(!contacts.Take(75,19.03f));
    assert(contacts.Take(42,19.03f) == 26);

    // Both queues stay bounded even if a listener stops draining them.
    for (int n = 1; n <= 256; ++n) {
        contacts.Record(n,75,20.f);
        contacts.Confirm(75,20.f);
    }
    assert(contacts.recent.size() == 128 && contacts.effects.size() == 16);
    assert(!contacts.Take(75,23.f));
    assert(contacts.recent.empty() && contacts.effects.empty());
}

int main()
{
    using namespace MME::Spray;
    TestFlow();
    TestJetContacts();
    using MME::Spray::BlastPose;
    assert(BlastPose(0.f,0.f).scale == 0.f);
    assert(BlastPose(0.f,50.f).tip == 50.f);
    assert(BlastPose(.2f,50.f).scale == 0.f);
    assert(BlastPose(.2f,6400.f).tip - BlastPose(.1f,6400.f).tip == 250.f);
    assert(BlastPose(2.55f,6400.f).tip == 6400.f);
    assert(BlastPose(2.75f,6400.f).scale == 0.f);
    for (float distance : {10.f,120.f,600.f,6400.f}) {
        for (int frame=0; frame<240; ++frame) {
            const auto pose = BlastPose(frame/120.f,distance);
            assert(pose.tip <= distance && pose.tip >= 446.48f * pose.scale - .001f);
            assert(pose.scale >= 0.f && pose.scale <= 1.00001f);
        }
    }
    TestBlastReleases();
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
