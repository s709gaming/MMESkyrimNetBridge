"""Inspect and adjust Milk Mod Economy through SkyLink or SkyrimNet."""
import argparse
import asyncio
import json
import re
import secrets
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Annotated, Any, Literal

from pydantic import Field

from mcp import ClientSession, StdioServerParameters
from mcp.client.sse import sse_client
from mcp.client.stdio import stdio_client
from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations

QUEST = {"quest_editor_id": "MMEAlertDebugQuest", "script_name": "MMEAlertsMCM"}
ERRORS = {
    "not_ready": "Wait for the MME quest and menu to finish starting.",
    "needs_ostim": "OStim must be available to change this setting.",
    "needs_arousal": "An arousal framework is required for this switch.",
    "needs_idles": "The Milk Fullness Idles add-on is missing.",
    "needs_leaks": "Check both Oninus Lactis and the MME Milk Leaks patch.",
    "needs_shout": "The breastfeeding shout and MME Extensions must be available.",
    "needs_spray": "Enable Milk Spray to choose how often NPC Milk Shows include a splash.",
    "needs_skyrimnet": "SkyrimNet must be running to register this action.",
    "read_only": "Use the in-game menu for this change.",
    "needs_free_slots": "Keep enough slots for all registered Maids.",
    "roster_unavailable": "Wait for the original Milk Mod Economy quest to initialize.",
    "unknown_key": "Unknown MME setting. List the available settings first.",
    "unknown_operation": "This version of MME does not support that request.",
    "invalid": "Invalid choice. Check the allowed values or the roster offset.",
    "save_failed": "MME could not save the change. Check the settings file.",
}
# Only these switches need a live add-on check. Keep page browsing to one call otherwise.
REQUIRES_ADDON = {
    "general.enableostimbreastfeeding", "body.enablemilkleaks",
    "arousal.enablemilkdrinkarousal", "arousal.enablearousaleffects",
    "drinking.enableshoutbreastfeeding", "skyrimnet.enableselfmilkingaction",
}
NOTES = {
    "original.breastscalelimit": "Enabling this can remove excess milk across the roster.",
    "general.production": "100% is normal. Zero stops production.",
    "general.speed": "Share of milk removed per milking cycle.",
    "general.duration": "Time each milking cycle takes.",
    "general.prices": "Multiply the normal price of milk.",
    "general.fasttravelmilkmode": "Affects travel only. Waiting and sleeping stay the same.",
    "armor.armorstripnarrationcooldown": "Enter seconds. The menu shows minutes.",
    "body.landingvolume": "Player landing volume, 0–300% in steps of 5. Zero mutes landings. Master sound and sneak volume still apply.",
    "body.landingsound": "Plays once when you land after a jump or fall. Only affects your character.",
    "body.pollinginterval": "Shorter intervals check fullness more often.",
    "general.enablemmeextensions": "Use the menu to turn the mod on or off.",
}
READ = ToolAnnotations(readOnlyHint=True)
WRITE = ToolAnnotations(readOnlyHint=False, destructiveHint=False, idempotentHint=True)


async def call(session, name, **arguments):
    reply = await session.call_tool(name, arguments)
    text = "\n".join(c.text for c in reply.content if c.type == "text")
    if reply.isError:
        raise RuntimeError(text)
    result = json.loads(text)
    if result.get("error") or result.get("success") is False:
        raise RuntimeError(result.get("error") or "The game rejected the request.")
    return result


async def skylink(session, key, operation, value):
    result = await call(session, "call_papyrus_function", className="MMESkyLinkMCM",
                        functionName="Request", args=json.dumps([key, operation, value]))
    return result["result"]


async def skyrimnet(session, key, operation, value):
    # Delivery alone doesn't mean the menu accepted the change. Never resend a write.
    token = str(1 + secrets.randbelow(2_147_483_646))
    await call(session, "execute_quest_function", **QUEST, function_name="MMESetting",
               arguments=[token, key, operation, value])
    delays = (0.08, 0.15, 0.3, 0.6, 1.2)
    if operation == "run_tool":
        delays += (0.5,) * 24
    elif operation in ("regression", "bug_report"):
        delays += (1.5, 2.0, 2.0, 2.0, 2.0)
    elif operation.startswith("scene_") or operation in ("action_check", "create_maid", "self_milk", "inventory"):
        delays += (1.5, 2.0)
    for delay in delays:
        await asyncio.sleep(delay)
        reply = await call(session, "get_quest_property_value", **QUEST, property_name="MMESettingReply")
        number, _, answer = reply["value"].partition("|")
        if number == token:
            return answer
    if operation == "bug_report":
        raise TimeoutError("Export unconfirmed. Check the local report before trying again.")
    if operation == "regression" or operation.startswith("scene_"):
        raise TimeoutError("No matching reply. Check the running game before repeating a request.")
    raise TimeoutError("No matching reply. Wait for the menu to initialize and read the setting before retrying.")


@asynccontextmanager
async def connect(server):
    # Release SkyLink's connection between requests so other tools can use it.
    if server:
        command = str(server)
        args = []
        if server.suffix.lower() == ".dll":
            command, args = "dotnet", [str(server)]
        transport = stdio_client(StdioServerParameters(command=command, args=args, cwd=server.parent))
        dispatch = skylink
    else:
        transport = sse_client("http://localhost:8889/sse", timeout=5, sse_read_timeout=10)
        dispatch = skyrimnet
    async with transport as streams, ClientSession(*streams) as session:
        await session.initialize()

        async def request(key, operation, value="-"):
            answer = await dispatch(session, key, operation, value)
            if not isinstance(answer, str) or not answer:
                raise RuntimeError("No setting returned. Check the installed MME version.")
            if answer.casefold() in ERRORS:
                raise ValueError(ERRORS[answer.casefold()])
            return answer

        yield request


def numeric(value):
    return re.fullmatch(r"-?\d+(?:\.\d+)?", value) is not None


def normalized(value):
    if numeric(value) and "." in value:
        return value.rstrip("0").rstrip(".")
    return value.casefold()


def unpack(key, description):
    # Papyrus may return the same word in different capitalization.
    kind, current, default, help_text, *choices = description.split("|")
    if not choices:
        raise ValueError("Incomplete setting information. Check the installed MME version.")
    rule = choices[0].casefold()
    details = dict(key=key, description=help_text, type=kind.casefold(), writable=rule not in ERRORS)
    if kind.casefold() == "original" or key.casefold() in ("general.followercontrols", "general.essentialfollowers", "general.followdistance"):
        details["scope"] = "current save"
    if note := NOTES.get(key.casefold()):
        details["note"] = note
    if rule in ERRORS:
        details["reason"] = ERRORS[rule]
        choices = []
    elif rule == "range":
        _, minimum, maximum, step, unit = choices
        details.update(minimum=float(minimum), maximum=float(maximum), step=float(step), unit=unit)
        details.setdefault("scope", "settings file")
        choices = []

    def canonical(value):
        if numeric(value):
            return normalized(value)
        return next((c for c in choices if c.casefold() == value.casefold()), value)
    return dict(**details, choices=choices, current=canonical(current), default=canonical(default))


def setting_key(key):
    if not re.fullmatch(r"[A-Za-z]+\.[A-Za-z0-9]{1,90}", key):
        raise ValueError(ERRORS["unknown_key"])
    return key


async def save(request, key, value):
    setting_key(key)
    if not value or len(value) > 64 or any(c in value for c in ("|", "~", "\0")):
        raise ValueError(ERRORS["invalid"])
    if numeric(value):
        value = normalized(value)
    try:
        accepted = await request(key, "set", value)
    except ValueError as exc:
        if str(exc) != ERRORS["invalid"]:
            raise
        info = unpack(key, await request(key, "describe"))
        if "step" in info:
            hint = f"{info['minimum']} to {info['maximum']} {info['unit']} in steps of {info['step']}"
        else:
            hint = ", ".join(info["choices"]) or info.get("reason", "a listed value")
        raise ValueError(f"For {info['description']}, use {hint}.") from exc
    current = await request(key, "get")
    if normalized(accepted) != normalized(current) or normalized(current) != normalized(value):
        raise RuntimeError("The game reports a different value. Read the setting before retrying.")
    return dict(key=key, current=normalized(current) if numeric(current) else current, verified=True)


ACTION = ToolAnnotations(readOnlyHint=False, destructiveHint=True, idempotentHint=False)


def scene_result(text, expected=None):
    result = outcome(text)
    token = result.get("requestId")
    if expected and token and token.casefold() != expected.casefold():
        raise RuntimeError("The scene reply belongs to a different request.")
    if result["stage"] in ("ready", "accepted", "started", "completed", "aborted") and not token:
        raise RuntimeError("Missing scene requestId. Check the installed MME version.")
    # Papyrus can return the casing used by another script.
    poses = {p.casefold(): p for p in ("Random", "Original", "Shadowman")}
    if "available" in result:
        result["available"] = [poses.get(p.casefold(), p) for p in result["available"].split(",") if p]
    for key in ("preference", "animation", "inspectedPose"):
        if key in result:
            value = result[key]
            result[key] = poses.get(value.casefold(), value or None)
    if token:
        scene_evidence(result)
    return result


def scene_evidence(result):
    """Keep the framework report separate from evidence of actor movement."""
    for key in ("assets", "masterReferences", "packReferences", "sourceReferences", "drinkerReferences", "sourceNode", "drinkerNode"):
        if key in result:
            result[key] = result[key].casefold()
    if "missingFiles" in result:
        result["missingFiles"] = result["missingFiles"].split(",")
    stage = result["stage"]
    result["playback"] = "unverified"
    warnings = []
    expected, actual = result.get("preference"), result.get("animation")
    if actual and expected and expected not in ("Random", actual):
        warnings.append(f"Requested {expected} but the framework selected {actual}.")
    if stage == "accepted" and result.get("waitingSeconds", 0) >= 5:
        warnings.append("Still waiting for startup. Check for a paused menu or a blocked path.")
    if stage == "aborted" and not result.get("cancelRequested"):
        warnings.append(result.get("reason") or "The scene stopped unexpectedly.")
    if result.get("assets") == "missing":
        warnings.append("The game could not open all required animation files. Check the installation.")
    if any(result.get(key) in ("not_found", "partial") for key in ("masterReferences", "packReferences", "sourceReferences", "drinkerReferences")):
        warnings.append("Some clip names were absent. Check behavior generation and which files win conflicts.")
    if result.get("assets") == "unknown":
        warnings.append("No file check was possible. Choose a specific pose or check during playback.")
    if stage == "started" and "sourceNode" in result:
        nodes = (result["sourceNode"], result.get("drinkerNode"))
        if nodes == ("matched", "matched"):
            result["playback"] = "both_clips_observed"
        elif "not_seen" in nodes:
            warnings.append("At least one clip was missing from this sample. Check again after the transition.")
    for key in ("milkBefore", "milkNow"):
        if result.get(key) == -1:
            result[key] = None
    before, now = result.get("milkBefore"), result.get("milkNow")
    if before is not None and now is not None:
        result["sourceMilkChange"] = round(now - before, 6)
    if warnings:
        result["warnings"] = warnings


def receipt(value):
    if not re.fullmatch(r"r[0-9]{1,10}\.[0-9]{1,10}\.-?[0-9]{1,10}\.(self_milk|create_maid)", value, re.I):
        raise ValueError("Use the requestId returned by mme_check_action.")
    return value


def outcome(text):
    result = fields(text)
    if not isinstance(result.get("stage"), str):
        raise RuntimeError("Missing action result. Check the installed MME version.")
    result["stage"] = result["stage"].casefold()
    return result


def reference(value):
    """Translate a full reference ID to Papyrus' signed 32-bit representation."""
    if value.casefold() == "player":
        return "player"
    if not re.fullmatch(r"(?:0[xX])?[0-9a-fA-F]{8}", value) or not int(value, 16):
        raise ValueError("Use player or the eight-digit reference ID from mme_roster.")
    number = int(value, 16)
    return str(number if number < 2**31 else number - 2**32)


def hex_id(number):
    return f"{int(number) & 0xFFFFFFFF:08X}"


def fields(text):
    # Actor names are text, even when they happen to be numbers.
    result = {}
    for pair in text.split("|"):
        key, value = pair.split("=", 1)
        if key in ("id", "trapId", "lockedArmorId", "chestArmorId", "recipientId", "itemId", "sourceId", "drinkerId"):
            value = hex_id(value)
        elif key in ("vendorFitting", "vendorAction"):
            value = value.lower()
        elif key == "cached":
            value = json.loads(value)
        elif key not in ("name", "itemName", "animationOwner", "chestArmor", "lockedArmor"):
            if value.lower() in ("true", "false"):
                value = value.lower() == "true"
            elif re.fullmatch(r"-?\d+(?:\.\d+)?", value):
                value = float(value) if "." in value else int(value)
                if value == -1 and key in ("milk", "capacity", "level", "generation", "lactacid", "pain"):
                    value = None
        result[key] = value
    return result


def health(report):
    warnings = []
    if report.get("quest") != "found":
        warnings.append("The original MME quest is unavailable.")
    else:
        for field, message in (("running", "The original quest is stopped."),
                               ("maidRoster", "The Milk Maid roster is not ready."),
                               ("slaveRoster", "The Milk Slave roster is not ready."),
                               ("milkingSpell", "Milking activity cannot be checked.")):
            if not report.get(field):
                warnings.append(message)
        if report.get("poll", 0) <= 0:
            warnings.append("The original milk update interval is not active.")
    if not report.get("menu"):
        warnings.append("The MME Extensions menu script is missing.")
    if not report.get("enabled"):
        warnings.append("MME Extensions is turned off.")
    if report.get("suspended"):
        warnings.append("Another mod has requested a pause in MME activity.")
    backend = report.get("backend", "").casefold()
    if "ostim" in backend and not report.get("ostimPlugin"):
        warnings.append("The OStim backend is selected but its plugin is missing.")
    if "sexlab" in backend and not report.get("sexlabPlugin"):
        warnings.append("The SexLab backend is selected but its plugin is missing.")
    report["checks"] = warnings
    return report


def actor_report(text):
    report = fields(text)
    state = report["state"].casefold()
    report["state"] = state
    clues = []
    if state == "both":
        clues.append("This actor appears in both rosters. Check the original MME roster.")
    if state == "markers_only":
        clues.append("MME markers remain, but neither roster contains this actor.")
    if state in ("maid", "slave"):
        if report.get("milk") is None or report.get("capacity") is None:
            clues.append("A stored milk amount or capacity is missing. No value was filled in.")
        if report["productionPercent"] <= 0:
            clues.append("The original milk production multiplier is zero or below.")
        if report.get("percent", 0) >= 100:
            clues.append("At or above capacity.")
        cache = report["cached"]
        if not cache.get("valid"):
            clues.append("No fresh fullness sample. Use the stored amounts.")
        elif any(report.get(k) is None or abs(report[k] - cache[v]) > 0.001
                 for k, v in (("milk", "current"), ("capacity", "maximum"))):
            clues.append("The latest fullness sample differs from the stored amounts.")
    if report.get("armorLocked") and "lockedArmorId" not in report:
        clues.append("A timed armor lock has no matching item.")
    if report.get("loaded") is False:
        clues.append("The actor is unloaded. Worn armor is unavailable.")
    report["clues"] = clues
    return report


def page_entries(page, text):
    entries = []
    for row in text.split("|"):
        field, kind, default, label = row.split("~")
        kind = kind.casefold()
        if kind in ("toggle", "switch"):
            default = "On" if default == "1" else "Off"
        entries.append(dict(key=f"{page}.{field}", description=label, type=kind,
                            writable=kind in ("switch", "int_slider", "float_slider", "enum", "original"),
                            default=default))
    return entries


def papyrus_log():
    # Match Skyrim's Documents folder, including redirected Windows profiles.
    import winreg
    import os
    key = r"Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders"
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, key) as folders:
        documents = os.path.expandvars(winreg.QueryValueEx(folders, "Personal")[0])
    if not Path(documents).is_absolute():
        raise ValueError("Cannot locate the local Documents folder.")
    return Path(documents) / "My Games/Skyrim Special Edition/Logs/Script/Papyrus.0.log"


def event_summary(path, logging_on):
    """Read a bounded sample only when asked. Never return log lines or player names."""
    from collections import Counter
    from datetime import datetime, timezone
    import os

    report = dict(loggingNow=logging_on, source="Papyrus.0.log", scope="Recorded lines, not live stacks")
    try:
        with path.open("rb") as stream:
            meta = os.fstat(stream.fileno())
            start = max(0, meta.st_size - 1024 * 1024)
            stream.seek(max(0, start - 1))
            data = stream.read(meta.st_size - stream.tell())
    except FileNotFoundError:
        return dict(report, status="missing", hint="Enable Skyrim Papyrus logging and reproduce the issue.")
    except OSError:
        return dict(report, status="unreadable")
    if start:
        data = data.partition(b"\n")[2]
    report.update(modifiedUTC=datetime.fromtimestamp(meta.st_mtime, timezone.utc).isoformat(),
                  truncated=bool(start))
    tags, armor, failures, frames = Counter(), Counter(), Counter(), Counter()
    entries = releases = timeouts = 0
    for line in data.decode("utf-8-sig", errors="replace").splitlines():
        match = re.match(r"^\[([^\]]{1,40})\] \[(MME[\w ._-]{0,60})\] (.*)", line)
        if not match:
            # Stack dumps can show callbacks that never reached a diagnostic trace.
            frame = re.match(r"^\s*\[[^\]]{1,200}\]\.(mme\w{1,70}\.\w{1,80})\(", line, re.I)
            if frame:
                frames[frame[1].lower()] += 1
            continue
        stamp, tag, detail = match.groups()
        tags[tag] += 1
        if tag == "MME Extensions Armor" and detail.startswith("detected |"):
            armor[stamp] += 1
        elif tag == "MME Dungeon Trap":
            entries += " | entry accepted |" in detail
            releases += " | cleanup |" in detail and "confirmed release=true" in detail.lower()
            if " | failure=" in detail:
                reason = detail.split(" | failure=", 1)[1].split(" |", 1)[0]
                failures[reason[:80]] += 1
                timeouts += reason == "animation phase timeout"
    report.update(status="sampled" if tags or frames else "no_mme_lines", mmeLines=sum(tags.values()),
                  loggedStackFrames=dict(frames.most_common(8)),
                  busiestTags=dict(tags.most_common(8)), armorDetections=sum(armor.values()),
                  peakArmorDetectionsInOneSecond=max(armor.values(), default=0),
                  trapEntries=entries, confirmedReleases=releases, phaseTimeouts=timeouts,
                  trapFailures=dict(failures.most_common(5)))
    if not logging_on or not tags:
        report["hint"] = "Counts may be incomplete. Enable Papyrus Logging in MME and Skyrim before reproducing."
    return report


# These hints appear next to each input in the MCP client.
IncludeCooldowns = Annotated[bool, Field(description="Show when SkyrimNet actions become available again.")]
IncludeFeatures = Annotated[bool, Field(description="Show enabled add-ons and features.")]
Character = Annotated[str, Field(description="Use player or the eight-digit NPC reference ID from mme_roster.")]
RosterGroup = Annotated[
    Literal["maids", "slaves", "nearby"],
    Field(description="Choose a registered group or nearby Milk Maids."),
]
RosterOffset = Annotated[int, Field(description="Start at 0, then use next until it is empty.")]
ActorDetail = Annotated[
    Literal["overview", "inventory", "progress", "production", "effects", "body", "equipment", "milk_type"],
    Field(description="Use body for growth, milk_type for bottle sources, production for time to full or equipment for reserves. Leave this out when checking an action."),
]
Recipient = Annotated[
    str | None,
    Field(description="For inventory only. Preview a drink for player or an NPC ID. Defaults to the owner."),
]
PastActionReceipt = Annotated[
    str | None,
    Field(description="Copy requestId from the action check or request for this character."),
]
ActionName = Annotated[
    Literal["self_milk", "create_maid"],
    Field(description="Use create_maid or self_milk for a nearby adult."),
]
ActionReceipt = Annotated[
    str,
    Field(description="Copy requestId from mme_check_action for this character and action."),
]
Feeder = Annotated[
    str,
    Field(description="Milk Maid who provides milk. Use player or an eight-digit NPC reference ID."),
]
Drinker = Annotated[str, Field(description="Character who drinks. Use player or an eight-digit NPC reference ID.")]
SceneReceipt = Annotated[str, Field(description="Copy requestId from mme_scene_check for this pair.")]
MenuPage = Annotated[
    Literal["quick", "general", "drinking", "body", "arousal", "armor", "effects", "reactions", "traps", "skyrimnet", "prostitution", "original"],
    Field(description="Choose original for Milk Mod Economy or quick to search all pages."),
]
Query = Annotated[
    str,
    Field(description="Words to find in the setting name or description, such as milk production."),
]
SettingKey = Annotated[str, Field(description="Copy the key from mme_list_settings.")]
SettingValue = Annotated[
    str,
    Field(description="Send a choice or number from mme_get_setting as text without units, like On or 25."),
]
MaidField = Annotated[
    str,
    Field(description=(
        "Set milk (units), percent (0-100% full), base (capacity), scale (capacity per level), "
        "generation (dynamic production), level, progress toward next level, lactacid, pain, "
        "soreness (1 recovered to 4), mode (Manual or Auto), breastBase, breastAdjust, growthPerMilk or growthPerLevel. Use growth with reset for defaults. Use registration with remove to erase this Maid and their progress."
    )),
]
MaidValue = Annotated[
    str,
    Field(description="Send text without units. Use 80 for 80% fullness or 1 to clear soreness."),
]
Confirm = Annotated[bool, Field(description="Set true only for a change the player requested.")]
RepairAction = Annotated[
    str,
    Field(description=(
        "Use unlock for a timed lock, armor for removal, trap for escape, exhaustion to end the "
        "pose or relief to cancel pending relief. Use visuals for appearance or refresh for "
        "capacity too (may lose milk). For the player only, shout grants Milk Chorus, forget "
        "removes it but keeps words, reverse ends reverse leveling, penalties updates movement "
        "and weight."
    )),
]
ChestRef = Annotated[
    str,
    Field(description="Eight-digit hex ID of a nearby closed chest. For restore, use the returned mimic ID."),
]
ChestAction = Annotated[str, Field(description="Use transform for an eligible chest or restore for an idle mimic.")]
SettingsTicket = Annotated[str, Field(description="Copy the ticket from mme_settings_preview or mme_settings_apply.")]
SettingsMode = Annotated[
    str,
    Field(description=(
        "Choose batch, defaults or preset. Use capture to overwrite a slot, restore to load it or "
        "undo for the last group change."
    )),
]
SettingsItems = Annotated[
    str | None,
    Field(description=(
        "Use comma-separated key=value pairs for batch, a page or comma-separated keys for "
        "defaults or capture, and quiet, gentle or standard for preset. Omit items for restore "
        "and undo."
    )),
]
SettingsSlot = Annotated[str, Field(description="Slot 1 to 5 as text. Used only by capture and restore.")]


class MenuServer(FastMCP):
    """Old clients can call their saved commands without crowding the tool list."""
    aliases = {"mme_list_settings", "mme_get_setting", "mme_set_setting",
               "mme_settings_preview", "mme_settings_apply", "mme_settings_result"}

    async def list_tools(self):
        return [tool for tool in await super().list_tools() if tool.name not in self.aliases]


def build_server(server):
    mcp = MenuServer("MME Settings", instructions=(
        "Load a save. Start with mme_troubleshoot for one character or mme_status for the mod. "
        "Use mme_roster for NPC IDs. Only act on player requests. Check results before retrying."
    ))
    lock = asyncio.Lock()

    @asynccontextmanager
    async def menu():
        # Keep each change and its check together so another call cannot replace the reply.
        async with lock, asyncio.timeout(20):
            try:
                async with connect(server) as request:
                    yield request
            except ExceptionGroup as exc:
                reason = exc
                while isinstance(reason, ExceptionGroup):
                    reason = reason.exceptions[0]
                raise RuntimeError(str(reason)) from reason

    @mcp.tool(annotations=READ)
    async def mme_status(
        include_cooldowns: IncludeCooldowns = False, include_features: IncludeFeatures = False
    ) -> dict[str, Any]:
        """Check MME, add-ons, production and room for new Milk Maids. Cooldowns use real seconds."""
        async with menu() as request:
            result = health(fields(await request("-", "status")))
            if include_features:
                result["features"] = fields(await request("-", "features"))
            if include_cooldowns:
                result["cooldowns"] = fields(await request("-", "cooldowns"))
            return result

    @mcp.tool(annotations=READ)
    async def mme_diagnostics() -> dict[str, Any]:
        """Check MME without making repairs. Logs the check only when Papyrus logging is on."""
        async with menu() as request:
            return health(fields(await request("-", "check")))

    @mcp.tool(annotations=ACTION)
    async def mme_bug_report() -> dict[str, Any]:
        """Replace the local MME report with the full Papyrus log. Reproduce the problem with logging on first. Review before sharing. Nothing is sent."""
        try:
            async with menu() as request:
                reply = await request("-", "bug_report", "export")
        except TimeoutError as exc:
            raise TimeoutError("Export unconfirmed. Check the local report before trying again.") from exc
        if reply == "missing":
            return dict(saved=False, reason="Enable Skyrim Papyrus logging, restart and reproduce first.")
        if reply == "export_failed":
            return dict(saved=False, reason="Export failed. Check the MME Extensions SKSE log.")
        if not reply.startswith("path=") or not reply[5:].strip():
            raise RuntimeError("No report path was confirmed. Check the local report before retrying.")
        return dict(saved=True, path=reply[5:])

    @mcp.tool(annotations=READ)
    async def mme_trap_status() -> dict[str, Any]:
        """Check who is caught in an MME mimic or worm trap and what may prevent escape."""
        async with menu() as request:
            return fields(await request("-", "trap_status"))

    @mcp.tool(annotations=READ)
    async def mme_armor_status(actor: Character = "player", vendor: Annotated[str | None, Field(description="Optional eight-digit vendor reference ID. Use the wearer’s ID for self-fitting.")] = None) -> dict[str, Any]:
        """Check chest armor, trap protection and lock days. Add a vendor to check fitting eligibility and why a wearer is missing."""
        key = reference(actor)
        async with menu() as request:
            if vendor is not None:
                seller = reference(vendor)
                if seller == "player":
                    raise ValueError("Use the vendor's NPC reference ID.")
                return fields(await request(key, "armor_status", seller))
            return fields(await request(key, "armor_status"))

    @mcp.tool(annotations=READ)
    async def mme_event_stats() -> dict[str, Any]:
        """Count MME script, armor and trap activity in the last 1 MiB of the Papyrus log. For live scripts use SkyLink stack_report."""
        async with menu() as request:
            logging_on = await request("logging.papyrus", "get")
        if logging_on.lower() not in ("on", "off"):
            raise RuntimeError("Could not read MME Papyrus Logging.")
        try:
            path = papyrus_log()
        except (ImportError, OSError, ValueError):
            return dict(status="unavailable", reason="Run this tool on the Skyrim SE Windows PC.")
        return event_summary(path, logging_on.lower() == "on")

    @mcp.tool(annotations=READ)
    async def mme_roster(group: RosterGroup = "maids", offset: RosterOffset = 0, include_summary: Annotated[bool, Field(description="Show milk, capacity, pain and Lactacid together.")] = False) -> dict[str, Any]:
        """Find character IDs. Nearby lists Milk Maids within 2000 game units, excluding you."""
        if include_summary:
            return await support("mme_roster", group=group, offset=offset, include_summary=True)
        if offset < 0 or offset > 2_147_483_647:
            raise ValueError("Use zero or the next offset returned by mme_roster.")
        async with menu() as request:
            items = dict(pair.split("=", 1) for pair in (await request(group, "roster", str(offset))).split("|"))
            count = int(items.pop("count"))
            following = int(items.pop("next"))
            return dict(group=group, count=count, next=None if following < 0 else following,
                        actors=[dict(id=hex_id(k), name=v) for k, v in items.items()])

    @mcp.tool(annotations=READ)
    async def mme_actor_status(
        actor: Character = "player", detail: ActorDetail = "overview", recipient: Recipient = None, request_id: PastActionReceipt = None
    ) -> dict[str, Any]:
        """Read a character's stats. To check a past action, send only actor and request_id."""
        key = reference(actor)
        if recipient is not None and detail != "inventory":
            raise ValueError("Choose inventory to preview a drink for another actor.")
        if request_id is not None and detail != "overview":
            raise ValueError("Check the request separately from actor details.")
        async with menu() as request:
            if request_id is not None:
                return outcome(await request(key, "action_result", receipt(request_id)))
            if detail == "inventory":
                return fields(await request(key, detail, reference(recipient) if recipient is not None else key))
            if detail != "overview":
                return fields(await request(key, detail))
            return actor_report(await request(key, "actor"))

    @mcp.tool(annotations=READ)
    async def mme_check_action(actor: Character, action: ActionName) -> dict[str, Any]:
        """Check eligibility for registration or self-milking. Nothing starts. A ready result reserves no space."""
        async with menu() as request:
            return outcome(await request(reference(actor), "action_check", action))

    @mcp.tool(annotations=ACTION)
    async def mme_request_action(
        actor: Character, action: ActionName, request_id: ActionReceipt
    ) -> dict[str, Any]:
        """Start the requested action. Registration may prompt and change the save. Check mme_actor_status before retrying."""
        key = reference(actor)
        token = receipt(request_id)
        async with menu() as request:
            try:
                return outcome(await request(key, action, token))
            except TimeoutError as exc:
                raise TimeoutError(f"Delivery uncertain. Check mme_actor_status for {actor} with request_id {token}.") from exc

    @mcp.tool(annotations=READ)
    async def mme_scene_check(source: Feeder, drinker: Drinker) -> dict[str, Any]:
        """Check breastfeeding eligibility and pose without starting a scene."""
        first, second = reference(source), reference(drinker)
        async with menu() as request:
            return scene_result(await request(first, "scene_check", second))

    async def scene_request(operation, request_id):
        if not re.fullmatch(r"s\d{1,10}\.\d{1,10}\.-?\d{1,10}\.-?\d{1,10}\.(OStim|SexLab)\.(Random|Original|Shadowman)",
                            request_id, re.I | re.ASCII):
            raise ValueError("Use the requestId from mme_scene_check.")
        try:
            async with menu() as request:
                return scene_result(await request(request_id, operation), request_id)
        except TimeoutError as exc:
            raise TimeoutError(f"Delivery uncertain. Check mme_scene_status with {request_id} before retrying.") from exc

    @mcp.tool(annotations=ACTION)
    async def mme_scene_start(request_id: SceneReceipt) -> dict[str, Any]:
        """Start the checked breastfeeding scene. Accepted means queued. Follow mme_scene_status for progress and milk transfer."""
        return await scene_request("scene_start", request_id)

    @mcp.tool(annotations=READ)
    async def mme_scene_status(request_id: SceneReceipt) -> dict[str, Any]:
        """Check scene progress, pose and milk transfer. Completion alone cannot confirm movement."""
        return await scene_request("scene_status", request_id)

    @mcp.tool(annotations=READ)
    async def mme_scene_diagnostics(request_id: SceneReceipt) -> dict[str, Any]:
        """Check pose files before starting or both characters' animations during playback. Matching files cannot confirm alignment."""
        return await scene_request("scene_diagnostics", request_id)

    @mcp.tool(annotations=ACTION)
    async def mme_scene_cancel(request_id: SceneReceipt) -> dict[str, Any]:
        """Stop this scene. Milk already transferred stays with the recipient."""
        return await scene_request("scene_cancel", request_id)

    @mcp.tool(annotations=ACTION)
    async def mme_regression() -> dict[str, Any]:
        """Run MME checks on a disposable save with Dev Quick Start already enabled. Returns pass and failure counts."""
        async with menu() as request:
            text = await request("-", "regression")
        if text.startswith("stage="):
            return outcome(text)
        match = re.fullmatch(r"Regression tests: (\d+) passed, (\d+) failed\.", text, re.I)
        if not match or not sum(map(int, match.groups())):
            raise RuntimeError("No valid regression result. Check Dev Quick Start and the installed scripts.")
        passed, failed = map(int, match.groups())
        return {"stage": "failed" if failed else "passed", "passed": passed,
                "failed": failed, "total": passed + failed}

    @mcp.tool(annotations=READ)
    async def mme_list_settings(page: MenuPage = "quick", search: Query = "") -> list[dict[str, Any]]:
        """Find menu settings. Use quick with search for all pages or alone for three shortcuts."""
        async with menu() as request:
            entries = []
            words = search.casefold().split()
            if page == "quick":
                keys = (await request("-", "list")).split("|")
                entries = [unpack(k, await request(k, "describe")) for k in keys]
                pages = (await request("-", "pages")).lower().split("|") if words else []
            else:
                pages = [page]
            for section in pages:
                entries.extend(page_entries(section, await request(section, "page")))
            results = []
            for row in entries:
                text = (row["key"] + " " + row["description"]).casefold()
                if not all(word in text for word in words):
                    continue
                key = row["key"]
                if key.casefold() in REQUIRES_ADDON:
                    row = unpack(key, await request(key, "describe"))
                results.append(row)
            return results

    @mcp.tool(annotations=READ)
    async def mme_get_setting(key: SettingKey) -> dict[str, Any]:
        """Check a setting's value, choices, limits and whether it can change."""
        async with menu() as request:
            return unpack(key, await request(setting_key(key), "describe"))

    @mcp.tool(annotations=WRITE)
    async def mme_set_setting(key: SettingKey, value: SettingValue) -> dict[str, Any]:
        """Change one setting and verify it. Check its scope first. Shared changes affect all saves."""
        async with menu() as request:
            return await save(request, key, value)

    async def support(name, **options):
        # The game checks permissions and values for both connections.
        args = {key: value for key, value in options.items() if value is not None}
        async with menu() as request:
            return json.loads(await request(name, "run_tool", json.dumps(args, separators=(",", ":"))))

    @mcp.tool(annotations=ACTION)
    async def mme_mcm(
        action: Annotated[Literal["search","get","set","preview","apply","result"], Field(description="Browse or search, get one setting, set it, preview or apply a group, or check a result.")] = "search",
        search: Annotated[str | None, Field(description="Search everyday words such as jump volume.")] = None,
        page: Annotated[str | None, Field(description="Limit search to one page. Omit all inputs for the directory.")] = None,
        offset: Annotated[int | None, Field(ge=0, description="For search, copy next until it is -1.")] = None,
        key: Annotated[str | None, Field(description="For get or set, copy an exact key from search.")] = None,
        value: Annotated[str | None, Field(description="For set, send text without units. Check limits with get first.")] = None,
        mode: Annotated[str | None, Field(description="For preview or apply use batch, defaults, preset, capture, restore or undo.")] = None,
        items: SettingsItems = None,
        slot: Annotated[str | None, Field(description="For capture or restore use slot 1 to 5 as text.")] = None,
        ticket: Annotated[str | None, Field(description="For result use the ticket from preview or apply.")] = None,
        confirm: Annotated[bool | None, Field(strict=True, description="Send true only for requested set or apply actions.")] = None,
    ) -> dict[str, Any]:
        """Find and change MME menu settings. Shared changes affect other saves. Repeat preview inputs to apply. Check the result before retrying."""
        return await support("mme_mcm", action=action, search=search, page=page, offset=offset,
                             key=key, value=value, mode=mode, items=items, slot=slot, ticket=ticket, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_follower_status(actor: Annotated[str, Field(description="Use all for the roster or an eight-digit NPC reference ID for one Milk Maid.")] = "all") -> dict[str, Any]:
        """Read the roster and stamp, or check one NPC for movement, protection, delays, carried gold and earnings. Negative times mean no sample."""
        return await support("mme_follower_status", actor=actor)

    @mcp.tool(annotations=ACTION)
    async def mme_follower(
        action: Annotated[Literal["follow", "wait", "work", "resume", "dismiss", "dismiss_all", "recheck", "trade", "teleport", "collect", "collect_all", "collect_all_milk"], Field(description="Give a Milk Maid order. Collect takes all carried gold. Collect_all takes gold and collect_all_milk takes carried milk bottles from all NPC Maids, even far away.")],
        stamp: Annotated[str, Field(description="Copy the current stamp from mme_follower_status.")],
        confirm: Confirm,
        actor: Annotated[str | None, Field(description="NPC reference ID. Leave this out for dismiss_all, collect_all or collect_all_milk.")] = None,
    ) -> dict[str, Any]:
        """Use a fresh roster stamp. Recheck asks the manager to review the assignment. Read status again for the result."""
        return await support("mme_follower", action=action, stamp=stamp, actor=actor, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_leak_status(actor: Character = "player") -> dict[str, Any]:
        """Check leaks, clothing and trigger conflicts. fxEmission reports Milk FX output on supported builds."""
        return await support("mme_leak_status", actor=actor)

    @mcp.tool(annotations=ACTION)
    async def mme_start_leak(confirm: Confirm, actor: Character = "player") -> dict[str, Any]:
        """Request one visual leak for a nearby Milk Maid. Uses no milk. Check mme_leak_status for playback."""
        return await support("mme_start_leak", actor=actor, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_leak_trigger(
        trigger: Annotated[Literal["dw_player","dw_npc","fx_climax","fx_sexlab","fx_spank","fx_breastplay"], Field(description="DW affects this save. Milk FX affects all saves and reloads its tuning file in about a second.")],
        value: Annotated[Literal["on","off"], Field(description="Turn one trigger on or off. Disable fx_climax and fx_sexlab before enabling DW. Disable DW and check NPC overrides before enabling either.")],
        confirm: Confirm,
    ) -> dict[str, Any]:
        """Change one DW or Milk FX scene trigger after checking mme_leak_status. NPC overrides remain in place."""
        return await support("mme_leak_trigger", trigger=trigger, value=value, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_milk_craze(
        market: Annotated[str | None, Field(description="Market name or ID. Omit for all ten markets.")] = None,
        actor: Annotated[str, Field(description="Player or an actor reference ID for the bonus calculation.")] = "player",
    ) -> dict[str, Any]:
        """Read market demand, favored milk and daily updates left. Omit market for all ten and the actor's local bonus."""
        return await support("mme_milk_craze", market=market, actor=actor)

    @mcp.tool(annotations=ACTION)
    async def mme_set_milk_craze(
        action: Annotated[Literal["set", "extend", "clear"], Field(description="Start or replace, extend, or clear one craze.")],
        market: Annotated[str, Field(description="Market name or ID from mme_milk_craze.")],
        confirm: Confirm,
        milk: Annotated[str | None, Field(description="Favored milk type from milkTypes. Only for set.")] = None,
        days: Annotated[int | None, Field(ge=1, le=30, description="Whole daily updates, 1 to 30 total. Required for extend.")] = None,
    ) -> dict[str, Any]:
        """Use names from mme_milk_craze. Set requires milk (default 6 days). Extend requires days. Clear takes neither."""
        return await support("mme_set_milk_craze", action=action, market=market, milk=milk, days=days, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_milk_market() -> dict[str, Any]:
        """Compare Sell All prices and demand in ten markets for the player's bottled milk. No sale."""
        return await support("mme_milk_market")

    @mcp.tool(annotations=ACTION)
    async def mme_milk_transaction(
        action: Annotated[Literal["give", "drink", "sell_all"], Field(description="Gift one bottle, drink one yourself or sell all eligible bottles.")],
        confirm: Confirm,
        recipient: Annotated[str | None, Field(description="Nearby NPC ID for give only. The bottle stays in their inventory.")] = None,
    ) -> dict[str, Any]:
        """Use mme_milk_market before sell_all. Confirm the price in game. Check inventory before retrying."""
        return await support("mme_milk_transaction", action=action, confirm=confirm, recipient=recipient)

    @mcp.tool(annotations=ACTION)
    async def mme_armor_conversion(
        actor: Character,
        action: Annotated[Literal["add", "remove"], Field(description="Attach or detach a fitting on the worn item.")],
        kind: Annotated[Literal["milk", "living", "parasite", "dwemer"], Field(description="Choose a single fitting type.")],
        confirm: Confirm,
    ) -> dict[str, Any]:
        """Change one worn item. Unlock first. Other copies stay unchanged."""
        return await support("mme_armor_conversion", actor=actor, action=action, kind=kind, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_armor_service(
        actor: Character,
        action: Annotated[Literal["lock", "unlock", "refit", "remove"], Field(description="Remove takes special armor off. Unlock releases a timed lock and may take off a suit.")],
        confirm: Confirm,
        days: Annotated[str | None, Field(description="For lock only. Send 0.1 to 30 game days as text.")] = None,
    ) -> dict[str, Any]:
        """Help the player or one nearby ally. Check mme_armor_status three seconds after removal."""
        return await support("mme_armor_service", actor=actor, action=action, days=days, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_troubleshoot(actor: Character = "player") -> dict[str, Any]:
        """Start here for one character. Check milk, pain, soreness, movement, armor, traps and abilities without making changes."""
        return await support("mme_troubleshoot", actor=actor)

    @mcp.tool(annotations=READ)
    async def mme_compare_actors(actor: Character, other: Character) -> dict[str, Any]:
        """Compare two characters' milk, soreness and armor."""
        return await support("mme_compare_actors", actor=actor, other=other)

    @mcp.tool(annotations=READ)
    async def mme_preview_change(actor: Character, field: MaidField, value: MaidValue) -> dict[str, Any]:
        """Check limits and possible milk loss before changing a Milk Maid. Nothing changes."""
        return await support("mme_preview_change", actor=actor, field=field, value=value)

    @mcp.tool(annotations=ACTION)
    async def mme_adjust_maid(
        actor: Character, field: MaidField, value: MaidValue, confirm: Confirm
    ) -> dict[str, Any]:
        """Set one value for a registered Milk Maid. Run mme_preview_change first."""
        return await support("mme_adjust_maid", actor=actor, field=field, value=value, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_recover(actor: Character, action: RepairAction, confirm: Confirm) -> dict[str, Any]:
        """Fix one issue after mme_troubleshoot. Check mme_armor_status three seconds after requesting removal."""
        return await support("mme_recover", actor=actor, action=action, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_chest(chest: ChestRef, action: ChestAction, confirm: Confirm) -> dict[str, Any]:
        """Turn a nearby chest into a mimic or restore it. Use a disposable save and check the loot."""
        return await support("mme_chest", chest=chest, action=action, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_settings_result(ticket: SettingsTicket) -> dict[str, Any]:
        """Check the same ticket until done. Never repeat a change just because it timed out."""
        return await support("mme_settings_result", ticket=ticket)

    @mcp.tool(annotations=READ)
    async def mme_settings_preview(
        mode: SettingsMode, items: SettingsItems = None, slot: SettingsSlot = "1"
    ) -> dict[str, Any]:
        """Preview settings. Check the returned ticket with mme_settings_result."""
        return await support("mme_settings_preview", mode=mode, items=items, slot=slot)

    @mcp.tool(annotations=ACTION)
    async def mme_settings_apply(
        mode: SettingsMode, confirm: Confirm, items: SettingsItems = None, slot: SettingsSlot = "1"
    ) -> dict[str, Any]:
        """Resend the preview's mode, items and slot. Shared changes affect other saves. Check mme_settings_result for partial changes."""
        return await support("mme_settings_apply", mode=mode, confirm=confirm, items=items, slot=slot)

    return mcp


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    route = parser.add_mutually_exclusive_group(required=True)
    route.add_argument("--skyrimnet", action="store_true", help="Use the running game's local SkyrimNet server.")
    route.add_argument("--skylink", type=Path, help="Path to the SkyLink server executable or DLL.")
    options = parser.parse_args()
    if options.skylink and not options.skylink.is_file():
        parser.error("SkyLink server file not found.")
    build_server(options.skylink.resolve() if options.skylink else None).run()
