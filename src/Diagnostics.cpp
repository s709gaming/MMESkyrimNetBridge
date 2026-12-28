#include "../include/Diagnostics.h"

#include <algorithm>
#include <array>
#include <charconv>
#include <cctype>
#include <chrono>
#include <cmath>
#include <deque>
#include <format>
#include <fstream>
#include <map>
#include <mutex>
#include <nlohmann/json.hpp>
#include <optional>
#include <sstream>
#include <unordered_map>

namespace MME::Diagnostics
{
    std::atomic_bool enabled{ false };

    namespace
    {
        using namespace std::literals;
        using Clock = std::chrono::steady_clock;
        using Json = nlohmann::json;
        namespace fs = std::filesystem;
        constexpr std::size_t maxLog = 4 * 1024 * 1024;
        constexpr auto logName = "MMEExtensions.log";
        constexpr auto previousName = "MMEExtensions.previous.log";

        // Only these labels and measured values can leave the private local log.
        std::string_view Category(std::string_view line, Origin source)
        {
            constexpr std::string_view categories[] = {
                "MME Extensions Armor", "MME Extensions Body", "MME Extensions Armor Lookup", "MME Extensions Maid Body",
                "MME Extensions Maid Weight", "MME Arousal Scan", "MME Armor Familiarity", "MME Maid Roster UI",
                "MME Extensions Dwemer Effects", "MME Extensions Dwemer Armor", "MMEAlert Armor Stripping",
                "MME Narration Editor", "MME Mimic Placement", "MME Post Milking", "MME Voice", "MMEAlert NPC Drink",
                "MMEAlert Arousal", "MME Dialogue Knowledge", "MME Extensions Arousal Effects",
                "MME Extensions Reaction Animation", "MME Extensions Dialogue Timing", "MME Extensions Actor Drink",
                "MME Extensions Movement Slap", "MME Extensions Diagnostics", "MME Actor Prompt",
                "MME Movement Native", "MME Movement NPC", "MME Movement", "MME Boss Chest", "MME Chest Pool",
                "MME Dungeon Trap", "MME Item Attachments", "MME Dialogue", "MME Fittings", "MME Nearby",
                "MME Followers", "MME Trade", "MME Leaks", "MME Milk FX", "MME Fullness", "MME Lock Protection",
                "MME Actor Preparation", "MME Balance", "MME Settings", "MME Bug Report", "MME Regression",
                "MME Startup", "MME Player Milk Bar", "MME Bottles", "MME Market", "MME Survival", "MME Milking",
                "MME Patron", "MME Patron Encounter", "MME Patron Dialogue", "MME Orders", "MME Tools", "MME API",
                "MMEAlert SkyrimNet", "MMEAlert SkyrimNet BF", "MME Smart Narration", "MME Milk Drink",
                "MME BF Lifecycle", "MME Trap Chance", "MME Milk Leaks", "MME Core", "MME Vendor Timing",
                "Milk Aid", "Milk Magic", "Milk Jet", "Milk Spray", "Milk Show", "Spray", "Silly"
            };
            if (line.starts_with("[")) {
                const auto close = line.substr(0, 64).find(']');
                const auto key = close == line.npos ? std::string_view{} : line.substr(1, close - 1);
                for (auto label : categories) if (key == label) return label;
            }
            if (line.starts_with("Player Milk Bar ")) return "MME Player Milk Bar";
            if (line.starts_with("Outfit maintenance:")) return "MME Extensions Armor";
            if (line.starts_with("MME Milk FX ")) return "MME Milk FX";
            if (line.starts_with("Movement audio:")) return "MME Movement Native";
            return source == Origin::Native ? "MME Native" : "MME Scripts";
        }

        std::string_view Operation(std::string_view line)
        {
            for (auto reason : {"animation phase timeout", "timeout", "timed out", "queue full",
                     "registration failed", "unavailable", "missing", "invalid", "mismatch", "rejected",
                     "failure", "failed", "detected", "entry accepted", "confirmed release", "cleanup",
                     "opened", "closed", "start", "finish", "skipped", "changed", "queued", "refresh",
                     "applied", "scan", "complete", "hit ", "reset", "ready", "saved", "sent"}) {
                if (line.contains(reason)) return reason;
            }
            return "event";
        }

        std::optional<double> Numeric(std::string_view line, std::string_view key)
        {
            const auto pos = line.find(key);
            if (pos == line.npos) return {};
            line.remove_prefix(pos + key.size());
            double value{};
            const auto end = line.data() + line.size();
            const auto [next, ec] = std::from_chars(line.data(), end, value, std::chars_format::fixed);
            if (ec != std::errc{} || (next != end && *next != ' ' && *next != '|') ||
                !std::isfinite(value) || value < 0 || value > 3600000) return {};
            return value;
        }

        struct Sample
        {
            std::uint64_t count{};
            double sum{}, peak{};
            void Add(double ms)
            {
                ++count;
                sum += ms;
                peak = std::max(peak, ms);
            }
        };

        struct Counters
        {
            std::uint64_t scripts{}, native{}, alarms{}, suppressed{}, warnings{};
            std::uint64_t armor{}, second{}, burst{}, peak{}, entries{}, releases{}, timeouts{};
            std::map<std::string, std::uint64_t> tags, failures;
            std::map<std::string, Sample> samples;
            std::deque<std::string> recent, alerts;

            void Count(std::string_view line, std::string_view tag, std::uint64_t ms)
            {
                ++tags[std::string(tag)];
                if (line.starts_with("[MME Extensions Armor] detected |")) {
                    ++armor;
                    if (second != ms / 1000) {
                        second = ms / 1000;
                        burst = 0;
                    }
                    peak = std::max(peak, ++burst);
                } else if (tag == "MME Dungeon Trap") {
                    entries += line.contains(" | entry accepted |");
                    releases += line.contains(" | cleanup |") &&
                        (line.contains("confirmed release=TRUE") || line.contains("confirmed release=true") ||
                         line.contains("confirmed release=True"));
                    if (line.contains(" | failure=")) {
                        const auto reason = Operation(line.substr(line.find(" | failure=") + 11));
                        ++failures[std::string(reason)];
                        timeouts += reason == "animation phase timeout";
                    }
                }
            }

            std::string Measure(std::string_view line, std::string_view tag)
            {
                const char* name = nullptr;
                std::optional<double> elapsed;
                double factor = 1000;
                if (line.starts_with("[MME Nearby] scan |")) {
                    name = line.contains("capacity=TRUE") ? "capacityScan" : "nearbyScan";
                    elapsed = Numeric(line, "elapsed seconds=");
                } else if (line.starts_with("[MME Actor Prompt] nearby refresh |")) {
                    name = "promptRefresh";
                    elapsed = Numeric(line, "elapsed seconds=");
                } else if (tag == "MME Balance") {
                    name = "balance";
                    elapsed = Numeric(line, "elapsed seconds=");
                } else if (tag == "Milk Magic" && line.contains("room seconds=")) {
                    name = "magicRoom";
                    elapsed = Numeric(line, "room seconds=");
                } else if (tag == "MME Player Milk Bar") {
                    name = "meterQueue";
                    factor = 1;
                    elapsed = Numeric(line, "queueMs=");
                } else if (tag == "Milk Magic" && line.contains("applyMs=")) {
                    name = "magicHit";
                    factor = 1;
                    elapsed = Numeric(line, "applyMs=");
                } else if (line.starts_with("Outfit maintenance:")) {
                    name = "outfitCheck";
                    factor = .001;
                    elapsed = Numeric(line, " in ");
                }
                if (!elapsed || *elapsed * factor > 3600000) return {};
                const auto ms = *elapsed * factor;
                samples[name].Add(ms);
                return std::format(" {}={:.3f}ms", name, ms);
            }

            Json Snapshot() const
            {
                Json perf = Json::object();
                for (const auto& [name, s] : samples) {
                    perf[name] = {{"count", s.count}, {"meanMs", s.sum / s.count}, {"peakMs", s.peak}};
                }
                std::vector<std::pair<std::string, std::uint64_t>> sorted(tags.begin(), tags.end());
                std::ranges::sort(sorted, [](const auto& a, const auto& b) { return a.second > b.second; });
                Json busiest = Json::object();
                for (const auto& [key, count] : sorted) {
                    busiest[key] = count;
                    if (busiest.size() == 8) break;
                }
                return { {"source", logName}, {"loggingNow", Enabled()}, {"scope", "This save session, recorded events only"},
                    {"status", scripts + native ? "sampled" : "no_mme_lines"}, {"mmeLines", scripts + native},
                    {"nativeLines", native}, {"papyrusLines", scripts}, {"alarms", alarms}, {"warnings", warnings},
                    {"suppressed", suppressed}, {"busiestTags", busiest}, {"loggedStackFrames", Json::object()},
                    {"armorDetections", armor}, {"peakArmorDetectionsInOneSecond", peak},
                    {"trapEntries", entries}, {"confirmedReleases", releases}, {"phaseTimeouts", timeouts},
                    {"trapFailures", failures}, {"performance", perf} };
            }
        };

        // One lock orders the two sources and makes disabling a barrier for pending writes.
        struct Journal
        {
            std::mutex mutex;
            fs::path directory;
            std::string runtime;
            Clock::time_point start = Clock::now(), flushed = start;
            std::ofstream output;
            std::uint64_t bytes{}, serial{};
            std::int32_t session{};
            bool opened{}, rotated{}, writeFailed{}, startup{true};
            std::deque<std::string> startupAlerts;
            void Flush()
            {
                if (output.is_open() && !output.flush()) writeFailed = true;
            }
            std::unordered_map<std::size_t, Clock::time_point> duplicates;
            Counters metrics;
            Json regression = nullptr;

            Json Snapshot() const
            {
                auto result = metrics.Snapshot();
                result["session"] = session;
                result["startupAlerts"] = startupAlerts.size();
                result["lastRegression"] = regression;
                result["truncated"] = rotated;
                result["writeFailed"] = writeFailed;
                return result;
            }

            bool Open(bool rollover)
            {
                if (directory.empty() || writeFailed) return false;
                const auto path = directory / logName;
                if (output.is_open()) output.close();
                if (opened && !rollover) {
                    output.open(path, std::ios::app | std::ios::binary);
                    return output.good();
                }
                std::error_code ec;
                if (fs::exists(path, ec)) {
                    fs::rename(path, directory / (rollover ? "MMEExtensions.part.log" : previousName), ec);
                }
                if (ec) return false;
                output.open(path, std::ios::binary);
                if (!output) return false;
                opened = true;
                rotated |= rollover;
                bytes = 0;
                return true;
            }

            void Append(const std::string& line, Clock::time_point now, bool flush)
            {
                if (writeFailed) return;
                const bool full = bytes + line.size() > maxLog;
                if ((full || !output.is_open()) && !Open(full)) {
                    writeFailed = true;
                    return;
                }
                output << line;
                bytes += line.size();
                if (flush || now - flushed >= 1s || serial % 32 == 0) {
                    output.flush();
                    flushed = now;
                }
                if (!output) writeFailed = true;
            }
        };

        Journal& State()
        {
            // SKSE can still send log events during shutdown.
            static auto* state = new Journal;
            return *state;
        }

        std::mutex reportMutex;
        const fs::path settingsRoot = "Data/SKSE/Plugins/StorageUtilData/MMEAlerts";

        Json Installation()
        {
            Json info;
            for (const auto* file : {"MME Extensions - Player Milk Bar.esp", "MME Extensions - Maid Roster.esp",
                     "SKSE/Plugins/SkyrimNet.dll", "SKSE/Plugins/Magelight.dll", "SKSE/Plugins/MilkFX.dll",
                     "SKSE/Plugins/OpenAnimationReplacer.dll", "SexLab.esm", "OStim.esp", "MilkModNEW.esp"}) {
                std::error_code ec;
                info["filesPresent"][file] = fs::is_regular_file(fs::path("Data") / file, ec);
            }
            std::ifstream config(settingsRoot / "Settings.json");
            auto settings = Json::parse(config, nullptr, false);
            info["settingsReadable"] = settings.is_object();
            if (settings.is_object() && settings.contains("int") && settings["int"].is_object()) {
                const auto& values = settings["int"];
                for (const auto* key : {"enablepapyrustrace", "chesteventpoolchance", "enablemmeextensions", "enablearousaleffects",
                         "enablechesteventpool", "maidrosteruienabled", "playermilkbar", "enablemovementslap"}) {
                    if (values.contains(key) && values[key].is_number_integer()) info["saved"][key] = values[key];
                }
            }
            return info;
        }

        // Read only on request. Never copy engine lines, names, paths or conversations.
        std::string Tail(const fs::path& path)
        {
            std::ifstream in(path, std::ios::ate | std::ios::binary);
            const std::streamoff end = in.tellg();
            if (end <= 0) return {};
            const auto count = std::min<std::streamoff>(end, 1024 * 1024);
            in.seekg(end - count);
            std::string text(static_cast<std::size_t>(count), '\0');
            in.read(text.data(), count);
            text.resize(static_cast<std::size_t>(in.gcount()));
            if (end > count) {
                const auto first = text.find('\n');
                if (first == text.npos) return {};
                text.erase(0, first + 1);
            }
            return text;
        }

        Json Engine(const fs::path& root)
        {
            std::istringstream lines(root.empty() ? std::string{} : Tail(root.parent_path() / "Logs/Script/Papyrus.0.log"));
            unsigned errors{}, warnings{};
            std::map<std::string, int> frames;
            std::string line;
            enum class Pending { None, Error, Warning };
            auto pending = Pending::None;
            while (std::getline(lines, line)) {
                auto text = std::string_view(line);
                auto frameAt = text.find("].");
                if (frameAt == text.npos) frameAt = text.find(">.");
                const bool frame = frameAt != text.npos && text.find('(', frameAt) != text.npos;
                if (!frame && !text.contains("stack:")) {
                    pending = (text.contains("error:") || text.contains("Error:")) ? Pending::Error :
                        (text.contains("warning:") || text.contains("Warning:")) ? Pending::Warning : Pending::None;
                }
                if (pending == Pending::None && !frame) continue;
                if (frame) text.remove_prefix(frameAt + 2);
                std::string label;
                for (auto prefix : {"MME", "mme", "MilkQUEST", "milkquest", "MilkECON", "milkecon"}) {
                    const auto pos = text.find(prefix);
                    if (pos == text.npos || (pos && std::isalnum(static_cast<unsigned char>(text[pos - 1])))) continue;
                    auto script = text.substr(pos);
                    if (script.starts_with("mmeregressiontests.") || script.starts_with("mmenativetests.")) label = "Regression";
                    else if (script.starts_with("MMEAlertsController.") || script.starts_with("mmealertscontroller."))
                        label = "Controller";
                    else if (script.starts_with("MMESpray") || script.starts_with("mmespray")) label = "Milk Magic";
                    else if (script.starts_with("MMEPatron") || script.starts_with("mmepatron")) label = "Patron";
                    else if (script.starts_with("Milk") || script.starts_with("milk")) label = "Milk Economy";
                    else label = "MME";
                    break;
                }
                if (label.empty()) continue;
                if (frame) ++frames[label];
                errors += pending == Pending::Error;
                warnings += pending == Pending::Warning;
                pending = Pending::None;
            }
            return {{"available", !lines.view().empty()}, {"mmeErrorLines", errors}, {"mmeWarnings", warnings},
                    {"loggedStackFrames", frames}};
        }

        Json LastLog(const fs::path& path)
        {
            std::istringstream lines(Tail(path));
            std::string line;
            std::map<std::string, int> counts;
            while (std::getline(lines, line)) {
                if (line.empty() || line.front() != '[') continue;
                const auto native = line.find("[Native] ");
                const auto script = line.find("[Papyrus] ");
                if (native == line.npos && script == line.npos) continue;
                const bool isScript = script < native;
                const auto payload = std::string_view(line).substr(isScript ? script + 10 : native + 9);
                ++counts[std::string(Category(payload, isScript ? Origin::Papyrus : Origin::Native))];
            }
            return counts;
        }
    }

    void Initialize(const std::filesystem::path& skse, std::string runtime)
    {
        auto& s = State();
        std::scoped_lock lock(s.mutex);
        s.directory = skse;
        s.runtime = std::move(runtime);
    }

    void SetEnabled(bool active)
    {
        auto& s = State();
        std::scoped_lock lock(s.mutex);
        if (enabled.exchange(active) == active) return;
        if (active) {
            s.writeFailed = false;
            s.output.clear();
        } else if (s.output.is_open()) {
            s.output.close();
            if (!s.output) s.writeFailed = true;
        }
    }

    void BeginSession(std::int32_t session)
    {
        auto& s = State();
        std::scoped_lock lock(s.mutex);
        s.Flush();
        if (s.startup) {
            s.startupAlerts = std::move(s.metrics.alerts);
            s.startup = false;
        }
        s.session = session;
        s.metrics = {};
        s.regression = nullptr;
        s.duplicates.clear();
    }

    void Write(Origin source, std::string_view message, int severity, bool alarm)
    {
        if (!alarm && !Enabled()) return;
        auto& s = State();
        std::scoped_lock lock(s.mutex);
        const bool active = Enabled();
        if (!alarm && !active) return;
        const auto now = Clock::now();
        auto& m = s.metrics;
        message = message.substr(0, 2048);
        if (alarm) {
            const auto key = std::hash<std::string_view>{}(message);
            if (auto it = s.duplicates.find(key); it != s.duplicates.end() && now - it->second < 30s) {
                ++m.suppressed;
                return;
            }
            if (s.duplicates.size() >= 128) s.duplicates.erase(s.duplicates.begin());
            s.duplicates[key] = now;
            ++m.alarms;
        }
        const auto tag = Category(message, source);
        const auto ms = static_cast<std::uint64_t>(std::chrono::duration_cast<std::chrono::milliseconds>(now - s.start).count());
        const auto name = source == Origin::Native ? "Native" : "Papyrus";
        const auto level = severity >= 2 ? 'E' : (severity == 1 ? 'W' : 'I');
        const auto id = ++s.serial;
        const auto prefix = std::format("[{} +{}ms #{}] [{}] [{}] ", s.session, ms, id, level, name);
        auto safe = std::format("{}[{}] {}", prefix, tag, Operation(message));
        if (active) {
            if (source == Origin::Native) ++m.native;
            else ++m.scripts;
            m.warnings += severity == 1;
            m.Count(message, tag, ms);
            safe += m.Measure(message, tag);
            if (m.recent.size() == 256) m.recent.pop_front();
            m.recent.push_back(safe);
            std::string local(message);
            std::replace_if(local.begin(), local.end(), [](char c) { return c == '\r' || c == '\n'; }, ' ');
            const auto wall = std::chrono::floor<std::chrono::milliseconds>(std::chrono::system_clock::now());
            s.Append(std::format("[{:%FT%T}Z] {}{}\n", wall, prefix, local), now, alarm || severity > 0 || id == 1);
        }
        if (alarm || severity > 0) {
            if (m.alerts.size() == 32) m.alerts.pop_front();
            m.alerts.push_back(std::move(safe));
        }
    }

    void RecordRegression(std::string_view summary)
    {
        auto json = Json::parse(summary, nullptr, false);
        if (!json.is_object() || !json.contains("passed") || !json.contains("failed") ||
            !json.contains("nativePassed") || !json.contains("nativeFailed")) json = nullptr;
        auto& s = State();
        std::scoped_lock lock(s.mutex);
        s.regression = std::move(json);
    }

    std::string Stats()
    {
        auto& s = State();
        Json stats;
        fs::path root;
        {
            std::scoped_lock lock(s.mutex);
            stats = s.Snapshot();
            root = s.directory;
        }
        // Explicit requests only. Never scan the engine log on the gameplay path.
        const auto engine = Engine(root);
        stats["loggedStackFrames"] = engine.at("loggedStackFrames");
        stats["engineAvailable"] = engine.at("available");
        return stats.dump();
    }

    std::string Summary()
    {
        Json data;
        {
            auto& s = State();
            std::scoped_lock lock(s.mutex);
            data = s.Snapshot();
        }
        const auto& regression = data.at("lastRegression");
        std::string result = std::format("Native {} | Papyrus {} | Alarms {}\n", data["nativeLines"].dump(),
            data["papyrusLines"].dump(), data["alarms"].dump());
        if (regression.is_object()) {
            result += std::format("Tests {} passed, {} failed (native {} passed, {} failed)\n",
                regression.at("passed").dump(), regression.at("failed").dump(),
                regression.at("nativePassed").dump(), regression.at("nativeFailed").dump());
        } else result += "No completed tests this session.\n";
        if (data.at("startupAlerts") != 0) result += "Startup alerts " + data.at("startupAlerts").dump() + "\n";
        if (data.at("writeFailed") == true) result += "Log write failed.\n";
        for (const auto& [key, value] : data.at("performance").items()) {
            result += std::format("{}  {:.2f} ms avg / {:.2f} ms max\n", key,
                value.at("meanMs").get<double>(), value.at("peakMs").get<double>());
        }
        return result;
    }

    std::string Export()
    {
        std::scoped_lock exporting(reportMutex);
        fs::path temp;
        try {
            auto& s = State();
            fs::path root, previous;
            Json stats;
            std::string runtime;
            std::deque<std::string> recent, alerts, startup;
            {
                std::scoped_lock lock(s.mutex);
                s.Flush();
                startup = s.startupAlerts;
                root = s.directory;
                if (root.empty()) return {};
                previous = root / (s.opened ? previousName : logName);
                runtime = s.runtime;
                stats = s.Snapshot();
                recent = s.metrics.recent;
                alerts = s.metrics.alerts;
            }
            const auto engine = Engine(root);
            stats.erase("loggedStackFrames");
            const auto dir = root / "MME Extensions Diagnostics";
            fs::create_directories(dir);
            const auto report = dir / "MME-Bug-Report.log";
            temp = dir / "MME-Bug-Report.tmp";
            std::ofstream out;
            out.exceptions(std::ios::failbit | std::ios::badbit);
            out.open(temp, std::ios::trunc | std::ios::binary);
            out << "MME Extensions 2.1.0 | " << runtime
                << "\nInstallation (files present, activation may differ)\n" << Installation().dump(2)
                << "\nCurrent save session | timings in milliseconds\n" << stats.dump(2)
                << "\nStartup warnings and alarms (before first save load)\n";
            for (const auto& line : startup) out << line << '\n';
            out << "Current warnings and alarms (last 32)\n";
            for (const auto& line : alerts) out << line << '\n';
            out << "Timeline (last 256 recorded events, private text omitted)\n";
            if (!stats.at("loggingNow").get<bool>()) out << "Logging is off. Only earlier enabled periods may appear here.\n";
            for (const auto& line : recent) out << line << '\n';
            out << "\nSeparate engine sample | Papyrus.0.log, last 1 MiB, may include older activity\n"
                << engine.dump(2)
                << "\nPrevious recorded launch | last 1 MiB, excluded from current totals\n"
                << LastLog(previous).dump(2) << '\n';
            out.close();
            fs::rename(temp, report);
            const auto utf8 = report.u8string();
            return std::string(reinterpret_cast<const char*>(utf8.data()), utf8.size());
        } catch (const std::exception&) {
            std::error_code ignored;
            if (!temp.empty()) fs::remove(temp, ignored);
            Write(Origin::Native, "[MME Bug Report] export failed", 2, true);
            return {};
        }
    }
}
