#include "../include/PatronEncounters.h"
#include "../include/PatronChoices.h"
#include <array>
#include <barrier>
#include <cassert>
#include <thread>

int main() {
    using namespace MME::Patrons;
    for (int a = 0; a <= 100; ++a) {
        for (int b = 0; b <= 100 - a; ++b) {
            Weights w{a, b, 100 - a - b};
            for (int field=0; field<3; ++field) {
                for (int x=0; x<=100; ++x) {
                    const auto out = balance(w,field,x);
                    assert(out[0]+out[1]+out[2]==100);
                    assert(out[field]==(w[field]==100 ? 100 : x));
                    for (int i=0; i<3; ++i)
                        assert(out[i]>=0 && (w[i] || field==i || out[i]==0));
                }
            }
        }
    }
    static_assert(choose({50,25,25},7,49)==1 && choose({50,25,25},7,50)==2);
    static_assert(choose({50,25,25},4,0)==3 && choose({0,0,100},3,0)==0);
    MME::Patrons::Reservations table;
    table.reset(1);
    std::array<int, 4> tickets{};
    for (int i = 0; i < 4; ++i) {
        tickets[i] = table.reserve(i, i + 1, i + 11, 1);
        assert(tickets[i] > 0);
    }
    assert(table.reserve(3, 21, 22, 1) == -1);
    assert(table.reserve(4, 21, 0, 1) == -2);
    assert(!table.select(tickets[1], 1, 23, 1));
    assert(!table.select(tickets[1], 2, 11, 1));
    assert(table.reserved(12, 0, true));
    assert(table.select(tickets[1], 2, 23, 1));
    assert(!table.reserved(12, 0, false));
    assert(!table.reserved(23, tickets[1], true));
    assert(!table.release(tickets[1], 2));
    assert(table.reserve(4, 23, 25, 1) == 0);
    for (int i = 4; i <= 8; ++i) {
        int group = table.reserve(i, i + 20, i + 30, 1);
        assert(group > 0 && !table.select(group, i + 20, 41, 1));
    }
    assert(table.reserved(38, 0, false) && !table.reserved(38, 0, true));
    assert(table.reserve(9, 44, 45, 1) == -2);
    assert(table.release(tickets[2], 1));
    assert(!table.release(tickets[2], 1));
    assert(table.reserve(2, 24, 13, 1) == 0);
    int search = table.reserve(2, 3, 0, 1);
    assert(search > 0 && !table.select(search, 3, 3, 1));
    assert(table.select(search, 3, 13, 1));
    table.reset(2);
    assert(!table.reserved(13, 0, false));
    assert(table.reserve(1, 3, 13, 1) == -2);
    assert(!table.release(search, 2));
    assert(table.reserve(0, 3, 3, 2) == -2);

    // Four independent searches finish at once with the same customer.
    std::barrier<> start(4);
    std::array<std::thread, 4> threads;
    std::array<bool, 4> won{};
    for (int i = 0; i < 4; ++i) {
        threads[i] = std::thread([&, i] {
            int ticket = table.reserve(i, i + 1, 0, 2);
            assert(ticket > 0);
            start.arrive_and_wait();
            won[i] = table.select(ticket, i + 1, 99, 2);
            if (!won[i]) assert(table.select(ticket, i + 1, i + 11, 2));
        });
    }
    int count = 0;
    for (auto& t : threads) t.join();
    for (bool success : won) if (success) ++count;
    assert(count == 1 && table.reserved(99, 0, true));
}
