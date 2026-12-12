"""Optional developer tools for the MME menu. Choose one game connection at startup."""
import argparse
import asyncio
import json
import secrets
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any

from mcp import ClientSession, StdioServerParameters
from mcp.client.sse import sse_client
from mcp.client.stdio import stdio_client
from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations

QUEST = {"quest_editor_id": "MMEAlertDebugQuest", "script_name": "MMEAlertsMCM"}
ERRORS = {
    "unknown_key": "Unknown MME setting. List the available settings first.",
    "unknown_operation": "This version of MME does not support that request.",
    "invalid": "Invalid choice. Check the allowed values for this setting.",
    "save_failed": "MME could not save the change. Check the settings file.",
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
    for delay in (0.08, 0.15, 0.3, 0.6, 1.2):
        await asyncio.sleep(delay)
        reply = await call(session, "get_quest_property_value", **QUEST, property_name="MMESettingReply")
        number, _, answer = reply["value"].partition("|")
        if number == token:
            return answer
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


def unpack(key, description):
    # Papyrus may return the same word in different capitalization.
    kind, current, default, help_text, *choices = description.split("|")
    if not choices:
        raise ValueError("Incomplete setting information. Check the installed MME version.")
    def canonical(value):
        return next((c for c in choices if c.casefold() == value.casefold()), value)
    return dict(key=key, description=help_text, type=kind, choices=choices,
                current=canonical(current), default=canonical(default))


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
    async def mme_list_settings() -> list[dict[str, Any]]:
        """Show the available MME menu settings, current values and choices. Changes nothing."""
        async with menu() as request:
            keys = (await request("-", "list")).split("|")
            return [unpack(k, await request(k, "describe")) for k in keys]

    @mcp.tool(annotations=READ)
    async def mme_get_setting(key: str) -> dict[str, Any]:
        """Read one MME setting by its listed key, including when it applies and the allowed values."""
        async with menu() as request:
            return unpack(key, await request(key, "describe"))

    @mcp.tool(annotations=WRITE)
    async def mme_set_setting(key: str, value: str) -> dict[str, Any]:
        """Save one listed MME choice and verify it. Use text, such as On, Random or 25. Reopen the menu to see changes."""
        async with menu() as request:
            accepted = await request(key, "set", value)
            current = await request(key, "get")
            if accepted.casefold() != current.casefold() or current.casefold() != value.casefold():
                raise RuntimeError("The game reports a different value. Read the setting before retrying.")
            return dict(key=key, current=current, verified=True)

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
