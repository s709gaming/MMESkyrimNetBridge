"""Build the page index from visible MCM rows. Review write access separately."""
import argparse
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "Source/Scripts"
PAGES = {
    "GeneralPage": "general",
    "MilkDrinkingPage": "drinking",
    "ShoutBreastfeeding": "drinking",
    "BodyPage": "body",
    # Existing MCP clients address movement controls by their body.* keys.
    "MovementPage": "body",
    "MilkLeakOptions": "body",
    "ArousalPage": "arousal",
    "ArmorPage": "armor",
    "ArmorEffectsPage": "effects",
    "ArmorThoughtsPage": "reactions",
    "TrapsPage": "traps",
    "SkyrimNetPage": "skyrimnet",
    "Prostitution": "prostitution",
}
ROW = re.compile(r'Add(Toggle|Slider)Option(?:ST)?\((?:"[^"]+", )?MMELocalization.Text\("([^"]+)"\), JsonUtil\.Get(Int|Float)Value\(SettingsFile, "([^"]+)", ([\d.]+)\)')


def inventory(menu):
    groups = defaultdict(list)
    seen = set()
    for function, page in PAGES.items():
        body = menu.split("Function Draw" + function + "()", 1)[1].split("EndFunction", 1)[0]
        for widget, label, number, field, default in ROW.findall(body):
            if field.lower() in seen or any(c in label for c in "|~") or not field.isalnum():
                raise ValueError(field)
            seen.add(field.lower())
            # The two armor pages repeat the same captions under different headings.
            if page == "effects":
                family = "Dwemer armor" if "dwemer" in field.lower() else "Living / parasite armor"
                label = family + " - " + label
            elif page == "reactions" and "Equip" in label:
                for token, family in (("LivingParasite", "Living parasite"), ("LivingArmor", "Living armor"),
                                      ("MilkingArmor", "Milking armor")):
                    if token in field:
                        label = family + " - " + label
                        break
            elif page == "prostitution":
                if field.startswith("bottleIndividual"):
                    label = "Individual Buyers - " + label
                elif field.startswith("bottleWholesale"):
                    label = "Wholesale Buyers - " + label
            kind = "toggle" if widget == "Toggle" else number.lower()
            groups[page].append((field, kind, default, label.rstrip()))
    # Keep the original MCP listing order when rows move between SkyUI pages.
    body_order = """
enableMilkFullnessIdles enableCapacityReactions enableCapacityNotifications enableFullnessMoans
enablePlayerHalfFullSelfMilkAnimation enablePlayerFullSelfMilkAnimation
playerFullnessSelfMilkAnimationDuration enableNPCHalfFullSelfMilkAnimation
enableNPCFullSelfMilkAnimation npcFullnessSelfMilkAnimationDuration enableBreastBounceNotifications
enableBreastBounceSounds breastBounceIntervalHours breastBounceVariationHours
breastBounceMaximumDelaySeconds enableCapacityPolling pollingInterval enableMaidBodyScaling
enableCustomMilkWeight milkWeightMultiplier enableCustomMilkSpeedDebuff milkSpeedMediumThreshold
milkSpeedMediumPenalty milkSpeedHighThreshold milkSpeedHighPenalty enableMaidLevelSpeedScaling
enableMovementSlap enableMovementSoundPolling enableMovementSoundNPC movementSoundNPCVolume
movementSoundSneakVolume landingVolume enableMovementSlapNotifications
movementSlapNotificationCooldownHours enableNippleSoreness sorenessNotifications sorenessMoans
sorenessHourlyCap sorenessNippleLength sorenessRecoveryHours sorenessDelay sorenessRadius
sorenessOpacity2 sorenessOpacity3 sorenessOpacity4 leakAtFullness milkLeakThreshold
milkLeakThroughClothing
""".split()
    ranks = {key: i for i, key in enumerate(body_order)}
    groups["body"].sort(key=lambda row: ranks.get(row[0], len(ranks)))
    return groups


# New controls start read-only. Review their save and refresh handlers before adding a name.
REVIEWED = set("""
patronPlayerPay patronNPCPay patronLevelBonus patronDemandBonus patronCrazeBonus patronExcludeMaids patronMinFullness patronMaleChance patronInitiates patronFeed patronShow patronSex patronSplash randomPatronPoses
playerPatrons playerPatronChance playerPatronMinutes playerPatronRange playerPatronTowns workIncome workCooldown workEncounters
bottleDemandChance bottleIndividual bottleIndividualChance bottleIndividualHours bottleIndividualVariation bottleWholesale bottleWholesaleChance bottleWholesaleHours bottleWholesaleVariation bottleMinimum
enableOStimBreastfeeding enableMCPNotifications enablePatronEncounters maidRosterUiEnabled enableReactionSounds
reactionSoundVolume enableInnPalaceMilkDrinking enableGuildTavernMilkDrinking
enableJarlResidenceMilkDrinking enableTownMilkDrink townMilkDrinkChance
enableTownUniqueNPCPreference townUniqueNPCPreferenceChance innPalaceDrinkDelaySeconds
innPalaceDrinkDelayVariation innPalaceDrinkCooldownHours enableMilkCravings
enableMilkCravingNarration milkCravingIntervalHours milkCravingIntervalVariation
milkCravingTriggerChance milkCravingGiveInDelayHours enableAutoSelfMilking autoSelfMilkingDelayHours
autoSelfMilkingPatronChance flatMilkBonus lactacidFlatMultiplier ostimBreastfeedingDuration
enablePlayerMilkMaidConversion playerMilkMaidConversionChance playerDrinkAnimationDuration
npcDrinkAnimationDuration enableShoutBreastfeeding
enableShoutBreastfeedingLearning enableShoutBreastfeedingEffects
enableShoutBreastfeedingNotifications enableShoutBreastfeedingNarration enableMilkFullnessIdles
playerFullnessSelfMilkAnimationDuration npcFullnessSelfMilkAnimationDuration
enableBreastBounceNotifications enableBreastBounceSounds breastBounceIntervalHours
breastBounceVariationHours breastBounceMaximumDelaySeconds enableCapacityPolling pollingInterval
enableMaidBodyScaling enableCustomMilkWeight milkWeightMultiplier enableCustomMilkSpeedDebuff
milkSpeedMediumThreshold milkSpeedMediumPenalty milkSpeedHighThreshold milkSpeedHighPenalty
enableMaidLevelSpeedScaling enableMovementSlap enableMovementSoundPolling enableMovementSoundNPC
movementSoundNPCVolume movementSoundSneakVolume landingVolume enableMovementSlapNotifications
movementSlapNotificationCooldownHours enableNippleSoreness sorenessNotifications sorenessMoans
sorenessHourlyCap sorenessNippleLength sorenessRecoveryHours sorenessDelay sorenessRadius
sorenessOpacity2 sorenessOpacity3 sorenessOpacity4 leakAtFullness milkLeakThroughClothing
milkPuddles leakOnImpact leakAfterMilking milkLeakNotices milkImpactCooldown milkLeakDuration milkPuddleLifetime
milkLeakThreshold enableMilkDrinkArousal milkDrinkArousal enableArousalEffects
enableArousalMilkMaidRoute enableArousalMilkDrinkRoute enableArousalEveryoneRoute arousalEffectDelay
arousalEffectCooldown arousalEffectCooldownVariation arousalLowThreshold arousalMediumThreshold
arousalHighThreshold enableArmorCheckReminder armorCheckReminderCooldown
enableExtensionsArmorStripping enableMilkingEquipmentRefits enableArmorStripHeavy
armorStripHeavyPercent enableArmorStripLight armorStripLightPercent enableArmorStripClothing
armorStripClothingPercent enableFlatMilkStripping armorStripHeavyMilk armorStripLightMilk
armorStripClothingMilk enableArmorStripNarration armorStripNarrationChance
armorStripNarrationCooldown timedArmorLockDays enableArmorInjections armorInjectionInterval
livingEffectMilk livingEffectArousal dwemerEffectMilk dwemerEffectArousal
armorInjectionVariation armorInjectionChance armorInjectionNarrationChance enableDwemerEffects
dwemerEffectInterval dwemerEffectVariation dwemerEffectChance dwemerEffectNarrationChance
enableMilkMaidThoughts milkMaidThoughtsInterval milkMaidThoughtsRandomness
enableBoundMilkMaidThoughts boundMilkMaidThoughtsInterval boundMilkMaidThoughtsRandomness
boundMilkMaidThoughtsChance boundMilkMaidThoughtNarrationChance boundMilkDrinkReactionChance
enableChestPoolFirstBonus trapMilkFullnessBonusPercent enableTrapPlayerTarget
enableDungeonTrapConversion enableForcedMilkMaidNarration chestArmorTrapCooldownHours
enableDungeonMimic mimicShoutTransform mimicShoutRepeat mimicShoutChance enableMimicSounds
mimicRoomWarning externalMimicShare dungeonMimicChance mimicVolunteer enableHiddenArmorTraps
enableHiddenArmorTrap4 enableHiddenArmorTrap5 enableHiddenArmorTrap6 enableChestArmorTrap
enableRepeatTrapArmorStories enableLivingArmorChestTrap enableParasiteArmorChestTrap
enableDwemerArmorChestTrap enableDwemerArmorOutsideRuins enableMoraArmorChestTrap
enableMoraArmorOutsideRegion preferDwemerInRuins preferMoraInRegion enableMilkMaidCurseTrap
milkMaidCurseSurgePercent enableForcedMilkMaidNotification enableForcedMilkMaidStory
enableChestCurseNarration enableChestMilkTrap enableChestMilkTrapNotification
enableChestMilkTrapNarration enableDungeonWorm enableSkyrimNetFullEvents enableSkyrimNetMilkStatuses
enableNearbyMilkArmorStatus enablePlayerMilkArmorEquipNarration enableNPCMilkArmorEquipNarration
playerMilkingArmorNarrationCooldown npcMilkingArmorNarrationCooldown enableSelfMilkingAction
enablePairedMilkingAction enableGiveMilkAction enableCreateMilkMaidAction
enableActorDrinkMilkRemoval breastfeedingActionCooldown giveMilkActionCooldown
enablePostMilkingNarration postMilkingNarrationCooldown postMilkingNarrationChance
enableMilkFullNarration milkFullNarrationChance milkFullNarrationCooldown
enableMilkHalfFullNarration milkHalfFullNarrationCooldown enablePlayerDrinkNarration
playerDrinkNarrationCooldown playerDrinkNarrationChance enableMilkmaidCreatedNarration
milkmaidCreatedNarrationCooldown enableNPCDrinkNarration npcDrinkNarrationCooldown
""".split())

# These sliders use the bounds of a neighboring slider at the time of the request.
LINKED = {"arousalLowThreshold", "arousalMediumThreshold", "arousalHighThreshold",
          "milkSpeedMediumThreshold", "milkSpeedHighThreshold"}


def slider(menu, line, field, number, default):
    """Read the dialog for the same widget the player sees, including named SkyUI states."""
    if "OptionST" in line:
        handler = menu.split("\nState " + line.split('"')[1] + "\n", 1)[1].split("EndState", 1)[0]
        accept = handler
    else:
        option = line.strip().split(" = ")[0]

        def branch(event):
            body = menu.split("Event OnOptionSlider" + event + "(", 1)[1].split("EndEvent", 1)[0]
            found, = [b for b in re.split(r"(?m)^    (?:Else)?If ", body)[1:]
                      if option in b.splitlines()[0]]
            return found

        handler, accept = branch("Open"), branch("Accept")
    setter = f'JsonUtil.Set{number}Value(SettingsFile, "{field}", value'
    if field in ("patronMaleChance", "patronInitiates", "patronFeed", "patronShow", "patronSex", "patronSplash",
                 "playerPatronChance", "playerPatronMinutes", "playerPatronRange", "workCooldown", "workEncounters",
                 "bottleDemandChance", "bottleIndividualChance", "bottleIndividualHours", "bottleIndividualVariation",
                 "bottleWholesaleChance", "bottleWholesaleHours", "bottleWholesaleVariation", "bottleMinimum"):
        assert f'MMEMenuCatalog.Request("prostitution.{field}", "set"' in accept
    elif field in ("landingVolume", "milkLeakThreshold", "milkImpactCooldown", "milkLeakDuration", "milkPuddleLifetime"):
        assert f'MMEMenuCatalog.Request("body.{field}", "set"' in accept
    elif setter not in accept and field not in {
            "autoSelfMilkingPatronChance", "trapMilkFullnessBonusPercent",
            "sorenessRadius", "movementSoundSneakVolume", "armorStripHeavyMilk",
            "armorStripLightMilk", "armorStripClothingMilk"}:
        raise ValueError("Review how the menu saves " + field)
    step = re.search(r'SetSliderDialogInterval\(([\d.]+)\)', handler)[1]
    if field in LINKED:
        if float(step) != 5 or "JsonUtil.Get" not in handler.split("SetSliderDialogRange(")[1].splitlines()[0]:
            raise ValueError(field)
        return None
    low, high = re.search(r'SetSliderDialogRange\(([\d.]+), ([\d.]+)\)', handler).groups()
    fmt = re.search(r'"([^"]*\{\d\}[^"]*)"', line)[1]
    unit = re.sub(r'[+/\- ]*\{\d\}', '', fmt).strip() or "points"
    if field == "bottleMinimum":
        unit = "bottles"
    # This API has always reported the stored seconds. SkyUI shows whole minutes.
    scale = 1
    if field == "armorStripNarrationCooldown":
        if 'value * 60.0' not in accept or ' / 60.0' not in line:
            raise ValueError(field)
        scale, unit = 60, "seconds"
    values = [float(v) * scale for v in (low, high, step)]
    if not all(v.is_integer() for v in values):
        raise ValueError("Review fractional slider " + field)
    lo, hi, tick = map(int, values)
    if not lo <= float(default) <= hi or (float(default) - lo) % tick or (hi - lo) % tick:
        raise ValueError(field)
    return f"range|{lo}|{hi}|{tick}|{unit}"


def controls(menu):
    groups = inventory(menu)
    limits = defaultdict(list)
    widgets = {match[4]: line for line in menu.splitlines() if (match := ROW.search(line))}
    switches = re.findall(r'ToggleMenuSwitch\(option, "([\w.]+)"\)', menu)
    pending = REVIEWED.copy()
    for page, entries in groups.items():
        for i, (field, kind, default, label) in enumerate(entries):
            key = page + "." + field
            if key in switches:
                switches.remove(key)
                if kind != "toggle":
                    raise ValueError(key)
                kind = "switch"
            elif field in pending:
                pending.remove(field)
                if kind == "toggle":
                    kind = "switch"
                else:
                    spec = slider(menu, widgets[field], field, kind.title(), default)
                    if spec:
                        limits[spec].append(field)
                    kind += "_slider"
            entries[i] = field, kind, default, label
    if pending or switches:
        raise ValueError(f"Missing control: {pending}, {switches}")
    groups["general"].extend([
        ("followerControls", "switch", "1", "Follower Controls"),
        ("followDistance", "enum", "Normal", "Follow Distance"),
        ("essentialFollowers", "switch", "1", "Essential Followers"),
        ("femaleReactionVoice", "enum", "English", "Female Reaction Voice"),
        ("fastTravelMilkMode", "enum", "Self-milk during travel", "Milk during fast travel"),
        ("Production", "original", "100", "Milk Production Rate"),
        ("Speed", "original", "10", "Milking Speed"),
        ("Duration", "original", "5", "Milking Cycle Duration"),
        ("Prices", "original", "1", "Milk Price Multiplier"),
    ])
    # Keep the old switch accessible to existing MCP clients.
    groups["body"].append(("enableMilkLeaks", "switch", "1", "Enable Milk Leaking"))
    groups["body"].append(("milkLeakProvider", "enum", "Original MME", "Milk Leak Effect"))
    groups["body"].append(("landingSound", "enum", "Moan Slap (Random)", "Landing Sound"))
    return groups, limits


def generate(menu):
    groups, limits = controls(menu)
    lines = ['; Generated from the menu by tools/build_mcm_catalog.py.',
             'String Function SliderChoices(String field) Global']
    for i, (choices, fields) in enumerate(limits.items()):
        condition = ' || '.join(f'field == "{name}"' for name in fields)
        lines.append('    ' + ('ElseIf' if i else 'If') + ' ' + condition)
        lines.append(f'        Return "{choices}"')
    lines.extend(['    EndIf', '    Return "read_only"', 'EndFunction', '',
                  'String Function Pages() Global', '    Return "' + '|'.join(groups) + '"', 'EndFunction', '',
                  'String Function Page(String section) Global'])
    for index, (section, rows) in enumerate(groups.items()):
        lines.append('    ' + ('ElseIf' if index else 'If') + ' section == "' + section + '"')
        codes = ['~'.join(row) for row in rows]
        for i in range(0, len(codes), 5):
            prefix = 'String entries = "' if not i else 'entries += "|'
            lines.append('        ' + prefix + '|'.join(codes[i:i + 5]) + '"')
        lines.append('        Return entries')
    lines += ['    EndIf', '    Return "unknown_key"', 'EndFunction', '']
    return '\n'.join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    path = SCRIPTS / "MMEMenuCatalog.psc"
    original = path.read_text(encoding="utf-8-sig")
    header = original.split("; Generated from the menu", 1)[0]
    menu = (SCRIPTS / "MMEAlertsMCM.psc").read_text(encoding="utf-8-sig")
    updated = header + generate(menu)
    if args.check:
        if original != updated:
            raise SystemExit("Menu index changed. Run tools/build_mcm_catalog.py and review the changes.")
    else:
        path.write_bytes(updated.encode())
