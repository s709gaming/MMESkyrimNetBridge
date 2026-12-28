#include "../include/NativeRegressionChecks.h"
#include <iostream>
#include <stdexcept>

namespace
{
    void Require(bool ok, const char* name)
    {
        if (!ok) throw std::runtime_error(name);
    }
}

int main()
try {
    using namespace MME::NativeRegression;
    const auto cases = RunCases();
    for (const auto& id : cases.failures) std::cerr << id << '\n';
    Require(cases.total == expected && cases.failures.empty(), "production checks");
    Session test;
    Require(test.Run(0).empty(), "zero token");
    const int stale = test.Begin();
    Require(test.Finish(stale, 100, 0, 0).is_null(), "finish before checks");
    const int id = test.Begin();
    Require(id > 0 && id != stale && test.Run(stale).empty(), "stale run");
    Require(test.Run(id) == std::vector{version, id, expected, 0}, "wrong reply");
    Require(test.Run(id).empty(), "repeat checks");
    Require(test.Finish(stale, 100, 0, 0).is_null(), "stale finish");
    const auto result = test.Finish(id, 100, 0, 0);
    Require(result.at("run") == id && result.at("passed") == 100 && result.at("failed") == 0 &&
        result.at("nativePassed") == expected + bindingCount && result.at("nativeFailed") == 0 &&
        result.at("elapsedMs") >= 0 && result.at("failures").empty(), "combined result");
    Require(test.Finish(id, 100, 0, 0).is_null(), "repeated finish");
    const int interrupted = test.Begin();
    test.Run(interrupted);
    test.Reset();
    Require(test.Finish(interrupted, 100, 0, 0).is_null(), "load boundary");

    const auto finish = [&](int total, int failed, int mask) {
        const int run = test.Begin();
        test.Run(run);
        return test.Finish(run, total, failed, mask);
    };
    Require(finish(0, 0, 0).is_null() && finish(1, 0, 0).is_null(), "missing suites");
    Require(finish(100, -1, 0).is_null() && finish(100, 101, 0).is_null(), "invalid failures");
    Require(finish(100, 0, 1).is_null() && finish(100, 99, 0).is_null(), "dropped native checks");
    Require(finish(100, 0, 1 << (bindingCount + suiteCount)).is_null() && finish(100, 0, -1).is_null(), "invalid mask");
    Require(finish(100, 1, 0).is_null() && finish(100, 1, 1 | (1 << 5)).is_null(), "invalid suite failures");
    const auto injected = finish(100, 3, 9 | (1 << 24));
    Require(injected.at("failed") == 3 && injected.at("nativeFailed") == 2 &&
        injected.at("nativePassed") == expected + bindingCount - 2 &&
        injected.at("failures") == nlohmann::json::array({"room.absent", "meter.revision", "meter"}),
        "mixed failures");
    for (int i = 0; i < suiteCount; ++i)
        Require(finish(100, 2, 1 << (i + bindingCount)).at("failures") == nlohmann::json::array({suites[i]}),
            "one suite with multiple failures");
    std::cout << "PASS: " << expected << " native checks and run validation under NDEBUG\n";
    return 0;
} catch (const std::exception& error) {
    std::cerr << error.what() << '\n';
    return 1;
}
