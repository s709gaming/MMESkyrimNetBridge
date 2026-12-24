#include "../include/ToolBridge.h"

#include <algorithm>
#include <charconv>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <map>
#include <nlohmann/json.hpp>
#include <set>
#include <stdexcept>
#include <string_view>
#include <utility>

namespace MME::Tools {
namespace {
using Json = nlohmann::json;
using Text = std::string;
using View = std::string_view;
using Strings = std::vector<Text>;

// Only tools and inputs listed here can run. Keep the help in sync with mme_mcm.py.
struct Tool {
    View name, arguments, description;
    bool confirm = false;
};
constexpr Tool tools[] = {
    {"mme_mcm", "action=search page? search? offset? key? value? mode? items? slot? ticket? confirm?",
     "Browse categories with {}. Search by everyday words, then get a key for its value and limits. Set one value or preview and apply a group. Only set and apply require confirm=true. Check result with the ticket."},
    {"mme_armor_conversion", "actor action kind", "Add or remove one fitting on worn clothing. Use action add or remove and kind milk, living, parasite or dwemer. Unlock first. Other copies stay unchanged.", true},
    {"mme_armor_service", "actor action days?", "Use refit, unlock, remove or lock. Only lock takes days (0.1 to 30 game days). Remove takes off special armor. To detach a fitting use mme_armor_conversion.", true},
    {"mme_follower_status", "actor=all", "Read the roster and stamp, or check one NPC for movement ownership, protection and delays. Negative times mean no sample."},
    {"mme_follower", "action stamp actor?", "Copy the stamp from mme_follower_status. Use follow, wait, work, resume, trade, teleport, collect, dismiss or recheck. Collect takes all inventory gold. Omit actor for dismiss_all, collect_all (gold) or collect_all_milk (carried milk bottles from all NPC Maids, even far away).", true},
    {"mme_start_leak", "actor=player", "Request one visual leak for a nearby Milk Maid with milk and no collection gear. No milk spent. Check mme_leak_status for playback.", true},
    {"mme_leak_status", "actor=player", "Check one loaded actor for equipped leaks, DW overrides, pending requests and duplicate risks. Milk FX rendering is unknown."},
    {"mme_leak_trigger", "trigger value", "Set dw_player or dw_npc for this save, or fx_climax, fx_sexlab, fx_spank or fx_breastplay for all saves. Use on or off. Check mme_leak_status first. Before enabling DW, disable fx_climax and fx_sexlab.", true},
    {"mme_milk_craze", "market? actor=player", "Read demand, favored milk and daily updates left. Omit market for all ten. Bonus uses the selected market or the actor's location."},
    {"mme_set_milk_craze", "action market milk? days?", "Set a milk craze for 1-30 days (default 6), extend an active one up to 30, or clear. Use names from mme_milk_craze.", true},
    {"mme_milk_market", "", "Compare Sell All gold and demand across ten markets for the player's bottled milk. No sale or fees."},
    {"mme_milk_transaction", "action recipient?", "Use give with one nearby NPC recipient to gift one bottle, drink for the player, or sell_all after mme_milk_market. Confirm the sale in game. Check inventory before retrying.", true},
    {"mme_troubleshoot", "actor=player", "Start here for one character. Check milk, pain, soreness, movement, armor, traps and abilities."},
    {"mme_compare_actors", "actor other", "Compare two characters' milk, soreness and armor."},
    {"mme_preview_change", "actor field value", "Preview any mme_adjust_maid field, including growth=reset or registration=remove. Check limits and possible milk loss. Nothing changes."},
    {"mme_adjust_maid", "actor field value", "Run mme_preview_change first. Set one Maid's milk (units), percent (0-100), level, progress toward next level, lactacid, pain, soreness (1 recovered to 4), generation (dynamic production), base (capacity), scale (capacity per level) mode (Manual/Auto), breastBase, breastAdjust, growthPerMilk or growthPerLevel. Use growth=reset for defaults. registration=remove erases this Maid's progress.", true},
    {"mme_recover", "actor action", "Check mme_troubleshoot first. Use unlock for timed locks, armor for removal (check mme_armor_status after 3 seconds), trap for escape, exhaustion to stop the pose, relief to cancel pending relief, visuals for appearance or refresh for capacity too (may lose milk). For the player only, shout grants Milk Chorus, forget removes it but keeps words, reverse ends reverse leveling, penalties updates movement and weight.", true},
    {"mme_chest", "chest action", "Test save only. Use transform on a nearby closed chest or restore on the returned mimic ID. Check loot.", true},
    {"mme_settings_result", "ticket", "Recheck this ticket until done, even after a timeout."},
    {"mme_settings_preview", "mode items? slot=1", "Preview batch (key=value pairs), defaults or capture (keys or page), or preset (quiet/gentle/standard). Separate entries with commas. For restore or undo omit items. Check mme_settings_result."},
    {"mme_settings_apply", "mode items? slot=1", "Resend preview inputs. Shared settings affect other saves. Capture replaces slot 1-5, restore loads it, undo reverses the last group change. Check mme_settings_result.", true},
    {"mme_status", "include_features=false include_cooldowns=false", "Check MME, mastery, next slot and production. Cooldowns use real seconds."},
    {"mme_roster", "group=maids offset=0 include_summary=false", "Set include_summary=true for fullness, pain and Lactacid. Find IDs in maids, slaves or nearby (other Milk Maids within 2000 game units)."},
    {"mme_actor_status", "actor=player detail=overview recipient? request_id?", "Choose overview, progress, production (time to full), body (growth), milk_type, equipment (reserves), effects or inventory (optional drink recipient). For past actions send only actor and request_id."},
    {"mme_check_action", "actor action", "Check create_maid or self_milk for a nearby adult without starting."},
    {"mme_request_action", "actor action request_id", "Reuse actor, action and requestId from mme_check_action. Registration may prompt and change the save. Check mme_actor_status before retrying.", true},
    {"mme_scene_check", "source drinker", "Check breastfeeding and pose without starting. The Milk Maid (source) feeds the drinker."},
    {"mme_scene_start", "request_id", "Start with requestId from mme_scene_check. Accepted means queued. Follow milk transfer with mme_scene_status.", true},
    {"mme_scene_status", "request_id", "Check pose, progress and milk transfer. Completion cannot prove movement."},
    {"mme_scene_diagnostics", "request_id", "Check pose files or both characters' live animations. Matches cannot prove alignment."},
    {"mme_scene_cancel", "request_id", "Stop this scene without undoing milk transfer.", true},
    {"mme_list_settings", "page=quick search? offset=0", "Search all pages with quick or browse general, drinking, body, arousal, armor, effects, reactions, traps, prostitution, original or skyrimnet."},
    {"mme_get_setting", "key", "Check a setting's value, limits, choices and whether it can change."},
    {"mme_set_setting", "key value", "Send text without units. Save the game for Original settings and General's Production, Speed, Duration or Prices. Others can affect all saves.", true},
    {"mme_diagnostics", "", "Check MME without repairs. Logs only if enabled."},
    {"mme_regression", "", "Run checks only on a disposable save with Dev Quick Start already enabled.", true},
    {"mme_bug_report", "", "Replace the local report with the full Papyrus log. Review before sharing. Nothing is sent.", true},
    {"mme_trap_status", "", "Check the current mimic or worm trap and what prevents escape."},
    {"mme_armor_status", "actor=player vendor?", "Check chest armor, trap protection and lock days. Pass the vendor reference ID to see which fitting they can add or remove and why a wearer is missing. Use the same ID twice for self-fitting."},
    {"mme_event_stats", "", "Count recent MME events in the Papyrus log. For live scripts use SkyLink stack_report."}
};

Text lower(Text s) {
    for (char& c : s) if (c >= 'A' && c <= 'Z') c = static_cast<char>(c + ('a' - 'A'));
    return s;
}

Strings split(View s, char separator) {
    Strings result;
    for (;;) {
        const auto end = s.find(separator);
        result.emplace_back(s.substr(0, end));
        if (end == View::npos) return result;
        s.remove_prefix(end + 1);
    }
}

void require(bool ok, const char* message) {
    if (!ok) throw std::invalid_argument(message);
}

Text dump(const Json& value) {
    return value.dump(-1, ' ', false, Json::error_handler_t::replace);
}

template<class Number>
bool parse(View s, Number& value, int base = 10) {
    if (s.empty()) return false;
    const auto result = std::from_chars(s.data(), s.data() + s.size(), value, base);
    return result.ec == std::errc{} && result.ptr == s.data() + s.size();
}

Text reference(Text value) {
    value = lower(value);
    if (value == "player") return value;
    if (value.starts_with("0x")) value.erase(0, 2);
    std::uint32_t id{};
    require(value.size() == 8 && parse(value, id, 16) && id, "Use player or an eight-digit actor reference ID.");
    return std::to_string(static_cast<std::int32_t>(id));
}

Text hexID(View value) {
    std::int32_t id{};
    require(parse(value, id), "Invalid reference in game reply.");
    Text hex(8, '0');
    auto number = static_cast<std::uint32_t>(id);
    for (int i = 7; i >= 0; --i, number >>= 4) hex[i] = "0123456789ABCDEF"[number & 15];
    return hex;
}

bool actionName(View name) { return name == "self_milk" || name == "create_maid"; }

void checkTicket(const Text& ticket, bool scene) {
    const auto parts = split(lower(ticket), '.');
    const char* error = scene ? "Use requestId from mme_scene_check." : "Use requestId from mme_check_action.";
    require(parts.size() == (scene ? 6u : 4u) && parts[0].starts_with(scene ? 's' : 'r'), error);
    for (size_t i = 0; i < (scene ? 4u : 3u); ++i) {
        std::int32_t field{};
        require(parse(View(parts[i]).substr(i ? 0 : 1), field) && (i >= 2 || field >= 0), error);
    }
    if (scene) {
        require((parts[4] == "ostim" || parts[4] == "sexlab") &&
            (parts[5] == "original" || parts[5] == "shadowman" || parts[5] == "random"), error);
    } else require(actionName(parts[3]), error);
}

// The six older names stay callable but only the combined tool is advertised.
struct MenuAction { View action, route, help; };
constexpr MenuAction menuActions[] = {
    {"search","mme_list_settings","Optional search words, page and offset. Use next until -1."},
    {"get","mme_get_setting","Use the key from search. Check limits, availability and which saves change."},
    {"set","mme_set_setting","Send key and value as text without units. Close the menu first. Check verified."},
    {"preview","mme_settings_preview","Choose mode batch (items key=value,key=value), defaults or capture (keys or page), preset (quiet, gentle, standard), restore or undo. Slots 1-5 are text. Omit items for restore and undo."},
    {"apply","mme_settings_apply","Repeat the preview's mode, items and slot. Shared changes affect other saves."},
    {"result","mme_settings_result","Send the ticket from preview or apply. Wait while running. Do not resend a change."}
};
struct MenuRow { View page, key, label, tip, aliases; };
constexpr MenuRow menuRows[] = {
#include "../include/MCMReference.inc"
};

Json arguments(Text& name, View input) {
    require(!input.empty() && input.size() <= 2048, "Send one small JSON object. Use {} for no arguments.");
    std::set<Text> keys;
    auto args = Json::parse(input, [&keys](int depth, Json::parse_event_t event, Json& item) {
        require(depth <= 1, "Use a flat JSON object.");
        if (event == Json::parse_event_t::key)
            require(keys.insert(item.get<Text>()).second, "Duplicate argument.");
        return true;
    });
    require(args.is_object(), "Expected a JSON object.");
    const bool combined = name == "mme_mcm";
    if (combined) {
        require(!args.contains("action") || args["action"].is_string(), "Choose a menu action.");
        const auto action = lower(args.value("action","search"));
        for (auto& entry : menuActions) if (entry.action == action) name = entry.route;
        require(name != "mme_mcm", "Use search, get, set, preview, apply or result.");
        args.erase("action");
        keys.erase("action");
        if (name == "mme_list_settings" && !args.contains("page")) args["page"] = "all";
    }
    const auto it = std::find_if(std::begin(tools),std::end(tools),[&](const auto& t){ return name == t.name; });
    require(it != std::end(tools),"Unknown operation. Read GetToolCatalog first.");
    const auto& tool = *it;
    if (tool.confirm) {
        require(args.contains("confirm") && args["confirm"] == true, "Ask the player first, then send confirm=true.");
        args.erase("confirm");
    }
    for (const auto& spec : split(tool.arguments, ' ')) {
        if (spec.empty()) continue;
        const auto pos = spec.find_first_of("=?");
        const Text key = spec.substr(0, pos);
        keys.erase(key);
        if (!args.contains(key)) {
            if (pos == Text::npos) throw std::invalid_argument("Missing " + key + ". Check the action in the catalog.");
            if (spec[pos] == '?') continue;
            const Text fallback = spec.substr(pos + 1);
            if (fallback == "false") args[key] = false;
            else if (fallback == "0") args[key] = 0;
            else args[key] = fallback;
        }
        auto& v = args[key];
        if (key.starts_with("include_")) require(v.is_boolean(), "Send true or false.");
        else if (key == "days" && name == "mme_set_milk_craze")
            require(v.is_number_integer() && v >= 1 && v <= 30, "Use 1 to 30 whole days.");
        else if (key == "offset") require(v.is_number_integer() && v >= 0 && v <= 2147483647, "Use a nonnegative offset.");
        else {
            require(v.is_string(), "Send text values, including slider numbers.");
            const auto& s = v.get_ref<const Text&>();
            require((!s.empty() || key == "search") && s.size() <= (key == "items" ? 1024u : 128u) && s.find_first_of("|~") == Text::npos &&
                std::none_of(s.begin(), s.end(), [](unsigned char c) { return c < 32; }), "Invalid text argument.");
        }
    }
    if (tool.confirm) keys.erase("confirm");
    require(keys.empty(), "Unexpected argument for this action. Check the catalog.");
    if (combined && name == "mme_list_settings") name = "mme_mcm";
    return args;
}

// Browse the generated index locally. Only one clear match needs a live read.
Json browse(const Json& args) {
    const auto page = lower(args.at("page").get<Text>());
    const auto words = split(lower(args.value("search","")), ' ');
    const auto offset = args.at("offset").get<size_t>();
    Json pages = Json::object(), hits = Json::array();
    size_t count = 0;
    for (const auto& row : menuRows) {
        const auto section = Text(row.page);
        pages[section] = pages.value(section, 0) + 1;
        if (page != "all" && row.page != page) continue;
        const auto haystack = lower(Text(row.key) + " " + Text(row.label) + " " + Text(row.aliases));
        if (!std::all_of(words.begin(), words.end(), [&](const auto& word){ return haystack.find(word) != Text::npos; })) continue;
        if (count++ >= offset && hits.size() < 10)
            hits.push_back({{"key",row.key},{"name",row.label},{"description",row.tip}});
    }
    if (page == "all" && args.value("search","").empty())
        return {{"pages",pages},{"count",count},{"help","Choose a page or search words. Use get with the exact key."}};
    require(page == "all" || pages.contains(page), "Unknown page. Call mme_mcm with {} to list pages.");
    return {{"settings",hits},{"count",count},{"next",count > offset + hits.size() ? Json(offset + hits.size()) : Json(-1)}};
}

const Strings markets{"Khajiit Caravans","Dawnstar","Falkreath","Markarth","Orc Strongholds","Riften","Solitude","Whiterun","Windhelm","Solstheim"};
const Strings milkTypes{"None","Altmer","Argonian","Bosmer","Breton","Dunmer","Imperial","Khajiit","Nord","Orc","Redguard"};
const Strings bands{"Saturated","Low","Reduced","Normal","High"};

int marketId(const Strings& names, const Text& label, int start = 0) {
    const auto search = lower(label);
    for (int i = start; i < static_cast<int>(names.size()); ++i)
        if (search == lower(names[i]) || search == std::to_string(i)) return i;
    throw std::invalid_argument("Unknown market or milk type. Check mme_milk_craze.");
}

// Each menu call needs a key, an action and a value.
Strings plan(const Text& name, const Json& a) {
    Strings tasks;
    auto add = [&](Text key, Text op, Text value = "-") {
        tasks.insert(tasks.end(), {key, op, value});
    };
    const auto arg = [&](const char* key) { return a.at(key).get<Text>(); };
    if (name == "mme_mcm") {
        const auto found = browse(a);
        if (found.contains("settings") && found.at("count") == 1 && !found.at("settings").empty())
            add(found.at("settings")[0].at("key").get<Text>(), "describe");
        else add("-", "mcm_index");
    } else if (name == "mme_armor_conversion") {
        auto action = lower(arg("action")), kind = lower(arg("kind"));
        require(action == "add" || action == "remove", "Choose add or remove.");
        require(kind == "milk" || kind == "living" || kind == "parasite" || kind == "dwemer", "Choose milk, living, parasite or dwemer.");
        add(reference(arg("actor")), "convert_armor", action + ":" + kind);
    } else if (name == "mme_armor_service") {
        auto action = lower(arg("action"));
        require(action == "refit" || action == "unlock" || action == "lock" || action == "remove", "Choose refit, unlock, remove or lock.");
        require((action == "lock") == a.contains("days"), "Supply days only for lock.");
        if (action == "lock") {
            const auto days = arg("days");
            require(ValueAllowed(days, "range|0.1|30|0.1|days"), "Use 0.1 to 30 game days.");
            action += ":" + days;
        }
        add(reference(arg("actor")), "service_armor", action);
    } else if (name == "mme_follower_status") {
        add(arg("actor") == "all" ? "all" : reference(arg("actor")), "follower_status");
    } else if (name == "mme_follower") {
        const auto action = lower(arg("action"));
        require(action == "follow" || action == "wait" || action == "work" || action == "resume" || action == "dismiss" || action == "dismiss_all" || action == "trade" || action == "teleport" || action == "collect" || (action == "collect_all" || action == "collect_all_milk") || action == "recheck", "Unknown follower order.");
        require((action == "dismiss_all" || (action == "collect_all" || action == "collect_all_milk")) != a.contains("actor"), "Omit the actor for group orders only.");
        const auto who = a.contains("actor") ? reference(arg("actor")) : "all";
        require(who != "player", "Select a Milk Maid NPC.");
        add(who, "follower_" + action, arg("stamp"));
    } else if (name == "mme_start_leak") {
        add(reference(arg("actor")), "leak_start");
    } else if (name == "mme_leak_trigger") {
        const auto key=lower(arg("trigger")), value=lower(arg("value"));
        require(key=="dw_player" || key=="dw_npc" || key=="fx_climax" || key=="fx_sexlab" || key=="fx_spank" || key=="fx_breastplay", "Unknown scene trigger.");
        require(value=="on" || value=="off","Use on or off.");
        add(key,"leak_trigger",value);
    } else if (name == "mme_leak_status") add(reference(arg("actor")),"leak_status");
    else if (name == "mme_milk_craze") {
        const int market = a.contains("market") ? marketId(markets,arg("market")) : -1;
        add(reference(arg("actor")), "market_status", std::to_string(market));
    } else if (name == "mme_set_milk_craze") {
        const auto action = lower(arg("action"));
        require(action == "set" || action == "extend" || action == "clear", "Choose set, extend or clear.");
        require(a.contains("milk") == (action == "set"), "Supply milk only for set.");
        require(action == "set" || a.contains("days") == (action == "extend"), "Supply days for extend and omit them for clear.");
        const int kind = action == "set" ? marketId(milkTypes,arg("milk"),1) : 0;
        const int days = a.value("days",action == "set" ? 6 : 0);
        add(std::to_string(marketId(markets,arg("market"))), "market_change",
            action + "," + std::to_string(kind) + "," + std::to_string(days));
    }
    else if (name == "mme_milk_market") add("-", "milk_market");
    else if (name == "mme_milk_transaction") {
        auto action = lower(arg("action"));
        require(action == "sell_all" || action == "give" || action == "drink", "Choose sell_all, give or drink.");
        require((action == "give") == a.contains("recipient"), "Supply a recipient only for give.");
        add("player", "milk_transaction", action == "give" ? "give:" + reference(arg("recipient")) : action);
    } else if (name == "mme_troubleshoot" || name == "mme_compare_actors") {
        add(reference(arg("actor")), "inspect_support");
        if (name == "mme_compare_actors") add(reference(arg("other")), "inspect_support");
    } else if (name == "mme_preview_change" || name == "mme_adjust_maid") {
        auto field = lower(arg("field"));
        require(field.find(':') == Text::npos && arg("value").find(':') == Text::npos, "Choose one field.");
        add(reference(arg("actor")), name == "mme_adjust_maid" ? "adjust_maid" : "preview_maid", field + ":" + arg("value"));
    } else if (name == "mme_recover") {
        add(reference(arg("actor")), "recover_actor", lower(arg("action")));
    } else if (name == "mme_chest") {
        require(arg("action") == "transform" || arg("action") == "restore", "Use transform or restore.");
        require(lower(arg("chest")) != "player", "Use the chest reference.");
        add(reference(arg("chest")), "test_chest", arg("action"));
    } else if (name == "mme_settings_result") {
        const auto ticket = lower(arg("ticket"));
        require(ticket.size() <= 28 && ticket.starts_with('g') && ticket.find_first_not_of("g0123456789.-") == Text::npos,
                "Copy the ticket from settings preview or apply.");
        add(ticket, "group_result");
    } else if (name == "mme_settings_preview" || name == "mme_settings_apply") {
        const auto mode = lower(arg("mode"));
        const auto slot = arg("slot");
        require(slot.size() == 1 && slot[0] >= '1' && slot[0] <= '5', "Choose a slot from 1 to 5 as text.");
        const bool saved = mode == "restore" || mode == "undo";
        require(saved || mode == "capture" || mode == "batch" || mode == "preset" || mode == "defaults", "Unknown settings mode.");
        require(saved != a.contains("items"), "Supply items except for restore or undo.");
        const Text items = a.value("items", "-");
        require(!items.starts_with(',') && !items.ends_with(',') && items.find(",,") == Text::npos, "Empty setting.");
        add(mode, name == "mme_settings_apply" ? "apply_group" : "preview_group", slot + items);
    } else if (name == "mme_status") {
        add("-", "status");
        if (a.at("include_features").get<bool>()) add("-", "features");
        if (a.at("include_cooldowns").get<bool>()) add("-", "cooldowns");
    } else if (name == "mme_diagnostics") add("-", "check");
    else if (name == "mme_armor_status") {
        const auto vendor = a.contains("vendor") ? reference(arg("vendor")) : "-";
        require(vendor != "player", "Use the vendor's NPC reference ID.");
        add(reference(arg("actor")), "armor_status", vendor);
    }
    else if (name == "mme_trap_status") add("-", "trap_status");
    else if (name == "mme_event_stats") add("logging.papyrus", "get");
    else if (name == "mme_bug_report") add("-", "bug_report", "export");
    else if (name == "mme_regression") add("-", "regression");
    else if (name == "mme_roster") {
        auto group = lower(arg("group"));
        require(group == "maids" || group == "slaves" || group == "nearby", "Use maids, slaves or nearby.");
        add(group, a.at("include_summary").get<bool>() ? "roster_summary" : "roster", a.at("offset").dump());
    } else if (name == "mme_actor_status") {
        auto actor = reference(arg("actor"));
        auto detail = lower(arg("detail"));
        require(!a.contains("recipient") || detail == "inventory", "Recipient requires inventory.");
        if (a.contains("request_id")) {
            require(detail == "overview", "Check actions separately from actor details.");
            checkTicket(arg("request_id"), false);
            add(actor, "action_result", arg("request_id"));
        } else if (detail == "inventory") add(actor, detail, a.contains("recipient") ? reference(arg("recipient")) : actor);
        else {
            require(detail == "overview" || detail == "effects" || detail == "production" || detail == "body" || detail == "equipment" || detail == "milk_type" || detail == "progress", "Unknown actor detail.");
            add(actor, detail == "overview" ? "actor" : detail);
        }
    } else if (name == "mme_check_action" || name == "mme_request_action") {
        auto action = lower(arg("action"));
        auto actor = reference(arg("actor"));
        require(actionName(action), "Use self_milk or create_maid.");
        if (name == "mme_check_action") add(actor, "action_check", action);
        else {
            checkTicket(arg("request_id"), false);
            auto parts = split(lower(arg("request_id")), '.');
            require(parts[3] == action && parts[2] == (actor == "player" ? "20" : actor), "Use the checked actor and action.");
            add(actor, action, arg("request_id"));
        }
    } else if (name == "mme_scene_check") add(reference(arg("source")), "scene_check", reference(arg("drinker")));
    else if (name.starts_with("mme_scene_")) {
        checkTicket(arg("request_id"), true);
        add(arg("request_id"), name.substr(4));
    } else if (name == "mme_list_settings") {
        const auto page = lower(arg("page"));
        if (page == "quick") {
            for (auto field : {"feeding.animation", "logging.papyrus", "traps.chestChance"}) add(field, "describe");
        }
        for (auto section : {"general","drinking","body","arousal","armor","effects","reactions","traps","skyrimnet","prostitution","original"})
            if (page == section || (page == "quick" && !a.value("search", "").empty())) add(section, "page");
        require(!tasks.empty(), "Unknown page. Use quick or a page from mme_list_settings.");
    } else if (name == "mme_get_setting" || name == "mme_set_setting") {
        auto key = arg("key");
        require(key.size() <= 96 && key.find('.') != Text::npos && key.find_first_not_of(
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.") == Text::npos, "Use a listed setting key.");
        if (name == "mme_get_setting") add(key, "describe");
        else {
            auto value = arg("value");
            require(value.size() <= 64, "Setting value too long.");
            add(key, "set", value);
            add(key, "get");
        }
    }
    require(!tasks.empty(), "Unknown tool.");
    return tasks;
}


Json scalar(View value) {
    auto text = lower(Text(value));
    if (text == "false" || text == "true") return text == "true";
    int number{};
    if (parse(value, number)) return number;
    double decimal{};
    const auto end = value.data() + value.size();
    auto parsed = std::from_chars(value.data(), end, decimal);
    if (parsed.ec == std::errc{} && parsed.ptr == end && std::isfinite(decimal)) return decimal;
    return Text(value);
}

Json fields(const Text& reply, bool roster = false) {
    Json out = Json::object();
    if (roster) out["actors"] = Json::array();
    for (const auto& part : split(reply, '|')) {
        auto pos = part.find('=');
        require(pos != Text::npos, "Incomplete game reply.");
        auto key = part.substr(0, pos);
        auto value = part.substr(pos + 1);
        if (roster && key == "stats") {
            const auto stats = split(value, ',');
            require(!out["actors"].empty() && stats.size() == 4, "Incomplete Maid summary.");
            auto& actor = out["actors"].back();
            size_t i = 0;
            for (auto label : {"milk","capacity","pain","lactacid"}) {
                const auto& v = stats[i++];
                actor[label] = v == "-1.000000" || v == "-1" ? Json(nullptr) : scalar(v);
            }
        } else if (roster && key != "count" && key != "next")
            out["actors"].push_back({{"id",hexID(key)},{"name",value}});
        else if (key == "id" || key == "trapId" || key == "sourceId" || key == "drinkerId" ||
                 key == "chestArmorId" || key == "lockedArmorId" || key == "itemId" || key == "recipientId")
            out[key] = hexID(value);
        else if (key == "vendorFitting" || key == "vendorAction") out[key] = lower(value);
        else if (key == "cached") out[key] = Json::parse(value);
        else if (key == "available" || key == "missingFiles")
            out[key] = value.empty() ? Strings{} : split(value, ',');
        else if (key == "name" || key == "itemName" || key == "lockedArmor" || key == "chestArmor" || key == "animationOwner")
            out[key] = value;
        else {
            out[key] = scalar(value);
            if (out[key] == -1 && (key == "milk" || key == "capacity" || key == "level" || key == "generation" ||
                key == "lactacid" || key == "pain" || key == "milkBefore" || key == "milkNow")) out[key] = nullptr;
        }
    }
    return out;
}

Json setting(const Text& key, const Text& description) {
    const auto row = split(description, '|');
    require(row.size() >= 5, "Incomplete setting. Read it again after the menu loads.");
    const auto kind = lower(row[0]);
    auto rule = lower(row[4]);
    Json result{{"key",key},{"type",kind},{"current",row[1]},{"default",row[2]},{"description",row[3]},
                {"scope",(kind == "original" || lower(key) == "general.followercontrols" || lower(key) == "general.essentialfollowers" || lower(key) == "general.followdistance") ? "current save" : "shared across saves"}};
    for (const auto& entry : menuRows) if (lower(Text(entry.key)) == lower(key)) {
        result["name"] = entry.label;
        result["description"] = entry.tip;
        break;
    }
    const bool blocked = rule == "read_only" || rule.starts_with("needs_") || rule == "not_ready";
    result["writable"] = !blocked;
    if (blocked) result["reason"] = rule;
    else if (rule == "range") {
        require(row.size() == 9, "Invalid slider limits.");
        result["minimum"] = scalar(row[5]);
        result["maximum"] = scalar(row[6]);
        result["step"] = scalar(row[7]);
        result["unit"] = row[8];
    } else result["choices"] = Strings(row.begin() + 4, row.end());
    return result;
}

Json listSettings(const Json& args, const Strings& tasks, const Strings& replies) {
    const auto words = split(lower(args.value("search", "")), ' ');
    const auto offset = args.at("offset").get<size_t>();
    size_t matched = 0;
    Json rows = Json::array();
    auto add = [&](const Text& key, const Text& label, const Text& type) {
        const auto haystack = lower(key + " " + label);
        for (const auto& word : words) if (haystack.find(word) == Text::npos) return;
        if (matched++ >= offset && rows.size() < 10)
            rows.push_back({{"key",key},{"description",label},{"type",type}});
    };
    for (size_t i = 0; i < replies.size(); ++i) {
        const auto& page = tasks[3*i];
        if (tasks[3*i+1] == "describe") {
            const auto parts = split(replies[i], '|');
            require(parts.size() >= 5, "Incomplete quick setting.");
            add(page,parts[3],parts[0]);
        } else {
            for (const auto& line : split(replies[i], '|')) {
                const auto parts = split(line, '~');
                require(parts.size() == 4, "Incomplete MCM page.");
                add(page + "." + parts[0], parts[3], parts[1]);
            }
        }
    }
    return {{"settings",rows},{"count",matched},{"next",matched > offset + rows.size() ? Json(offset + rows.size()) : Json(-1)},
            {"pages","quick general drinking body arousal armor effects reactions traps skyrimnet prostitution original"}};
}

using Counts = std::map<Text,int>;
Json top(const Counts& counts, size_t limit) {
    std::vector<std::pair<Text,int>> sorted(counts.begin(), counts.end());
    std::stable_sort(sorted.begin(), sorted.end(), [](const auto& a, const auto& b){ return a.second > b.second; });
    Json result = Json::object();
    for (size_t i = 0; i < std::min(limit, sorted.size()); ++i) result[sorted[i].first] = sorted[i].second;
    return result;
}

// Only the game's own log is read. Return counts, never raw lines or character names.
Json events(const std::filesystem::path& path, bool logging) {
    Json report{{"source","Papyrus.0.log"},{"loggingNow",logging},{"scope","Recorded lines, not live stacks"}};
    std::ifstream stream(path, std::ios::binary | std::ios::ate);
    if (!stream || stream.tellg() < 0) {
        report["status"] = std::filesystem::exists(path) ? "unreadable" : "missing";
        return report;
    }
    constexpr std::streamoff cap = 1024 * 1024;
    const std::streamoff length = stream.tellg();
    const auto size = std::min(cap + 1, length);
    stream.seekg(length - size);
    Text buffer(static_cast<size_t>(size), '\0');
    stream.read(buffer.data(), size);
    buffer.resize(static_cast<size_t>(stream.gcount()));
    View window(buffer);
    if (length > cap) {
        const auto newline = window.find('\n');
        window.remove_prefix(newline == View::npos ? window.size() : newline + 1);
    }
    report["truncated"] = length > cap;
    std::error_code ec;
    const auto modified = std::filesystem::last_write_time(path, ec);
    if (!ec) report["logAgeSeconds"] = std::chrono::duration_cast<std::chrono::seconds>(
        std::filesystem::file_time_type::clock::now() - modified).count();
    Counts tags, frames, failures;
    int entries = 0, releases = 0, detections = 0, peak = 0, burst = 0, lines = 0;
    View second;
    while (!window.empty()) {
        auto end = window.find('\n');
        auto line = window.substr(0,end);
        window.remove_prefix(end == View::npos ? window.size() : end + 1);
        if (line.ends_with('\r')) line.remove_suffix(1);
        const auto frame = line.find("].");
        if (frame < 205 && line.find_first_not_of(" \t") < frame) {
            auto method = line.substr(frame+2, 145);
            const auto stop = method.find('(');
            if (stop != View::npos && method.substr(0,stop).find_first_not_of("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.") == View::npos) {
                auto key = lower(Text(method.substr(0,stop)));
                if (key.starts_with("mme") && key.find('.') != Text::npos) ++frames[key];
            }
        }
        const auto pos = line.find("] [MME");
        if (pos > 41 || !line.starts_with('[')) continue;
        const auto last = line.find("] ", pos+3);
        if (last > pos+66) continue;
        const auto tag = line.substr(pos+3, last-pos-3);
        const auto detail = line.substr(last+2);
        if (tag.find_first_not_of("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_. -") != View::npos) continue;
        ++tags[Text(tag)];
        ++lines;
        if (tag == "MME Extensions Armor" && detail.starts_with("detected |")) {
            const auto stamp = line.substr(1,pos-1);
            if (second != stamp) { second = stamp; burst = 0; }
            peak = std::max(peak, ++burst);
            ++detections;
        } else if (tag == "MME Dungeon Trap") {
            if (detail.find(" | entry accepted |") != View::npos) ++entries;
            if (detail.find(" | cleanup |") != View::npos && lower(Text(detail)).find("confirmed release=true") != Text::npos) ++releases;
            const auto failed = detail.find(" | failure=");
            if (failed != View::npos) {
                auto reason = detail.substr(failed+11,80);
                ++failures[Text(reason.substr(0,reason.find(" |")))];
            }
        }
    }
    report["status"] = lines || !frames.empty() ? "sampled" : "no_mme_lines";
    report["mmeLines"] = lines;
    report["busiestTags"] = top(tags,8);
    report["loggedStackFrames"] = top(frames,8);
    report["armorDetections"] = detections;
    report["peakArmorDetectionsInOneSecond"] = peak;
    report["trapEntries"] = entries;
    report["confirmedReleases"] = releases;
    report["trapFailures"] = top(failures,5);
    report["phaseTimeouts"] = failures["animation phase timeout"];
    if (!logging || !lines) report["hint"] = "Enable Papyrus logging in Skyrim and MME before reproducing.";
    return report;
}


Json formatReply(const Text& name, const Json& args, const Strings& tasks, const Strings& replies, const std::filesystem::path& log) {
    require(replies.size() * 3 == tasks.size() && !replies.empty(), "No complete reply. Check the game before retrying.");
    const Text& first = replies.front();
    if (name == "mme_mcm") {
        auto found = browse(args);
        if (tasks[1] == "describe") {
            if (lower(first) == "not_ready") found["settings"][0]["reason"] = "Load a save with MME running.";
            else found["settings"][0] = setting(tasks[0],first);
        }
        return found;
    }
    for (const auto& reply : replies) {
        require(!reply.empty(), "Empty game reply. Check the game before retrying.");
        const Text code = lower(reply);
        if (name != "mme_bug_report" && (code.starts_with("needs_") || code == "not_ready" || code == "invalid" ||
            code == "unknown_operation" || code == "unknown_key" || code == "save_failed" || code == "read_only" ||
            code == "roster_unavailable")) return {{"error",code}};
    }
    if (name == "mme_event_stats") {
        require(lower(first) == "on" || lower(first) == "off", "Unknown logging state.");
        return events(log,lower(first) == "on");
    }
    if (name == "mme_bug_report") {
        if (first.starts_with("path=") && first.size() > 5) return {{"saved",true},{"path",first.substr(5)}};
        return {{"saved",false},{"error",first == "missing" ? "No Papyrus log. Enable Skyrim logging first." : "Export unconfirmed. Check the SKSE log."}};
    }
    if (name == "mme_compare_actors") return {{"actor",fields(first)},{"other",fields(replies[1])}};
    if (name == "mme_list_settings") return listSettings(args,tasks,replies);
    if (name == "mme_get_setting") return setting(tasks[0],first);
    if (name == "mme_set_setting") {
        const bool verified = SameValue(first,replies[1]) && SameValue(first,tasks[2]);
        return {{"key",tasks[0]},{"current",replies[1]},{"verified",verified}};
    }
    if (name == "mme_regression" && !first.starts_with("stage=")) {
        const auto parts = split(first,' ');
        int passed{}, failed{};
        require(parts.size() == 6 && lower(parts[0]) == "regression" && lower(parts[1]) == "tests:" &&
            lower(parts[3]) == "passed," && lower(parts[5]) == "failed." && parse(parts[2],passed) && parse(parts[4],failed)
            && passed >= 0 && failed >= 0 && passed < 1000000 && failed < 1000000 && passed + failed > 0, "Unconfirmed regression result.");
        return {{"stage",failed ? "failed" : "passed"},{"passed",passed},{"failed",failed},{"total",passed+failed}};
    }
    if (name == "mme_milk_craze" || name == "mme_set_milk_craze") {
        if (first == "invalid_actor" || first == "busy") return {{"error",first}};
        auto out = fields(first);
        const auto index = args.contains("market") ? marketId(markets,args.at("market").get<Text>()) : -1;
        auto rows = Json::array();
        for (int i = 0; i < 10; ++i) {
            if (index != -1 && i != index) continue;
            const auto key = "m" + std::to_string(i);
            const int code = out.at(key).get<int>();
            const int kind = code % 1000 / 10;
            require(code >= 0 && code <= 30104 && code % 10 <= 4 && kind <= 10 && (kind == 0) == (code < 1000), "Invalid market data.");
            rows.push_back({{"id",i},{"market",markets[i]},{"demand",bands[code%10]},
                {"milk",milkTypes[kind]},{"days",code/1000}});
            out.erase(key);
        }
        out["markets"] = rows;
        out["milkTypes"] = Json(milkTypes);
        out["milkTypes"].erase(Json::size_type{0});
        if (name == "mme_set_milk_craze") out["stage"] = "updated";
        return out;
    }
    Json out = fields(first,name == "mme_roster");
    if (name == "mme_follower" || name == "mme_follower_status") {
        const auto stage = lower(out.value("stage", ""));
        require(!stage.empty(), "Missing follower result.");
        out["stage"] = stage;
        if (stage == "stale") out["hint"] = "Read mme_follower_status again and use the new stamp.";
        if (stage == "disabled") out["hint"] = "Enable Follower Controls or use dismiss_all.";
        if (stage == "unavailable") out["hint"] = "Check that Milk Maid Followers is installed and ready.";
        if (stage == "busy") out["hint"] = "The roster is changing. Read it again.";
        if (stage == "external") out["hint"] = "Use the framework that controls her movement.";
        if (stage == "queued") out["hint"] = "Recheck requested. Read the NPC's status again.";
        for (auto key : {"lastOrder", "assignment", "blocked", "movementOwner", "pause"}) {
            if (out.contains(key)) out[key] = lower(out[key].get<Text>());
        }
        // Papyrus returns signed form IDs, including negative light-plugin IDs.
        for (auto key : {"lastOrderActor", "expected", "observed", "anchor"}) {
            if (out.contains(key)) out[key] = hexID(out[key].dump());
        }
        for (int i = 1; i <= 19; ++i) {
            const auto assignment = "assignment" + std::to_string(i);
            if (out.contains(assignment)) out[assignment] = lower(out[assignment].get<Text>());
            const auto key = "slot" + std::to_string(i);
            if (out.contains(key)) out[key] = hexID(out[key].is_string() ? out[key].get<Text>() : out[key].dump());
        }
    }
    if (name == "mme_status" || name == "mme_diagnostics") {
        for (size_t i = 1; i < replies.size(); ++i) out[tasks[3*i+1]] = fields(replies[i]);
        Strings checks;
        if (out.value("quest","") != "found") checks.emplace_back("Original MME quest unavailable.");
        else {
            for (auto key : {"running","maidRoster","slaveRoster","milkingSpell"})
                if (!out.value(key,false)) checks.push_back(Text(key) + " unavailable.");
        }
        if (out.contains("poll") && out["poll"] <= 0) checks.emplace_back("Milk updates are inactive.");
        if (out.value("suspended",false)) checks.emplace_back("Another mod requested a pause.");
        const auto backend = lower(out.value("backend",""));
        if (backend.find("ostim") != Text::npos && !out.value("ostimPlugin",false)) checks.emplace_back("OStim plugin missing.");
        if (backend.find("sexlab") != Text::npos && !out.value("sexlabPlugin",false)) checks.emplace_back("SexLab plugin missing.");
        if (!out.value("menu",false)) checks.emplace_back("MME menu unavailable.");
        if (!out.value("enabled",false)) checks.emplace_back("MME Extensions disabled.");
        out["checks"] = checks;
    }
    if (tasks[1] == "actor") {
        Strings clues;
        const auto state = lower(out.value("state",""));
        if (state == "both") clues.emplace_back("Actor appears in both rosters.");
        if (state == "markers_only") clues.emplace_back("MME markers remain without a roster entry.");
        if (state == "maid" || state == "slave") {
            for (const auto& [field, sample] : {std::pair{"milk","current"}, std::pair{"capacity","maximum"}}) {
                if (!out.contains(field) || !out[field].is_number()) clues.push_back(Text(field) + " unavailable.");
                else if (out.contains("cached") && out["cached"].value("valid",false) && out["cached"].contains(sample) &&
                    out["cached"][sample].is_number() &&
                    std::abs(out[field].get<double>() - out["cached"][sample].get<double>()) > 0.001)
                    clues.push_back(Text(field) + " differs from the last fullness sample.");
            }
        }
        if (out.value("armorLocked",false) && !out.contains("lockedArmorId")) clues.emplace_back("The timed lock has no matching item.");
        if (out.contains("loaded") && out["loaded"] == false) clues.emplace_back("Worn armor unavailable while unloaded.");
        if (out.contains("percent") && out["percent"] >= 100) clues.emplace_back("At or above capacity.");
        if (out.contains("productionPercent") && out["productionPercent"] <= 0) clues.emplace_back("Production multiplier is zero or below.");
        if (out.contains("cached") && !out["cached"].value("valid",false)) clues.emplace_back("Fullness sample unavailable. Use stored amounts.");
        out["clues"] = clues;
    }
    if (name.starts_with("mme_scene_") || name == "mme_check_action" || name == "mme_request_action" || tasks[1] == "action_result") {
        const auto stage = lower(out.value("stage",""));
        require(!stage.empty(), "Missing request stage.");
        const auto ticket = out.value("requestId","");
        if (args.contains("request_id") && !ticket.empty())
            require(lower(ticket) == lower(args.at("request_id").get<Text>()), "Reply belongs to a different request.");
        if (stage == "ready" || stage == "accepted" || stage == "started" || stage == "completed" || stage == "aborted")
            require(!ticket.empty(), "No matching request ID.");
        if (name.starts_with("mme_scene_")) {
            const bool observed = stage == "started" && lower(out.value("sourceNode","")) == "matched" &&
                                  lower(out.value("drinkerNode","")) == "matched";
            out["playback"] = observed ? "both_clips_observed" : "unverified";
            Strings warnings;
            if (stage == "accepted" && out.contains("waitingSeconds") && out["waitingSeconds"] >= 5)
                warnings.emplace_back("Still waiting for startup. Check menus and blocked paths.");
            if (stage == "aborted" && !out.value("cancelRequested",false)) warnings.emplace_back("Scene ended unexpectedly. Check reason.");
            if (lower(out.value("assets","")) == "missing") warnings.emplace_back("Required animation files are missing.");
            if (stage == "started" && out.contains("sourceNode") && !observed)
                warnings.emplace_back("Both clips have not been confirmed. Check again after the transition.");
            const auto pose = lower(out.value("animation",""));
            const auto preference = lower(out.value("preference",""));
            if (!pose.empty() && !preference.empty() && preference != "random" && pose != preference)
                warnings.emplace_back("Selected pose differs from the requested pose.");
            if (!warnings.empty()) out["warnings"] = warnings;
            if (out.contains("milkBefore") && out["milkBefore"].is_number() && out.contains("milkNow") && out["milkNow"].is_number())
                out["sourceMilkChange"] = out["milkNow"].get<double>() - out["milkBefore"].get<double>();
        }
    }
    return out;
}

}  // namespace

// Reject invalid numbers before the game can turn them into zero.
bool SameValue(View left, View right) {
    if (lower(Text(left)) == lower(Text(right))) return true;
    const auto a = scalar(left), b = scalar(right);
    return a.is_number() && b.is_number() && std::abs(a.get<double>()-b.get<double>()) < 0.0001;
}

bool ValueAllowed(View value, View choices) {
    if (value.empty() || value.size() > 64 || choices.empty() || choices.size() > 512) return false;
    auto parts = split(choices, '|');
    if (parts.empty()) return false;
    if (lower(parts[0]) != "range") {
        if (parts[0] == "read_only" || parts[0].starts_with("needs_") || parts[0] == "not_ready") return false;
        return std::any_of(parts.begin(), parts.end(), [&](auto& part) { return lower(part) == lower(Text(value)); });
    }
    if (parts.size() != 5 || value.size() > 16 || value.find_first_not_of("-.0123456789") != View::npos) return false;
    auto decimal = [](View s, double& number) {
        const auto r = std::from_chars(s.data(), s.data()+s.size(), number, std::chars_format::fixed);
        return r.ec == std::errc{} && r.ptr == s.data()+s.size() && std::isfinite(number);
    };
    double n{}, lo{}, hi{}, step{};
    if (!decimal(value,n) || !decimal(parts[1],lo) || !decimal(parts[2],hi) || !decimal(parts[3],step) ||
        step <= 0 || n < lo || n > hi) return false;
    const auto ticks = (n-lo)/step;
    return std::abs(ticks-std::round(ticks)) < 0.00001;
}

Text Catalog() {
    Json rows = Json::array();
    for (const auto& tool : tools) {
        if (std::any_of(std::begin(menuActions),std::end(menuActions),[&](const auto& a){ return a.route == tool.name; })) continue;
        Json item{{"name",tool.name},{"arguments",tool.arguments},{"confirm",tool.confirm},{"description",tool.description}};
        if (tool.name == "mme_mcm") {
            for (auto& a : menuActions)
                item["actions"][Text(a.action)] = {{"help",a.help},{"confirm",a.action == "set" || a.action == "apply"}};
        }
        rows.push_back(item);
    }
    return dump({{"api",37},{"tools",rows},
        {"use","Load a save. Start with mme_troubleshoot for one character. Use player or an eight-digit hex reference ID from mme_roster. "
                 "SkyLink calls MMEExtensionsAPI.RunTool(name, JSON text). SkyrimNet calls MMESetting(ticket, name, run_tool, JSON text) and reads the matching MMESettingReply. "
                 "Use {} for no inputs. ? means optional, = gives the default. Send text except offset (number), include flags and confirm (true/false). "
                 "Pass requestId as request_id. Use next as offset until -1."},
        {"notifications","MME shows action results in game unless MCP Notifications is off. Do not repeat them. Verify delayed results. Keep extra messages under 90 characters and use plain language."},
        {"safety","Send confirm=true only for requested operations or menu actions marked confirm. After timeouts, check before retrying."},
        {"example",R"(RunTool("mme_troubleshoot", "{\"actor\":\"player\"}"))"}});
}

Strings Plan(Text name, View raw) {
    try {
        name = lower(name);
        auto args = arguments(name,raw);
        return plan(name,args);
    } catch (const std::invalid_argument& e) {
        Json failure{{"error",e.what()}};
        if (name == "mme_set_setting" || name == "mme_settings_apply") failure["rejected"] = name;
        return {dump(failure)};
    } catch (...) {
        return {R"({"error":"Invalid arguments. Send one flat JSON object."})"};
    }
}

Text Finish(Text name, View raw, const Strings& replies, const std::filesystem::path& log) {
    try {
        name = lower(name);
        auto args = arguments(name,raw);
        return dump(formatReply(name,args,plan(name,args),replies,log));
    } catch (const std::invalid_argument& e) {
        return dump({{"error",e.what()}});
    } catch (...) {
        return R"({"error":"Cannot verify the reply. Check the game before retrying."})";
    }
}
}  // namespace MME::Tools
