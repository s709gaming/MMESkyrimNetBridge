"""Check an already loaded game through both MCP connections. Never launch, load or save."""
import argparse
import asyncio
import json
from pathlib import Path
import time


def require(condition, message):
    if not condition:
        raise ValueError(message)


async def probe(request, route, run_regression=False):
    """Read the public catalog and stable player facts. Keep names and stats out of logs."""
    async def read(name, **args):
        started = time.monotonic()
        if name == "catalog":
            raw = await request("-", "tool_catalog", "-")
        else:
            raw = await request(name, "run_tool", json.dumps(args))
        data = json.loads(raw)
        require(isinstance(data, dict) and "error" not in data, f"{route} failed {name}")
        print(f"{route} {name} {time.monotonic() - started:.2f}s")
        return data

    catalog = await read("catalog")
    names = [item["name"] for item in catalog["tools"]]
    require(catalog["api"] == 37 and len(set(names)) == len(names) == 34,
            f"{route} expected API 37 and 34 distinct tools")
    setting = await read("mme_mcm", action="get", key="original.MilkGenValue")
    require(setting.get("key") == "original.MilkGenValue" and setting.get("current") is not None,
            f"{route} cannot read original MME settings")
    player = await read("mme_troubleshoot")
    armor = await read("mme_armor_status")
    require(player.get("id") == armor.get("id") == "00000014" and player.get("loaded") is True,
            f"{route} expected a loaded player")
    async def snapshot():
        stats = await read("mme_event_stats")
        require(stats.get("source") == "MMEExtensions.log" and stats.get("writeFailed") is False and
                type(stats.get("loggingNow")) is bool and type(stats.get("session")) is int and
                all(type(stats.get(k)) is int and stats[k] >= 0 for k in ("mmeLines", "nativeLines", "papyrusLines")) and
                stats["mmeLines"] == stats["nativeLines"] + stats["papyrusLines"] and
                isinstance(stats.get("performance"), dict) and "lastRegression" in stats,
                f"{route} incomplete native diagnostics")
        return stats

    before = await snapshot()
    total = native = None
    if run_regression:
        result = await read("mme_regression", confirm=True)
        total = result.get("total")
        require(result.get("stage") == "passed" and result.get("failed") == 0 and
                type(total) is int and total > 0 and result.get("passed") == total,
                f"{route} missing or failed checks. Check Dev Quick Start and Diagnostic Logging.")
        after = await snapshot()
        require(before["session"] == after["session"] and before["loggingNow"] == after["loggingNow"],
                f"{route} changed sessions or logging state during regression")
        if not before["loggingNow"]:
            require(before["mmeLines"] == after["mmeLines"] and before["performance"] == after["performance"],
                    f"{route} recorded routine activity with logging off")
        last = after["lastRegression"]
        require(isinstance(last, dict) and type(last.get("run")) is int and last["run"] > 0 and
                last["run"] != (before["lastRegression"] or {}).get("run") and
                last.get("passed") == total and last.get("failed") == 0 and last.get("failures") == [] and
                type(last.get("nativePassed")) is int and 0 < last["nativePassed"] < total and
                last.get("nativeFailed") == 0 and type(last.get("elapsedMs")) is int and last["elapsedMs"] >= 0,
                f"{route} stale or incomplete native test result")
        native = last["nativePassed"]
        print(f"{route} passed {total} in-game checks including {native} native in {last['elapsedMs']} ms")
    return catalog, setting["current"], total, native, before["loggingNow"], before["session"]


async def check_both(connect, skylink, run_regression):
    results = []
    for route, server in (("SkyLink", skylink), ("SkyrimNet", None)):
        async with asyncio.timeout(90), connect(server) as request:
            results.append(await probe(request, route, run_regression))
    for label, first, second in zip(("tool catalog", "setting", "test count", "native count", "logging state", "session"), *results):
        require(first == second, f"SkyLink and SkyrimNet disagree on {label}")
    print("PASS: both connections agree")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skylink", required=True, type=Path, help="SkyLink server DLL or executable")
    parser.add_argument("--disposable-regression", action="store_true",
                        help="Also run the in-game suite on each route. Use a disposable save with Dev Quick Start.")
    args = parser.parse_args()
    if not args.skylink.is_file():
        parser.error("SkyLink server not found")
    from mme_mcm import connect
    asyncio.run(check_both(connect, args.skylink.resolve(), args.disposable_regression))
