"""Optional developer tools for the MME menu. Choose one game connection at startup."""
import argparse
import asyncio
import json
import re
import secrets
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any, Literal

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
    "general.enableostimbreastfeeding", "body.enablemilkfullnessidles", "body.enablemilkleaks",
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
    if kind.casefold() == "original":
        details["scope"] = "current save"
    if note := NOTES.get(key.casefold()):
        details["note"] = note
    if rule in ERRORS:
        details["reason"] = ERRORS[rule]
        choices = []
    elif rule == "range":
        _, minimum, maximum, step, unit = choices
        details.update(minimum=float(minimum), maximum=float(maximum), step=float(step), unit=unit,
                       scope="current save" if kind.casefold() == "original" else "settings file")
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


def build_server(server):
    mcp = FastMCP("MME Settings")
    lock = asyncio.Lock()

    @asynccontextmanager
    async def menu():
        # SkyrimNet has one reply per quest. Keep a change and its readback together.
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
    async def mme_status(include_cooldowns: bool = False, include_features: bool = False) -> dict[str, Any]:
        """Check MME, installed frameworks, production and free NPC slots. Optionally include add-on and switch checks or SkyrimNet action cooldowns in real seconds."""
        async with menu() as request:
            result = health(fields(await request("-", "status")))
            if include_features:
                result["features"] = fields(await request("-", "features"))
            if include_cooldowns:
                result["cooldowns"] = fields(await request("-", "cooldowns"))
            return result

    @mcp.tool(annotations=READ)
    async def mme_diagnostics() -> dict[str, Any]:
        """Run a quick MME health check. Writes one MME trace only if Papyrus Logging is on. Makes no repairs."""
        async with menu() as request:
            return health(fields(await request("-", "check")))

    @mcp.tool(annotations=ACTION)
    async def mme_bug_report() -> dict[str, Any]:
        """On request, export the full Papyrus log locally and return its path. Replaces the previous MME report. Enable logging and reproduce first. Review for private details before sharing. Nothing is sent."""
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
        """Inspect the current MME mimic or worm, its actor, stage, release and blockers. Idle means no active encounter. Use mme_event_stats for past failures. Makes no repairs."""
        async with menu() as request:
            return fields(await request("-", "trap_status"))

    @mcp.tool(annotations=READ)
    async def mme_armor_status(actor: str = "player") -> dict[str, Any]:
        """Check chest armor recognition, timed lock in game days and protection from dungeon trap stripping. Use player or an eight-digit actor reference ID. No equipment changes."""
        key = reference(actor)
        async with menu() as request:
            return fields(await request(key, "armor_status"))

    @mcp.tool(annotations=READ)
    async def mme_event_stats() -> dict[str, Any]:
        """Count logged MME stack frames, armor bursts and trap failures in the last 1 MiB of this PC's Skyrim SE Papyrus log. The log may be old or incomplete. For live script stacks use SkyLink stack_report."""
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
    async def mme_roster(group: Literal["maids", "slaves", "nearby"] = "maids", offset: int = 0) -> dict[str, Any]:
        """List registered actors by reference ID. Nearby lists loaded Milk Maids within 2000 game units, excluding the player. Use next as offset."""
        if offset < 0 or offset > 2_147_483_647:
            raise ValueError("Use zero or the next offset returned by mme_roster.")
        async with menu() as request:
            items = dict(pair.split("=", 1) for pair in (await request(group, "roster", str(offset))).split("|"))
            count = int(items.pop("count"))
            following = int(items.pop("next"))
            return dict(group=group, count=count, next=None if following < 0 else following,
                        actors=[dict(id=hex_id(k), name=v) for k, v in items.items()])

    @mcp.tool(annotations=READ)
    async def mme_actor_status(actor: str = "player",
                               detail: Literal["overview", "inventory", "progress", "production", "effects"] = "overview",
                               recipient: str | None = None, request_id: str | None = None) -> dict[str, Any]:
        """Inspect player or an eight-digit actor reference. Inventory previews a drink for the owner or recipient. Pass request_id alone with actor to check an action. Unknown never means success."""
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
    async def mme_check_action(actor: str, action: Literal["self_milk", "create_maid"]) -> dict[str, Any]:
        """Check a nearby adult actor without changing the game. Use player or an eight-digit reference. Ready gives a requestId for that actor and action. Checking does not reserve a slot."""
        async with menu() as request:
            return outcome(await request(reference(actor), "action_check", action))

    @mcp.tool(annotations=ACTION)
    async def mme_request_action(actor: str, action: Literal["self_milk", "create_maid"],
                                 request_id: str) -> dict[str, Any]:
        """Only on explicit request, start self-milking or normal Milk Maid registration. Use requestId from mme_check_action. Creation can change a save and may prompt in game. Check mme_actor_status with the same actor and request_id before any retry."""
        key = reference(actor)
        token = receipt(request_id)
        async with menu() as request:
            try:
                return outcome(await request(key, action, token))
            except TimeoutError as exc:
                raise TimeoutError(f"Delivery uncertain. Check mme_actor_status for {actor} with request_id {token}.") from exc

    @mcp.tool(annotations=READ)
    async def mme_scene_check(source: str, drinker: str) -> dict[str, Any]:
        """Check breastfeeding without starting it. Give the Milk Maid first and the drinker second. Use player or eight-digit actor references. Ready returns a requestId for this pair, framework and preference."""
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
    async def mme_scene_start(request_id: str) -> dict[str, Any]:
        """Only on explicit request, start breastfeeding with the pair from mme_scene_check. Milk can transfer. Accepted means waiting for startup. Follow with mme_scene_status using the same request_id."""
        return await scene_request("scene_start", request_id)

    @mcp.tool(annotations=READ)
    async def mme_scene_status(request_id: str) -> dict[str, Any]:
        """Read the framework stage, selected pose and change in the feeder's milk. Completion alone cannot confirm movement. Use mme_scene_diagnostics during playback. Unknown means no matching record. Loading a save or starting another scene can replace the record."""
        return await scene_request("scene_status", request_id)

    @mcp.tool(annotations=READ)
    async def mme_scene_diagnostics(request_id: str) -> dict[str, Any]:
        """Check a scene ID from mme_scene_check. Before starting, inspect the chosen pose's files. During playback, sample both actors' current clips. A match cannot confirm alignment. Use on demand."""
        return await scene_request("scene_diagnostics", request_id)

    @mcp.tool(annotations=ACTION)
    async def mme_scene_cancel(request_id: str) -> dict[str, Any]:
        """Only on explicit request, stop this tool's matching scene. Check status again if cancellation is pending. Milk already transferred is not restored."""
        return await scene_request("scene_cancel", request_id)

    @mcp.tool(annotations=ACTION)
    async def mme_regression() -> dict[str, Any]:
        """Use a disposable test save with Dev Quick Start already enabled. Run MME's in-game checks once and return pass and failure counts. This tool never enables Dev Quick Start or plays scenes."""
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
    async def mme_list_settings(page: Literal["quick", "general", "drinking", "body", "arousal", "armor", "effects", "reactions", "traps", "skyrimnet", "original"] = "quick", search: str = "") -> list[dict[str, Any]]:
        """Browse MCM controls. Search by words such as milk production across all pages, or narrow by page. Check live limits and optional add-ons with mme_get_setting."""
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
    async def mme_get_setting(key: str) -> dict[str, Any]:
        """Read one listed key. Check writable, allowed choices or current slider limits, step and unit before a change."""
        async with menu() as request:
            return unpack(key, await request(setting_key(key), "describe"))

    @mcp.tool(annotations=WRITE)
    async def mme_set_setting(key: str, value: str) -> dict[str, Any]:
        """Change one MCM setting and verify it. Send a listed choice or number as text without units, such as "On" or "25". Save the game to keep original settings and General's Production, Speed, Duration or Prices. Other changes go to a shared settings file and can affect other saves even if you quit without saving. Reopen the menu to see changes."""
        async with menu() as request:
            return await save(request, key, value)

    async def support(name, **options):
        # Keep validation, confirmation and recovery in the same game code as direct clients.
        args = {key: value for key, value in options.items() if value is not None}
        async with menu() as request:
            return json.loads(await request(name, "run_tool", json.dumps(args, separators=(",", ":"))))

    @mcp.tool(annotations=READ)
    async def mme_troubleshoot(actor: str = "player") -> dict[str, Any]:
        """Inspect one character. Check roster, milk, pain, soreness, movement, armor, trap and missing abilities before choosing a repair."""
        return await support("mme_troubleshoot", actor=actor)

    @mcp.tool(annotations=READ)
    async def mme_compare_actors(actor: str, other: str) -> dict[str, Any]:
        """Compare two characters without changing either."""
        return await support("mme_compare_actors", actor=actor, other=other)

    @mcp.tool(annotations=READ)
    async def mme_preview_change(actor: str, field: str, value: str) -> dict[str, Any]:
        """Preview mme_adjust_maid first. Use text for values. Check limits, possible lost milk and level effects."""
        return await support("mme_preview_change", actor=actor, field=field, value=value)

    @mcp.tool(annotations=ACTION)
    async def mme_adjust_maid(actor: str, field: str, value: str, confirm: bool) -> dict[str, Any]:
        """Set level, progress, milk, percent, lactacid, pain, soreness (1 healthy to 4), generation, base, scale or mode (Manual or Auto). One registered Maid. Preview first."""
        return await support("mme_adjust_maid", actor=actor, field=field, value=value, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_recover(actor: str, action: str, confirm: bool) -> dict[str, Any]:
        """One actor. Use unlock, armor, refresh, exhaustion, relief, trap, or visuals. Player only: shout, forget, reverse, penalties. Inspect first. Check queued results again."""
        return await support("mme_recover", actor=actor, action=action, confirm=confirm)

    @mcp.tool(annotations=ACTION)
    async def mme_chest(chest: str, action: str, confirm: bool) -> dict[str, Any]:
        """Developer test. Use a nearby ordinary chest reference with transform, or an idle MME mimic reference with restore. Changes the save. Check loot."""
        return await support("mme_chest", chest=chest, action=action, confirm=confirm)

    @mcp.tool(annotations=READ)
    async def mme_settings_result(ticket: str) -> dict[str, Any]:
        """Read the latest settings job. While running, wait and check the same ticket. Never repeat the write after a timeout."""
        return await support("mme_settings_result", ticket=ticket)

    @mcp.tool(annotations=READ)
    async def mme_settings_preview(mode: str, items: str | None = None, slot: str = "1") -> dict[str, Any]:
        """Preview batch (key=value,key=value), defaults or capture (comma-separated keys or page), restore (slot 1-5), undo, or preset (quiet, gentle, standard). Compare current to proposed values. Check the ticket with mme_settings_result."""
        return await support("mme_settings_preview", mode=mode, items=items, slot=slot)

    @mcp.tool(annotations=ACTION)
    async def mme_settings_apply(mode: str, confirm: bool, items: str | None = None, slot: str = "1") -> dict[str, Any]:
        """Apply a reviewed settings preview. Capture replaces a save-local slot. Undo covers only the last group change. Shared settings affect other saves. Check the ticket with mme_settings_result. Inspect partial results."""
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
