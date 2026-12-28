"""Generate the offline menu guide and the searchable in-game index together."""
import argparse
import json
import re

from build_mcm_catalog import ROOT, SCRIPTS, ROW, LINKED, controls, generate


def source(name):
    return (SCRIPTS / (name + ".psc")).read_text(encoding="utf-8-sig")


def tips(menu):
    """Reuse the menu's English help. Ignore dynamic or incomplete fragments."""
    info = r'SetInfoText\(MMELocalization.Text\("([^"\n]+)"\)\)'
    by_option = dict(re.findall(r'If option == (\w+)\s+' + info, menu))
    states = {}
    for name, block in re.findall(r'(?im)^State (\w+)(.*?)^EndState', menu, re.S):
        match = re.search(info, block)
        if match:
            states[name] = match[1]
    result = {}
    for line in menu.splitlines():
        m = ROW.search(line)
        if not m:
            continue
        state = re.search(r'OptionST\("(\w+)"', line)
        opt = re.search(r'(\w+) = Add', line)
        tip = states.get(state[1]) if state else by_option.get(opt[1]) if opt else None
        if tip and len(tip) <= 185:
            result[m[4]] = tip
    result.update({
        "femaleReactionVoice": "Choose the voice used for female reaction sounds.",
        "fastTravelMilkMode": "Choose how milk builds up during fast travel. Waiting and sleeping are unchanged.",
        "Production": "100% is normal production. Zero stops it.",
        "Prices": "Multiply the normal selling price of milk.",
        "Duration": "Set how long each milking cycle lasts.",
        "Speed": "Set how much milk is removed per cycle.",
        "landingSound": "Plays once when you land after a jump or fall. Only affects your character.",
        "landingVolume": "Adjust the landing sound without changing footsteps. Zero mutes landings. Sound Volume and sneaking still apply.",
        "enableMMEExtensions": "Use the in-game menu to turn MME Extensions on or off.",
        "armorStripNarrationCooldown": "Set the delay between armor removal reports in seconds. The menu shows minutes.",
    })
    result.update({
        "enableOStimBreastfeeding": "Allow OStim for breastfeeding scenes and dialogue.",
        "milkCravingIntervalVariation": "Vary the time between cravings by up to this many hours. The shortest wait is one hour.",
        "enableAutoSelfMilking": "Let the player and nearby Maids milk themselves when full.",
        "breastBounceIntervalHours": "Set the time between nearby Maid reactions.",
        "breastBounceMaximumDelaySeconds": "Set how long a nearby Maid may wait before reacting.",
        "enableMilkLeaks": "Legacy provider shortcut. Use Milk Leak Effect and Leak at Fullness instead.",
        "milkPuddles": "Leave a puddle when a leak starts. Other mods control their own puddles.",
        "leakAfterMilking": "Allow a brief drip after milking or breastfeeding without collection gear.",
        "leakOnImpact": "A hard knock can spill milk, even in combat.",
        "milkLeakNotices": "Show one playful message when a leak is confirmed.",
        "milkImpactCooldown": "Time between stagger leaks for each Maid. A new knockback can interrupt the cooldown.",
        "milkLeakDuration": "How long drips last. The Milk FX fullness spurt stays brief.",
        "milkPuddleLifetime": "How long an MME puddle stays on the ground.",
        "milkLeakProvider": "Choose how milk leaks look. All effects use the same triggers. Select Off to leave leaking to other mods.",
        "milkLeakThroughClothing": "Allow milk to leak even when wearing clothing or armor.",
        "milkDrinkArousal": "Choose how much arousal drinking milk adds.",
        "enableArmorInjections": "Let living and parasite armor periodically add milk and arousal.",
        "enableDwemerEffects": "Let Dwemer armor periodically add milk and arousal.",
        "enableDwemerEffectNotifications": "Show a message when the Dwemer effect succeeds.",
        "enableHiddenArmorTraps": "Allow traps to attach fittings to worn clothing.",
        "enableHiddenArmorTrap4": "Allow traps to add living fittings.",
        "enableHiddenArmorTrap5": "Allow traps to add parasite fittings.",
        "enableHiddenArmorTrap6": "Allow traps to add Dwemer fittings.",
        "enableChestArmorTrap": "Allow trapped treasure chests to equip special armor.",
        "enableMilkFullnessIdles": "Allow OAR fullness poses as Maids fill up. You can turn them off even if the add-on is not detected.",
        "followDistance": "Choose how closely followers led by MME stay behind you. Other follower mods keep their own settings.",
        "essentialFollowers": "Your Milk Maid followers cannot die while following you. Requires Milk Maid Followers.",
        "followerControls": "Show follower commands. Turning them off keeps your current followers. Requires Milk Maid Followers.",
        "maidRosterUiEnabled": "Show the Milk Maid dashboard.",
        "enableMovementSoundPolling": "Check for missing footstep sounds while moving.",
        "enableMovementSoundNPC": "Let nearby NPCs make movement sounds too.",
        "movementSoundNPCVolume": "Adjust how loud NPC movement sounds are.",
        "movementSoundSneakVolume": "Adjust movement sounds while sneaking.",
        "enableMilkingEquipmentRefits": "Require a refit when a Maid outgrows her equipment.",
        "postMilkingNarrationChance": "Chance to describe a completed milking session.",
        "milkFullNarrationChance": "Chance to describe a Maid reaching full capacity.",
        "MilkMsgs": "Show general messages from the original MME.",
        "MilkCntMsgs": "Show how much milk a Maid has.",
        "MilkEMsgs": "Show milk market updates.",
        "MilkStory": "Show milk stories.",
        "Comments": "Set how often NPCs comment on milk.",
        "Dialogue": "Allow conversations about milking.",
        "PreferredMilk": "Restrict production to the preferred milk type.",
        "FixedMilkGen": "Use a steady rate for all Maids.",
        "FixedMilkGen4Followers": "Use a steady rate for all NPC Maids, including non-followers.",
        "MilkPoll": "Set the time between production updates.",
        "MilkGenValue": "Adjust how quickly production builds up in dynamic mode.",
        "LevelProduction": "Let a Maid's level influence dynamic milk production.",
        "LactacidDecayRate": "Use -0.01 to keep Lactacid or 0 to follow milk production.",
        "LactacidMod": "Higher values reduce the Lactacid boost in dynamic mode.",
        "FreeLactacid": "Allow free Lactacid.",
        "MaidLvlCap": "Limit how far a Maid can level up.",
        "Mastery": "Changes roster capacity. Individual Maid levels stay separate.",
        "Leveling": "Faster settings require less milk to raise Milk Maid levels and Milk Mastery. Changing this also refreshes the milk market.",
        "MilkAsMaidTimesMilked": "Count milk produced toward level progress.",
        "MilkingReq40PctMilk": "Require at least 40% fullness where the minimum applies.",
        "MobileMilkingAnims": "Allow mobile milking animations.",
        "Feeding": "Enable feeding at milk pumps.",
        "ForcedFeeding": "Allow pumps to feed a Maid automatically.",
        "FeedingDuration": "Set how long feeding lasts.",
        "FeedingSound": "Choose which feeding sounds play.",
        "PainSystem": "Track pain separately from nipple soreness.",
        "PainKills": "Allow pain to cause health damage.",
        "MilkingDrainsSP": "Spend stamina during milking.",
        "MilkingDrainsMP": "Spend magicka during milking.",
        "ExhaustionSleepMod": "Adjust sleep after exhaustion.",
        "CuirassSellsMilk": "Let milking equipment sell the collected milk.",
        "ArmorStrippingDisabled": "Turn off armor removal by the original MME.",
        "MilkLeakToggle": "Show droplets when milk leaks.",
        "MilkLeakTextures": "Show milk stains from leaks.",
        "MilkLeakWearArm": "Allow milk leaks through clothing.",
        "Scaling": "Let the original MME adjust breast size.",
        "BellyScale": "Allow the original belly size changes.",
        "BreastScaleLimit": "Limit stored milk for all Maids. Excess milk may be lost.",
        "BreastVolumeScale": "Use volume for growth. This changes the units on both growth sliders.",
        "BreastUpScale": "Allow growth up to the base size.",
        "BreastCurve": "Shape the way breast size changes with growth.",
        "PerMilk": "Adjust growth for each unit of milk.",
        "PerLevel": "Adjust growth for each Maid level.",
        "MaxSize": "Set an upper limit for breast size.",
        "Debuffs": "Allow the original MME effects and penalties.",
        "ExhaustionDebuff": "Apply a penalty after exhaustion.",
        "UnmilkedDeBuffsSkills": "Reduce skills when a Maid gets too full.",
        "UnmilkedDeBuffsSPMP": "Reduce stamina and magicka when too full.",
        "UnmilkedDeBuffsSpeedStamina": "Reduce speed and stamina when too full.",
        "MilkRaceEffect": "Let milk grant effects based on race.",
        "MilkSkillsEffect": "Allow milk to affect skills.",
        "MilkLactacidEffect": "Allow Lactacid effects from milk.",
        "MilkRNDEffect": "Allow milk to affect survival needs.",
        "MilkSelf": "Give or remove the player's Milk Self spell.",
        "MilkFriend": "Give or remove the player's Milk Friend spell.",
    })
    for material in ("Heavy", "Light", "Clothing"):
        result["armorStrip" + material + "Milk"] = "Set the milk amount used when checking whether this clothing or armor comes off."
    for wearer, subject in (("Player", "the player"), ("NPC", "an NPC")):
        for family, item in (("MilkingArmor", "milking armor"), ("LivingArmor", "living armor"), ("LivingParasite", "parasite armor")):
            for suffix, effect in (("Moan", "a moan"), ("Animation", "an animation")):
                result[f"enable{wearer}{family}Equip{suffix}"] = f"Play {effect} when {subject} puts on {item}."
    return result


ALIASES = {
    "body.landingVolume": "jump volume loudness landing sound",
    "body.landingSound": "jump noise audio landing sound effect",
    "general.Prices": "sell selling vendor cost milk price",
    "general.Production": "milk generation rate supply",
    "logging.papyrus": "debug logging logs troubleshoot trace papyrus native diagnostic",
    "traps.chestChance": "mimic frequency trap odds",
    "traps.dungeonMimicChance": "mimic frequency odds",
    "feeding.animation": "breastfeeding pose feeding scene",
    "general.fastTravelMilkMode": "travel production",
    "original.PerLevel": "breast growth level scaling",
    "original.PerMilk": "breast growth milk scaling",
    "body.enableMaidBodyScaling": "breast growth scaling",
}


def choices(spec):
    if spec.startswith("range|"):
        _, low, high, step, unit = spec.split("|")
        return f"{low}–{high} {unit}, step {step}"
    return spec.replace("|", " / ")


def settings():
    menu = source("MMEAlertsMCM")
    groups, sliders = controls(menu)
    if generate(menu).strip() not in source("MMEMenuCatalog"):
        raise ValueError("Rebuild MMEMenuCatalog.psc from the current menu first.")
    original = source("MMEOriginalControls")
    groups["original"] = [row.split("~") for row in re.findall(r'rows \+= "\|?([^"]+)"', original)]
    rules = {field: choices(spec) for spec, fields in sliders.items() for field in fields}
    for field in LINKED:
        rules[field] = "Linked thresholds. Check live limits."
    for field, spec in re.findall(r'If field == "(\w+)"\s+Return "([^"]+)"', original.split('Function Rules(')[1].split('EndFunction')[0]):
        rules[field] = choices(spec)
    for name in ("PerMilk", "PerLevel"):
        volume = re.search(r'BreastVolumeScale && field == "' + name + r'"\s+Return "([^"]+)"', original)[1]
        rules[name] += ". Volume mode " + choices(volume)
    spec = source("MMEOriginalSettings").split("Function SliderSpec(")[1]
    for name, unit in zip(("Production", "Speed", "Duration", "Prices"), ("%", "% per cycle", "seconds", "x")):
        block = spec.split('settingName == "'+name+'"')[1].split("ElseIf")[0]
        numbers = dict(re.findall(r'spec\[(\d)\] = (\d+)\.0', block))
        rules[name] = choices(f'range|{numbers.get("0",0)}|{numbers["1"]}|{numbers.get("2",1)}|{unit}')
    rules.update(femaleReactionVoice="English / Anime", enableMMEExtensions="Read only",
                 followDistance=choices("Close|Normal|Far"),
                 fastTravelMilkMode=choices(re.search(r'choices = "(Produce normally[^"]+)"', source("MMEMenuCatalog"))[1]),
                 milkLeakProvider=choices(re.search(r'Return "(Off\|Original MME[^"]+)"', source("MMEMilkLeakAPI"))[1]),
                 landingSound=choices(re.search(r'Return "(Off\|Slap[^"]+)"', source("MMEMovementSounds"))[1]))
    quick = source("MMEMCMSettings")
    quick_keys = re.findall(r'Return "([^"]+)"', quick.split("EndFunction")[0])
    qchoices = [" / ".join(re.findall(r'values\[\d\] = "([^"]+)"', source("MMEFeedingChoice"))), "Off / On", "0–100 %, step 5"]
    rows = []
    for i, key in enumerate(quick_keys):
        block = quick.split(f"ElseIf settingKey == KeyAt({i})")[1]
        label, tip = re.search(r'operation == "help"\s+Return "[^>]+> ([^.]+)\. ([^"]+)"', block).groups()
        default = re.search(r'operation == "default"\s+Return "([^"]+)"', block)[1]
        rows.append(("quick", key, label, tip, default, qchoices[i], "Shared"))
    help_text = tips(menu)
    requirements = dict(re.findall(r'field == "(\w+)"[^\n]*\n +Return "needs_(\w+)"',source("MMEMenuCatalog")))
    requirements["enableArousalEffects"] = "arousal"
    addons = dict(ostim="OStim", arousal="an arousal mod", leaks="the milk leak add-on",
                  shout="the breastfeeding shout and MME Extensions", skyrimnet="SkyrimNet", spray="Milk Spray")
    for page, group in groups.items():
        for field, kind, default, label in group:
            key = page + "." + field
            limits = rules.get(field, "Off / On" if kind in ("switch", "original") else "Read only")
            scope = "This save" if kind == "original" or field in ("followerControls", "essentialFollowers", "followDistance") else "Shared"
            if kind in ("switch","toggle"):
                default = "On" if default == "1" else "Off"
            tip = help_text[field]
            if field in requirements:
                tip = tip.rstrip(".") + ". Requires " + addons[requirements[field]] + "."
            rows.append((page, key, label, tip, default, limits, scope))
    keys = {r[1].lower() for r in rows}
    assert len(keys) == len(rows) and all(key.lower() in keys for key in ALIASES)
    return rows


def outputs():
    rows = settings()
    md = ["# MME menu settings", "", f"Search {len(rows)} settings with `mme_mcm`. Use `get` for the current value and live limits.",
          "Shared settings can affect other saves. Save the game to keep changes marked **This save**.",
          "Defaults are starting values. Add-ons and other settings can change availability.", ""]
    header = ["// Generated by tools/mcm_reference.py. Edit the menu or its help instead."]
    last = ""
    for page, key, label, tip, default, limits, scope in rows:
        if page != last:
            md += ["", "## " + ({"skyrimnet":"SkyrimNet","original":"Original MME"}.get(page,page.title())), "",
                   "| Setting and key | What it does | Default | Options | Scope |", "|---|---|---|---|---|"]
            last = page
        md.append(f"| {label}<br>`{key}` | {tip} | {default} | {limits} | {scope} |")
        fields = (page, key, label, tip, ALIASES.get(key,""))
        header.append("{" + ", ".join(json.dumps(v, ensure_ascii=False) for v in fields) + "},")
    return {ROOT/"docs/developer/MCM-Catalog.md":"\n".join(md)+"\n", ROOT/"include/MCMReference.inc":"\n".join(header)+"\n"}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    check = parser.parse_args().check
    for path, content in outputs().items():
        if check:
            if not path.exists() or path.read_text(encoding="utf8") != content:
                raise SystemExit(f"Run tools/mcm_reference.py to update {path.name}")
        else:
            path.write_text(content, encoding="utf8", newline="\n")
