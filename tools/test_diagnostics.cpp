#include "../include/Diagnostics.h"
#include <filesystem>
#include <fstream>
#include <iostream>
#include <nlohmann/json.hpp>
#include <thread>

namespace fs = std::filesystem;
using namespace MME::Diagnostics;
using Json = nlohmann::json;

static void Check(bool ok, const char* description)
{
    if (!ok) throw std::runtime_error(description);
}
static std::string Read(const fs::path& path)
{
    std::ifstream in(path, std::ios::binary);
    return { std::istreambuf_iterator<char>(in), {} };
}

int main()
{
    const auto root = fs::current_path() / "fixture";
    const auto docs = root / "SKSE";
    const auto file = docs / "MMEExtensions.log";
    const auto previous = docs / "MMEExtensions.previous.log";
    const auto report = docs / "MME Extensions Diagnostics" / "MME-Bug-Report.log";
    fs::create_directories(docs);
    const auto settings = fs::current_path() / "Data/SKSE/Plugins/StorageUtilData/MMEAlerts";
    fs::create_directories(settings);
    std::ofstream(settings / "Settings.json") << R"({"int":{"enablemmeextensions":1,"playermilkbar":1,"enablemovementslap":1,"PrivateName":999}})";
    for (const auto* log : {"MMEExtensions.previous.log", "MMEExtensions.part.log"}) fs::remove(docs / log);
    fs::remove(report.parent_path() / "MME-Bug-Report.tmp");
    std::ofstream(file) << "prior launch";
    Initialize(docs, "test");
    Write(Origin::Native, "[MME Settings] invalid startup configuration", 1, true);
    BeginSession(55);
    for (int i = 0; i < 5000; ++i) {
        Write(Origin::Papyrus, "disabled");
        Write(Origin::Native, "disabled");
    }
    Check(!Enabled() && Read(file) == "prior launch" && !fs::exists(previous), "silent startup");
    Write(Origin::Native, "[MME Tools] missing target PrivateName", 2, true);
    Write(Origin::Native, "[MME Tools] missing target PrivateName", 2, true);
    auto snapshot = Json::parse(Stats());
    Check(snapshot["mmeLines"] == 0 && snapshot["alarms"] == 1 && snapshot["suppressed"] == 1, "alarms");
    Check(!Export().empty() && Read(report).contains("missing") && Read(file) == "prior launch", "off report");
    Check(Read(report).contains("[MME Settings] invalid"), "startup alarms survive first load");
    Check(Read(report).contains("playermilkbar") && Read(report).contains("enablemovementslap"), "saved controls");
    Check(!Read(report).contains("PrivateName") && !fs::exists(previous), "off privacy");
    SetEnabled(true);
    Write(Origin::Native, "Player Milk Bar sent=true queueMs=1.25");
    Write(Origin::Papyrus, "[Milk Magic] room seconds=0.223999 | refresh=False");
    Write(Origin::Papyrus, "[MME Nearby] scan | elapsed seconds=0.375 | capacity=TRUE");
    Write(Origin::Papyrus, "[MME Actor Prompt] nearby refresh | elapsed seconds=-1.0");
    Write(Origin::Papyrus, "[MME Extensions Armor] detected | actor=PrivateName");
    Write(Origin::Papyrus, "[MME Dungeon Trap] test | entry accepted | target=PrivateName");
    Write(Origin::Papyrus, "[MME Dungeon Trap] test | cleanup | confirmed release=TRUE");
    Write(Origin::Papyrus, "[MME Dungeon Trap] test | failure=animation phase timeout | actor=PrivateName");
    Write(Origin::Papyrus, "[MME PrivateName] dialogue=PrivateSpeech\r\n[Milk Show] token=SecretToken");
    Write(Origin::Native, "[Milk Jet] hit actor=PrivateName C:\\Users\\PrivateName");
    Write(Origin::Papyrus, "[Milk Show] started");
    Write(Origin::Papyrus, "[Milk Spray] queued");
    RecordRegression(R"({"elapsedMs":71,"passed":22,"failed":1,"nativePassed":4,"nativeFailed":0,"run":3,"failures":["api"]})");
    SetEnabled(false);
    snapshot = Json::parse(Stats());
    Check(snapshot["mmeLines"] == 12 && snapshot["nativeLines"] == 2 && snapshot["papyrusLines"] == 10, "source counts");
    Check(snapshot["armorDetections"] == 1 && snapshot["peakArmorDetectionsInOneSecond"] == 1 &&
          snapshot["trapEntries"] == 1 && snapshot["confirmedReleases"] == 1 && snapshot["phaseTimeouts"] == 1, "event parity");
    Check(snapshot["performance"]["meterQueue"]["peakMs"] == 1.25 &&
          snapshot["performance"]["capacityScan"]["meanMs"] == 375 &&
          snapshot["performance"]["magicRoom"]["count"] == 1 &&
          !snapshot["performance"].contains("promptRefresh"), "duration keys");
    Check(!snapshot.dump().contains("PrivateName") && Summary().contains("22 passed"), "summary");
    const auto contents = Read(file);
    Check(Read(previous) == "prior launch" && contents.contains("[Papyrus] [Milk Magic]") &&
          contents.contains("[Native] [Milk Jet]") && contents.contains("PrivateSpeech"), "unified log");
    Check(std::count(contents.begin(), contents.end(), '\n') == 12, "one event per line");
    fs::create_directories(root / "Logs/Script");
    std::ofstream(root / "Logs/Script/Papyrus.0.log") << "error: hammer comment\nerror: PrivateName SecretToken\nstack:\n [quest].MMESprayControl.Run() - code\n"
        << "error: Cannot cast from None to Int[]\nstack:\n\t<unknown self>.mmenativetests.Run() - code\n";
    Check(Json::parse(Stats())["loggedStackFrames"]["Milk Magic"] == 1, "engine stack without raw text");
    Check(Json::parse(Stats())["loggedStackFrames"]["Regression"] == 1, "global script stack");
    Check(!Export().empty() && Read(report).contains("\"mmeErrorLines\": 2") && Read(report).contains("capacityScan"), "report replacement");
    Check(!Read(report).contains("Private") && !Read(report).contains("SecretToken") &&
          !Read(report).contains("C:\\Users"), "export privacy");
    Write(Origin::Native, "queued before switch");
    Write(Origin::Papyrus, "off alarm", 2, true);
    Check(Read(file) == contents, "off barrier");
    BeginSession(56);
    snapshot = Json::parse(Stats());
    Check(snapshot["lastRegression"].is_null() && snapshot["mmeLines"] == 0 && snapshot["session"] == 56, "session reset");
    Check(!Export().empty() && Read(report).contains("[MME Settings] invalid") &&
          !Read(report).contains("[MME Tools] missing"), "startup separate from prior save");
    SetEnabled(true);
    auto flood = [] {
        const auto message = "[Milk Spray] " + std::string(2300, 'x');
        for (int i=0; i<1300; ++i) Write(Origin::Native, message);
    };
    std::thread first(flood), second(flood);
    first.join(); second.join();
    SetEnabled(false);
    Check(fs::file_size(file) < 4194304 && fs::exists(docs / "MMEExtensions.part.log") &&
          Read(previous) == "prior launch" && Json::parse(Stats())["mmeLines"] == 2600, "rotation");
    Check(!Export().empty() && fs::file_size(report) < 100000, "bounded report");
    const auto good = Read(report);
    const auto temp = report.parent_path() / "MME-Bug-Report.tmp";
    fs::create_directory(temp);
    Check(Export().empty() && Read(report) == good, "failed export preserves previous report");
    Initialize(file, "cannot be directory");
    SetEnabled(true);
    Write(Origin::Papyrus, "test disk failure");
    SetEnabled(false);
    Check(Json::parse(Stats())["writeFailed"] == true && Export().empty(), "disk failure");
    for (const auto* log : {"MMEExtensions.log", "MMEExtensions.previous.log", "MMEExtensions.part.log"}) fs::remove(docs / log);
    fs::remove(settings / "Settings.json");
    std::cout << "Combined diagnostics checks passed.\n";
}
