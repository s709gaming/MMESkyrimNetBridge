#include "../include/SmartNarration.h"
#include <cassert>
#include <thread>
#include <vector>

int main() {
    using namespace std::chrono_literals;
    const auto now = std::chrono::steady_clock::now();
    MME::SmartNarration::Gate gate;
    assert(!gate.Offer(0,1,now) && !gate.Offer(42,0,now) && !gate.Offer(42,6,now));
    auto drink = gate.Offer(42,1,now);
    auto full = gate.Offer(42,3,now + 100ms);
    auto strip = gate.Offer(42,4,now + 200ms);
    auto conversion = gate.Offer(42,5,now + 300ms);
    assert(drink && full && strip && conversion);
    assert(!gate.Offer(42,1,now + 400ms) && !gate.Offer(42,5,now + 400ms));
    auto stranger = gate.Offer(17,1,now + 400ms);
    assert(stranger && gate.Claim(17,stranger,now + 500ms));
    assert(!gate.Claim(42,drink,now + 500ms) && !gate.Claim(42,strip,now + 500ms));
    assert(gate.Claim(42,conversion,now + 500ms) && !gate.Claim(42,conversion,now + 500ms));
    gate.Finish(42,conversion,true,now + 500ms);
    gate.Finish(42,drink,false,now + 1s);
    gate.Finish(17,stranger,false,now + 1s);
    assert(gate.Offer(17,1,now + 1s));
    assert(!gate.Offer(42,5,now + 15499ms));
    assert(gate.Offer(42,1,now + 15500ms));
    auto expired = gate.Offer(88,2,now + 16s);
    assert(!gate.Claim(88,expired,now + 25s));
    auto old = gate.Offer(88,2,now + 25s);
    gate.Reset();
    assert(!gate.Claim(88,old,now + 26s));
    std::vector<std::thread> threads;
    for (int rank = 1; rank < 5; ++rank) {
        threads.emplace_back([&,rank] { gate.Offer(6,rank,now + 27s); });
    }
    auto winner = gate.Offer(6,5,now + 27s);
    for (auto& t : threads) t.join();
    assert(gate.Claim(6,winner,now + 28s));
}
