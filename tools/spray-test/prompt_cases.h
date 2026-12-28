#pragma once

// Use the actual templates. Only SkyrimNet's actors, formatted events and storage are fixtures.
static int check_milk_prompts(const char* roles, const char* recent)
{
    inja::Environment env;
    env.set_line_statement("");
    using Args = inja::Arguments;
    json storage = json::object();
    env.add_callback("get_name", 1, [](Args& a) { return *a[0]; });
    env.add_callback("decnpc", 1, [](Args& a) { return !a[0]->empty(); });
    env.add_callback("isValidActor", 1, [](Args& a) { return a[0]->is_string(); });
    env.add_callback("format_event", 2, [](Args& a) { return a[0]->at("line"); });
    env.add_callback("contains", 2, [](Args& a) {
        return a[0]->get<std::string>().find(a[1]->get<std::string>()) != std::string::npos;
    });
    env.add_callback("replace", 3, [](Args& a) {
        auto line = a[0]->get<std::string>();
        auto from = a[1]->get<std::string>();
        if (auto i = line.find(from); i != std::string::npos) line.replace(i, from.size(), a[2]->get<std::string>());
        return line;
    });
    env.add_callback("papyrus_util", 4, [&](Args& a) {
        return storage.value(a[1]->get<std::string>() + "/" + a[2]->get<std::string>(), 0);
    });
    const auto cue = env.parse_template(roles);
    const auto history = env.parse_template(recent);
    auto render = [&](std::string speaker, std::string label, bool direct = false) {
        json event = {{"type", direct ? "direct_narration" : "hit"},
                      {"originatingActor", direct ? "Lydia" : "Ada"}, {"targetActor", direct ? "Ada" : "Lydia"},
                      {"line", direct ? label : "**Ada** hit **Lydia** with " + label + " (Just Happened)"}};
        return env.render(cue, {{"render_mode", speaker == "Ada" ? "transform" : "full"},
                                {"npc", {{"UUID", speaker}}}, {"player", {{"UUID", "Ada"}}}, {"triggeringEvent", event}});
    };
    auto check = [](const std::string& text, const std::string& expected, const std::string& forbidden) {
        if (text.find(expected) == std::string::npos || text.find(forbidden) != std::string::npos)
            throw std::runtime_error("Expected " + expected + " without " + forbidden + " in " + text);
    };
    for (std::string kind : {"Spray", "Blast"}) {
        storage.clear();
        // The saved result keys predate the spell's rename.
        std::string spell = kind == "Blast" ? "Milk Jet" : "Milk Spray";
        std::string target = "Lydia/MME." + kind + ".";
        storage["Ada/MME." + kind + ".Active"] = 7;
        storage[target + "Cast"] = 6;
        storage[target + "Result"] = 4;
        check(render("Ada", spell), "Leave its purpose", "healed");
        storage[target + "Cast"] = 7;
        check(render("Ada", spell), "you healed Lydia", "friendly mischief");
        check(render("Lydia", spell), "Ada's healing", "surprise");
        check(render("Delphine", spell), "personal treatment", "you healed");
        if (kind == "Blast") check(render("Lydia", "Milk Blast"), "Ada's healing", "surprise");
        check(render("Ada", kind == "Blast" ? "Milk Spray" : "Milk Jet"), "Leave its purpose", "healed");
        storage[target + "Result"] = 1;
        check(render("Ada", spell), "You meant every drop", "healed");
        check(render("Lydia", spell), "cheeky comeback", "healing");
        check(render("Delphine", spell), "Join in the fun", "healing");
        storage[target + "Result"] = 3;
        check(render("Lydia", spell), kind == "Blast" ? "Leave its purpose" : "pain and indignity", "Skip apologies");
    }
    storage = {{"Ada/MMESpray.ShowTicket", 8}, {"Lydia/MMESpray.ShowAudience", 7}};
    check(render("Lydia", "Milk Show"), "stray splash", "asked for this");
    storage["Lydia/MMESpray.ShowAudience"] = 8;
    check(render("Lydia", "Milk Show"), "You asked for this", "healing");
    check(render("Lydia", "Ada squeezes her left breast. A jet of milk heals Lydia's wounds.", true),
          "Ada's healing", "surprise");
    json events = json::array();
    for (std::string label : {"Milk Spray", "Milk Jet", "Milk Blast", "Milk Spray Aid", "Milk Show", "Milk Jet Trap", "Milk Spray Trap", "Firebolt"})
        events.push_back({{"source_uuid","Ada"}, {"type","hit"}, {"line","Ada hit Lydia with " + label + " (recently)"}});
    auto text = env.render(history, {{"scene", {{"short_lived_events", events}}}});
    for (std::string label : {"Milk Spray", "Milk Jet", "Milk Spray Aid", "Milk Show"})
        check(text, "splashed Lydia with " + label + " (recently)", "healed");
    check(text, "hit Lydia with Milk Spray Trap", "splashed Lydia with Firebolt");
    check(text, "hit Lydia with Milk Jet Trap", "with Milk Blast (");
    const std::string jetHit = "splashed Lydia with Milk Jet (recently)";
    if (text.find(jetHit) == text.rfind(jetHit)) throw std::runtime_error("Queued Milk Jet hit was lost");
    std::cout << "PASS: Milk Magic roles, cast isolation, delayed replies, audience and recent events\n";
    return 0;
}
