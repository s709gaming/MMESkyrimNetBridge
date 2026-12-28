#include "../include/ToolBridge.h"
#include "../include/Diagnostics.h"
#include "../include/NativeRegressionChecks.h"
#include "../include/MilkFXTriggers.h"
#include <nlohmann/json.hpp>
#ifdef NDEBUG
#error The tool bridge checks require assertions.
#endif
#include <cassert>
#include <fstream>
#include <iostream>
#include <set>

using namespace MME::Tools;
using Json = nlohmann::json;
using Strings = std::vector<std::string>;
std::set<std::string> exercised;

Json run(std::string name, const Json& args, Strings replies, const std::string& operation) {
    auto plan = Plan(name, args.dump());
    if (plan.size() != replies.size()*3) std::cerr << name << ": " << plan.at(0) << '\n';
    assert(plan.size() == replies.size()*3 && plan[1] == operation);
    auto result = Json::parse(Finish(name,args.dump(),replies));
    if (result.contains("error")) std::cerr << name << ": " << result << '\n';
    assert(!result.contains("error"));
    exercised.insert(name);
    return result;
}

void reject(std::string name, std::string args) {
    auto tasks = Plan(name,args);
    assert(tasks.size() == 1 && Json::parse(tasks.front()).contains("error"));
}

void checkDiagnosticSnapshot() {
    namespace fs = std::filesystem;
    using namespace MME::Diagnostics;
    using MME::NativeRegression::bindingCount;
    constexpr int native = MME::NativeRegression::expected + bindingCount;
    const auto folder = fs::current_path() / ("bridge-" + std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
    assert(fs::create_directory(folder));
    Initialize(folder, "test");
    BeginSession(1);
    auto read = [] { return run("mme_event_stats", Json::object(), {Stats()}, "event_stats"); };
    Write(Origin::Papyrus,"[Milk Show] disabled");
    auto off = read();
    assert(!off["engineAvailable"] && off["startupAlerts"] == 0);
    assert(!off["writeFailed"] && !off["loggingNow"] && off["lastRegression"].is_null() && off["mmeLines"] == 0);
    assert(off.contains("hint") && fs::is_empty(folder));

    SetEnabled(true);
    Write(Origin::Native,"Player Milk Bar sent=true queueMs=1.25");
    Write(Origin::Papyrus,"[Milk Spray] hit actor=Private");
    Write(Origin::Papyrus,"[MME Dungeon Trap] test | failure=animation phase timeout | actor=Private");
    Write(Origin::Papyrus,"[MME Dungeon Trap] test | cleanup | confirmed release=TRUE");
    Write(Origin::Papyrus,"[MME Extensions Armor] detected | actor=Private");
    auto stats = read();
    assert(stats["phaseTimeouts"]==1 && stats["confirmedReleases"]==1 && stats["peakArmorDetectionsInOneSecond"]==1);
    assert(stats["nativeLines"]==1 && stats["papyrusLines"]==4 && stats["performance"]["meterQueue"]["meanMs"]==1.25);
    assert(stats["busiestTags"]["Milk Spray"]==1 && stats["mmeLines"]==5 && !stats.contains("hint"));
    assert(!stats.dump().contains("Private") && !stats["writeFailed"]);
    SetEnabled(false);

    // Two failures, one in the live bindings and one in a Papyrus suite.
    MME::NativeRegression::Session tests;
    const auto id = tests.Begin();
    assert(tests.Run(id).at(3) == 0);
    const auto result = tests.Finish(id, native + 3, 2, 1 | (1 << bindingCount));
    assert(result.at("failures").size()==2 && result.at("nativeFailed")==1);
    RecordRegression(result.dump());
    Write(Origin::Native,"[Milk Jet] disabled");
    auto done = read();
    assert(done["lastRegression"] == result && done["mmeLines"] == 5 && !done["loggingNow"]);
    BeginSession(2);
    assert(read()["lastRegression"].is_null());
    fs::remove(folder / "MMEExtensions.log");
    fs::remove(folder);

    for (auto bad : {"On","{}","not-json"})
        assert(Json::parse(Finish("mme_event_stats","{}",{bad})).contains("error"));
    stats["busiestTags"]["Milk Spray"] = "Private";
    const auto badStats = Json::parse(Finish("mme_event_stats","{}",{stats.dump()}));
    assert(badStats.contains("error") && !badStats.dump().contains("Private"));
}

int main() {
    auto catalog = Json::parse(Catalog());
    const auto notices = catalog.at("notifications").get<std::string>();
    assert(notices.find("Do not repeat") != std::string::npos && notices.find("90 characters") != std::string::npos);
    std::set<std::string> names;
    for (auto& t : catalog["tools"]) {
        const auto name = t["name"].get<std::string>();
        assert(names.insert(name).second);
        const auto help = t["description"].get<std::string>();
        assert(!help.empty());
        auto has = [&](const char* word) { return help.find(word) != std::string::npos; };
        if (name == "mme_adjust_maid") {
            assert(has("percent") && has("1 recovered") && has("mme_preview_change"));
        } else if (name == "mme_recover") {
            assert(has("unlock") && has("armor") && has("lose milk"));
        } else if (name == "mme_settings_preview") {
            assert(has("key=value") && has("mme_settings_result"));
        } else if (name == "mme_regression") {
            assert(has("disposable") && has("Dev Quick Start"));
        }
        if (t["confirm"] == true) reject(name,"{}");
    }
    auto market = run("mme_milk_craze", {{"market","Whiterun"}}, {"stage=checked|m7=6084"}, "market_status");
    assert(market["markets"][0]["milk"] == "Nord" && market["markets"][0]["demand"] == "High");
    auto marketChange = run("mme_set_milk_craze", {{"market","Markarth"},{"action","set"},{"milk","Orc"},{"days",4},{"confirm",true}},
        {"stage=checked|m3=4093"}, "market_change");
    assert(marketChange["markets"][0]["days"] == 4 && marketChange["markets"][0]["milk"] == "Orc");
    reject("mme_set_milk_craze", R"({"market":"7","action":"clear"})");
    reject("mme_set_milk_craze", R"({"market":"7","action":"extend","days":1.5,"confirm":true})");
    reject("mme_set_milk_craze", R"({"market":"unknown","action":"clear","confirm":true})");
    reject("mme_set_milk_craze", R"({"market":"7","action":"set","milk":"None","confirm":true})");
    assert(names.size() == 34 && catalog["api"] == 37 && names.contains("mme_mcm"));
    for (auto old : {"mme_list_settings","mme_get_setting","mme_set_setting","mme_settings_preview","mme_settings_apply","mme_settings_result"})
        assert(names.insert(old).second);
    std::ofstream("catalog.json") << catalog.dump(2);
    const auto empty = Json::object();
    const Json yes{{"confirm",true}};
    reject("set","{}");
    auto changed = Strings{"stage=checked|verified=True"};
    run("mme_armor_conversion", {{"actor","player"},{"kind","milk"},{"action","add"},{"confirm",true}}, changed, "convert_armor");
    run("mme_armor_service", {{"actor","player"},{"action","lock"},{"days","2.5"},{"confirm",true}}, changed, "service_armor");
    run("mme_milk_transaction", {{"action","give"},{"recipient","00012345"},{"confirm",true}}, changed, "milk_transaction");
    run("mme_milk_transaction", {{"action","sell_all"},{"confirm",true}}, changed, "milk_transaction");
    run("mme_milk_market",empty,{"bottles=2|gold=40|best=Riften"},"milk_market");
    reject("mme_milk_transaction",R"({"action":"sell_all","recipient":"player","confirm":true})");
    reject("mme_armor_service",R"({"actor":"player","action":"lock","days":"31","confirm":true})");
    reject("mme_armor_conversion",R"({"actor":"player","action":"remove","kind":"all","confirm":true})");
    auto summary = run("mme_roster",{{"include_summary",true}},{"count=1|20=Hero|stats=2,4,0,1"},"roster_summary");
    assert(summary["actors"][0]["capacity"] == 4);
    for (auto detail : {"milk_type","body","equipment"}) run("mme_actor_status",{{"detail",detail}},{"level=1"},detail);
    reject("mme_status",R"({"include_features":"true"})");
    reject("mme_status",R"({"confirm":true})");
    reject("mme_status",R"({"nested":{"key":"value"}})");
    reject("mme_status","[]");
    reject("mme_status","{");
    reject("mme_status",std::string(2049,' '));
    reject("mme_set_setting",R"({"key":"logging.papyrus","value":"On","confirm":1})");
    reject("mme_set_setting",R"({"key":"logging.papyrus","value":"On","confirm":false,"confirm":true})");
    reject("mme_set_setting",R"({"key":"logging.papyrus","value":"On\u0000Off","confirm":true})");
    reject("mme_bug_report",R"({"confirm":true,"path":"somewhere"})");
    reject("mme_actor_status",R"({"actor":"00000000"})");
    reject("mme_actor_status",R"({"recipient":"player"})");
    reject("mme_actor_status",R"({"detail":"set"})");
    reject("mme_check_action",R"({"actor":"player","action":"bug_report"})");
    reject("mme_request_action",R"({"actor":"player","action":"self_milk","request_id":"r1.2.21.self_milk","confirm":true})");
    reject("mme_scene_start",R"({"request_id":"r1.2.20.self_milk","confirm":true})");
    reject("mme_roster",R"({"offset":-1})");
    reject("mme_list_settings",R"({"page":"set"})");

    assert(run("mme_status",{{"include_features",true},{"include_cooldowns",true}},
        {"version=28|quest=missing","enabled=True","seconds=3.0"},"status")["features"]["enabled"] == true);
    assert(run("mme_diagnostics",empty,{"quest=missing"},"check")["checks"].size() > 0);
    assert(run("mme_roster",empty,{"count=1|-2=123|next=-1"},"roster")["actors"][0]["id"] == "FFFFFFFE");
    assert(run("mme_actor_status",empty,{"id=20|milk=-1.0|cached={\"valid\":false}"},"actor")["milk"].is_null());
    assert(Plan("mme_actor_status",R"({"actor":"FF000111","detail":"inventory","recipient":"player"})")[2]=="player");
    auto overview=run("mme_actor_status",empty,{R"(state=maid|milk=2|capacity=8|cached={"valid":true,"current":3,"maximum":8})"},"actor");
    assert(overview["clues"].size()==1);
    for (auto detail : {"production","progress","effects"})
        run("mme_actor_status",{{"detail",detail}},{"status=known"},detail);
    Json action{{"actor","FFFFFFFE"},{"action","self_milk"}};
    const auto id = "r1.2.-2.self_milk";
    assert(run("mme_check_action",action,{"stage=ready|requestId=r1.2.-2.self_milk"},"action_check")["requestId"] == id);
    action["request_id"] = id;
    action["confirm"] = true;
    run("mme_request_action",action,{"stage=accepted|requestId=r1.2.-2.self_milk"},"self_milk");
    run("mme_actor_status",{{"actor","FFFFFFFE"},{"request_id",id}},{"stage=unknown"},"action_result");

    const std::string ticket = "s2.4.20.-2.OStim.Random";
    Json scene{{"request_id",ticket}};
    auto suffix = "|requestId=" + ticket;
    run("mme_scene_check",{{"source","player"},{"drinker","FFFFFFFE"}},{"stage=ready"+suffix},"scene_check");
    run("mme_scene_status",scene,{"stage=unknown"},"scene_status");
    assert(run("mme_scene_diagnostics",scene,{"stage=started|sourceNode=matched|drinkerNode=matched"+suffix},
        "scene_diagnostics")["playback"]=="both_clips_observed");
    scene["confirm"]=true;
    run("mme_scene_start",scene,{"stage=accepted"+suffix},"scene_start");
    run("mme_scene_cancel",scene,{"stage=aborted"+suffix},"scene_cancel");
    run("mme_trap_status",empty,{"stage=idle"},"trap_status");
    run("mme_leak_status",empty,{"stage=checked|id=20|climaxConflict=True|pending=none"},"leak_status");
    run("mme_follower_status",Json::object(), {"stage=checked|stamp=r1-1|count=0"}, "follower_status");
    const Json follow = {{"action","follow"},{"stamp","r1-1"},{"actor","0001A67C"},{"confirm",true}};
    assert(run("mme_follower",follow,{"stage=Following"},"follower_follow")["stage"] == "following");
    auto waiting = run("mme_follower_status", Json::object(), {"stage=checked|assignment1=Wait|anchor=-16773674|assignment19=Work|slot19=-16773674"}, "follower_status");
    assert(waiting["assignment19"] == "work" && waiting["slot19"] == "FF000DD6");
    assert(waiting["assignment1"] == "wait" && waiting["anchor"] == "FF000DD6");
    Json order = follow;
    order["action"] = "wait";
    assert(run("mme_follower",order,{"stage=waiting"},"follower_wait")["stage"] == "waiting");
    order["action"] = "work";
    assert(run("mme_follower",order,{"stage=working"},"follower_work")["stage"] == "working");
    order["action"] = "resume";
    assert(run("mme_follower",order,{"stage=resumed"},"follower_resume")["stage"] == "resumed");
    order["action"] = "teleport";
    assert(run("mme_follower",order,{"stage=teleported"},"follower_teleport")["stage"] == "teleported");
    order["action"] = "trade";
    assert(run("mme_follower",order,{"stage=trading"},"follower_trade")["stage"] == "trading");
    order["action"] = "collect";
    assert(run("mme_follower",order,{"stage=collected|amount=60"},"follower_collect")["amount"] == 60);
    order.erase("actor");
    order["action"] = "collect_all_milk";
    auto receipt = run("mme_follower",order,{"stage=collected|amount=5|maids=2|skipped=1"},"follower_collect_all_milk");
    assert(receipt["amount"] == 5 && receipt["maids"] == 2 && receipt["skipped"] == 1);
    reject("mme_follower",R"({"action":"collect_all_milk","stamp":"r1-1","confirm":true,"actor":"0x123"})");
    order["action"] = "collect_all";
    assert(run("mme_follower",order,{"stage=collected|amount=77"},"follower_collect_all")["amount"] == 77);
    reject("mme_follower",R"({"action":"collect_all","stamp":"r1-1"})");
    assert(run("mme_follower",follow,{"stage=STALE"},"follower_follow").contains("hint"));
    auto follower = run("mme_follower_status", {{"actor","0001A66E"}},
        {"stage=checked|id=108142|lastOrderActor=108142|expected=-33441788|observed=-33441788|lastOrder=Following|essentialFollowers=True|protectedByMME=False|essential=True"}, "follower_status");
    assert(follower["lastOrderActor"] == "0001A66E" && follower["expected"] == "FE01B804");
    assert(follower["observed"] == follower["expected"] && follower["lastOrder"] == "following");
    assert(follower["essentialFollowers"] == true && follower["essential"] == true && follower["protectedByMME"] == false);
    reject("mme_follower",R"({"action":"dismiss_all","stamp":"r1-1"})");
    reject("mme_follower",R"({"action":"dismiss","stamp":"r1-1","confirm":true})");
    reject("mme_follower",R"({"action":"dismiss_all","actor":"0001A67C","stamp":"r1-1","confirm":true})");
    run("mme_start_leak",{{"actor","player"},{"confirm",true}},{"stage=requested|id=20|confirmed=True"},"leak_start");
    reject("mme_start_leak",R"({"actor":"player"})");
    run("mme_leak_trigger",{{"trigger","dw_player"},{"value","off"},{"confirm",true}},changed,"leak_trigger");
    reject("mme_leak_trigger",R"({"trigger":"fx_climax","value":"off"})");
    run("mme_leak_trigger",{{"trigger","fx_sexlab"},{"value","off"},{"confirm",true}},changed,"leak_trigger");
    reject("mme_leak_trigger",R"({"trigger":"fx_sexlab","value":"on"})");
    reject("mme_leak_trigger",R"({"trigger":"file","value":"on","confirm":true})");
    reject("mme_leak_trigger",R"({"trigger":"dw_npc","value":"yes","confirm":true})");
    reject("mme_leak_status",R"({"actor":"00000000"})");
    {
        const std::filesystem::path base="fixture-base.ini", user="fixture-tuning.ini";
        const std::string defaults="[General]\nEnabled=true\nSkipPlayer=false\nSexLab=true\n[Triggers]\nClimax=true\nSpank=true\nBreastPlay=true\n";
        std::ofstream(base,std::ios::binary)<<defaults;
        std::filesystem::remove(user);
        auto flags=[&](int index=-1,int state=-1){return MME::MilkFX::access(base,user,index,state);};
        assert(flags()==47 && flags(-2)==6 && flags(-2,1)==-2 && !std::filesystem::exists(user));
        std::ofstream(base,std::ios::binary)<<defaults<<"[Leak]\nSeconds=7.1\n";
        assert(flags(-2)==9);
        std::ofstream(user,std::ios::binary)<<"[Leak]\nSeconds = 11 ; custom\n";
        assert(flags(-2)==12 && flags()==47);
        std::ofstream(user,std::ios::binary)<<"[Leak]\nSeconds = nan\n";
        assert(flags(-2)==9);
        std::filesystem::remove(user);
        std::ofstream(base,std::ios::binary)<<defaults;
        assert(flags(0,0)==46 && flags()==46 && flags(1,0)==44 && flags(2,0)==40);
        assert(flags(2,1)==44 && flags(3,1)==-2);
        assert(flags(4,0)==-2 && flags(6,1)==-2);
        assert(flags(5,0)==12 && flags()==12 && flags(5,1)==44);
        assert(MME::MilkFX::read(user).ends_with("[General]\nSexLab = true\n"));
        std::ofstream(user,std::ios::binary)<<"[General]\r\nLanguage=fr\r\n[Triggers]\r\nClimax=false\r\n";
        assert(flags(5,0)==14);
        assert(MME::MilkFX::read(user)=="[General]\r\nSexLab = false\r\nLanguage=fr\r\n[Triggers]\r\nClimax=false\r\n");
        std::ofstream(user,std::ios::binary)<<"[General]\nSexLab=1 ; custom\n";
        assert(flags(5,0)==15 && MME::MilkFX::read(user)=="[General]\nSexLab=false ; custom\n");
        std::ofstream(user,std::ios::app)<<"[GENERAL]\n";
        assert(flags(5,1)==-2);
        std::filesystem::remove(user);
        assert(flags(5,0)==15 && MME::MilkFX::read(user)=="[General]\nSexLab = false\n");
        std::string prefix="; personal settings\r\n[General]\r\nLanguage = fr\r\n[Triggers]\r\n cLiMaX = ";
        std::string iniSuffix=" ; note\r\nChance=80\r\n";
        std::ofstream(user,std::ios::binary)<<prefix<<"false"<<iniSuffix;
        assert(flags(0,1)==47 && MME::MilkFX::read(user)==prefix+"true"+iniSuffix);
        std::ofstream(user,std::ios::app)<<"Climax=false\n";
        assert(flags(0,0)==-2 && MME::MilkFX::read(base)==defaults);
        std::filesystem::remove(base);
        std::filesystem::remove(user);
    }
    assert((Plan("mme_armor_status", R"({"actor":"0001A67C","vendor":"0001A67C"})") == Strings{"108156","armor_status","108156"}));
    reject("mme_armor_status", R"({"vendor":"player"})");
    reject("mme_armor_status", R"({"vendor":"invalid"})");
    auto selfFit = run("mme_armor_status", {{"actor","0001A67C"},{"vendor","0001A67C"}},
                       {"vendorEligible=TRUE|vendorFitting=Milk|vendorAction=Add"}, "armor_status");
    assert(selfFit["vendorEligible"] == true && selfFit["vendorFitting"] == "milk" && selfFit["vendorAction"] == "add");
    run("mme_armor_status",empty,{"chestArmorId=-2|armorLocked=True"},"armor_status");
    assert(run("mme_regression",yes,{"Regression tests: 138 passed, 0 failed."},"regression")["total"] == 138);
    assert(run("mme_bug_report",yes,{"path=C:/report.log"},"bug_report")["saved"] == true);
    assert(Json::parse(Finish("mme_bug_report",yes.dump(),{"missing"}))["saved"] == false);
    Json setting{{"key","traps.chestChance"}};
    assert(run("mme_get_setting",setting,{"percent|5|10|Chance|0|5|10"},"describe")["choices"].size()==3);
    setting["confirm"]=true;
    setting["value"]="5";
    assert(run("mme_set_setting",setting,{"5","5.000000"},"set")["verified"]==true);
    assert(run("mme_set_setting",setting,{"5","10"},"set")["verified"]==false);
    assert(run("mme_list_settings",{{"page","traps"},{"search","milk"}},
        {"foo~switch~0~Milk item|bar~switch~1~Ignored"},"page")["count"]==1);
    assert(Plan("mme_list_settings",R"({"search":"milk"})").size()==42);
    Strings pages(3, "enum|Random|Random|Pose|Random|Original|Shadowman");
    pages.resize(14,"field~switch~1~Milk");
    auto listed=run("mme_list_settings",{{"search","milk"}},pages,"describe");
    assert(listed["count"]==11 && listed["next"]==10);
    assert(Json::parse(Finish("mme_regression",yes.dump(),{"Regression tests: 0 passed, 0 failed."})).contains("error"));
    assert(Json::parse(Finish("mme_scene_status",Json{{"request_id",ticket}}.dump(),{"stage=accepted|requestId=different"})).contains("error"));
    checkDiagnosticSnapshot();
    for (auto bad : {"NaN","inf","-0.02","0.045","0.03extra","3e-2",".","1.01"})
        assert(!ValueAllowed(bad,"range|-0.01|1|0.01|rate"));
    assert(ValueAllowed("-0.01","range|-0.01|1|0.01|rate"));
    assert(ValueAllowed("0.003","range|0.003|0.30|0.003|factor"));
    assert(ValueAllowed("0.060000","range|0.003|0.30|0.003|factor"));
    assert(ValueAllowed("off","Off|On") && !ValueAllowed("1","Off|On"));
    assert(!ValueAllowed("read_only","read_only"));
    assert(run("mme_troubleshoot",empty,{"state=maid|id=20|soreness=2"},"inspect_support")["id"]=="00000014");
    assert(run("mme_compare_actors",{{"actor","player"},{"other","FF001234"}},
        {"state=maid|id=20","state=maid|id=-1"},"inspect_support")["other"]["id"]=="FFFFFFFF");
    Json change{{"actor","player"},{"field","percent"},{"value","75"}};
    run("mme_preview_change",change,{"stage=preview|before=20.0|requested=75"},"preview_maid");
    reject("mme_adjust_maid",change.dump());
    change["confirm"]=true;
    run("mme_adjust_maid",change,{"stage=checked|verified=True|milkNow=4"},"adjust_maid");
    run("mme_recover",{{"actor","player"},{"action","armor"},{"confirm",true}},{"stage=queued"},"recover_actor");
    run("mme_chest",{{"chest","FF000010"},{"action","restore"},{"confirm",true}},{"id=42|verified=True"},"test_chest");
    reject("mme_chest",R"({"chest":"player","action":"transform","confirm":true})");
    run("mme_settings_preview",{{"mode","preset"},{"items","quiet"}},{"stage=preview|changes=3"},"preview_group");
    run("mme_settings_apply",{{"mode","restore"},{"slot","2"},{"confirm",true}},{"stage=checked|verified=True"},"apply_group");
    reject("mme_settings_apply",R"({"mode":"restore","slot":"0","confirm":true})");
    reject("mme_settings_apply",R"({"mode":"batch","items":"x=1,,y=2","confirm":true})");
    reject("mme_settings_apply",R"({"mode":"undo","items":"wrong","confirm":true})");
    assert(SameValue("0.075","0.075000") && SameValue("75.000000","75") && SameValue("On","ON"));
    assert(!SameValue("","0") && !SameValue("0.074","0.075000") && !SameValue("invalid","0"));
    assert(Json::parse(Finish("mme_set_setting",setting.dump(),{"INVALID","5"})).at("error")=="invalid");
    run("mme_settings_result",{{"ticket","g2.4"}},{"stage=running|ticket=g2.4"},"group_result");
    assert(run("mme_mcm",Json::object(),{"ready"},"mcm_index")["count"] == 365);
    auto minimum = run("mme_mcm",{{"action","get"},{"key","prostitution.bottleMinimum"}},
        {"int_slider|5|5|Minimum Bottles|range|5|20|1|bottles"},"describe");
    assert(minimum["minimum"] == 5 && minimum["maximum"] == 20 && minimum["step"] == 1 && minimum["unit"] == "bottles");
    run("mme_mcm",{{"action","set"},{"key","prostitution.bottleWholesale"},{"value","Off"},{"confirm",true}},{"Off","Off"},"set");
    auto jump = run("mme_mcm",{{"search","jump volume"}},{"float_slider|200|200|Volume|range|0|300|5|%"},"describe");
    assert(jump["settings"][0]["key"] == "body.landingVolume" && jump["settings"][0]["maximum"] == 300);
    auto cooldown = run("mme_mcm",{{"action","get"},{"key","prostitution.playerPatronMinutes"}},
        {"int_slider|5|5|Approach Cooldown|range|1|15|1|min"},"describe");
    assert(cooldown["minimum"] == 1 && cooldown["maximum"] == 15 && cooldown["step"] == 1 && cooldown["unit"] == "min");
    assert(cooldown["scope"] == "shared across saves" && cooldown["description"].get<std::string>().contains("fast travel"));
    auto radius = run("mme_mcm",{{"action","get"},{"key","prostitution.playerPatronRange"}},
        {"int_slider|2000|2000|Approach Range|range|0|5000|200|units"},"describe");
    assert(radius["minimum"] == 0 && radius["maximum"] == 5000 && radius["step"] == 200 && radius["unit"] == "units");
    run("mme_mcm",{{"action","set"},{"key","prostitution.playerPatronRange"},{"value","5000"},{"confirm",true}},{"5000","5000"},"set");
    auto noMagic = run("mme_mcm",{{"action","get"},{"key","prostitution.patronSplash"}},
        {"int_slider|50|50|Playful Milk Show Chance|needs_spray"},"describe");
    assert(!noMagic["writable"].get<bool>() && noMagic["reason"] == "needs_spray");
    reject("mme_mcm",R"({"action":"set","key":"prostitution.playerPatrons","value":"On"})");
    run("mme_mcm",{{"action","set"},{"key","prostitution.playerPatrons"},{"value","On"},{"confirm",true}},{"On","On"},"set");
    for (auto menuAction : {"get","set","apply","preview","result"})
        reject("mme_mcm",Json{{"action",menuAction}}.dump());
    reject("mme_mcm", R"({"action":"apply","mode":"undo"})");
    reject("mme_mcm", R"({"action":"set","key":"body.landingVolume","value":"5"})");
    reject("mme_mcm", R"({"action":"search","confirm":true})");
    reject("mme_mcm", R"({"action":"get","action":"set","confirm":true})");
    reject("mme_mcm", R"({"action":"set","key":"x.z","value":"1","page":"body","confirm":true})");
    run("mme_mcm",{{"action","set"},{"key","body.landingVolume"},{"value","5"},{"confirm",true}},{"5","5"},"set");
    auto distance = run("mme_mcm",{{"action","get"},{"key","general.followDistance"}},
        {"enum|Close|Normal|Follow Distance|Close|Normal|Far"},"describe");
    assert(distance["scope"] == "current save" && distance["default"] == "Normal" && distance["choices"].size() == 3);
    for (const auto* key : {"general.followerControls", "general.essentialFollowers"}) {
        auto toggle = run("mme_mcm",{{"action","get"},{"key",key}},{"switch|Off|On|Followers|Off|On"},"describe");
        assert(toggle["scope"] == "current save" && toggle["default"] == "On");
    }
    run("mme_mcm",{{"action","get"},{"key","body.landingVolume"}},{"float_slider|200|200|Volume|range|0|300|5|%"},"describe");
    run("mme_mcm",{{"action","preview"},{"mode","undo"}},{"stage=queued|ticket=g2.4"},"preview_group");
    run("mme_mcm",{{"action","apply"},{"mode","undo"},{"confirm",true}},{"stage=queued|ticket=g2.4"},"apply_group");
    run("mme_mcm",{{"action","result"},{"ticket","g2.4"}},{"stage=running|ticket=g2.4"},"group_result");
    assert(exercised==names);
    std::cout << "PASS: 34 tools and six legacy commands, validation, confirmations and reply checks\n";
}
