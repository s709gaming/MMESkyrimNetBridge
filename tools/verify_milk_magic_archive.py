"""Resolve the actual ZIP's installer rules, including opt-out and backend conflicts."""
from functools import lru_cache
from itertools import product
from pathlib import PurePosixPath
from xml.etree import ElementTree
from zipfile import ZipFile
import json
import sys

MAGIC = "fomod/choices/milk-magic/"
BUNDLE = "SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/"
ACTIONS = {"actions/mme" + name + ".yaml" for name in
           ("playfulmilkspray", "requestmilkaid", "requestmilkburst", "requestmilkspray")}


def matches(node, flags, files):
    if node.tag == "flagDependency":
        return flags.get(node.get("flag")) == node.get("value")
    if node.tag == "fileDependency":
        return files.get(node.get("file"), "Missing") == node.get("state")
    if node.tag != "dependencies":
        raise ValueError(f"Unsupported installer condition {node.tag}")
    combine = any if node.get("operator") == "Or" else all
    return combine(matches(child, flags, files) for child in node)


class Installer:
    def __init__(self, archive):
        self.root = ElementTree.fromstring(archive.read("fomod/ModuleConfig.xml"))
        self.index = {n.casefold(): n for n in archive.namelist() if not n.endswith("/")}
        self.groups = {g.get("name"): g.findall("plugins/plugin") for g in self.root.iter("group")}
        self.folders = {}

    def resolve(self, selected, files):
        flags = {}
        rules = list(self.root.find("requiredInstallFiles"))
        choices = {p.get("name"): p for p in self.root.iter("plugin")}
        for name in selected:
            plugin = choices[name]
            flags.update({f.get("name"): f.text for f in plugin.findall("conditionFlags/flag")})
            rules.extend(plugin.findall("files/*"))
        for pattern in self.root.findall("conditionalFileInstalls/patterns/pattern"):
            if matches(pattern.find("dependencies"), flags, files):
                rules.extend(pattern.find("files"))

        # Ascending priorities match FOMOD overwrite order. Paths on Windows
        # are case-insensitive even if the authors used different casing.
        winners = {}
        for rule in sorted(rules, key=lambda x: int(x.get("priority", 0))):
            source = rule.get("source").replace("\\", "/").strip("/").casefold()
            dest = rule.get("destination", "").replace("\\", "/").strip("/")
            if rule.tag == "file":
                winners[dest.casefold()] = (dest, self.index[source])
            else:
                prefix = source + "/"
                if prefix not in self.folders:
                    self.folders[prefix] = [n for k, n in self.index.items() if k.startswith(prefix)]
                for member in self.folders[prefix]:
                    target = (dest + "/" + member[len(prefix):]).lstrip("/")
                    winners[target.casefold()] = (target, member)
        return winners


def require(ok, detail):
    if not ok:
        raise ValueError(f"Milk Magic installer mismatch: {detail}")


def verify(archive):
    install = Installer(archive)
    read = lru_cache(maxsize=128)(archive.read)

    @lru_cache(maxsize=8)
    def bindings(path):
        return read(path).lower()

    for path in install.index:
        require(PurePosixPath(path).stem not in {"mmespraylab", "mmespraytests", "mmebottlelab"}, path)
        if path.endswith(".psc") and PurePosixPath(path).stem.startswith("mme") and not path.endswith("/mmelog.psc"):
            require(b"debug.trace(" not in read(install.index[path]).lower(), (path, "bypasses shared writer"))
    spell_files = [n for n in install.index if n.startswith(MAGIC + "core/")]
    for suffix, expected in {".esp": 1, ".wav": 8, ".hkx": 762, ".dds": 2, ".nif": 9, ".yaml": 4}.items():
        require(sum(n.endswith(suffix) for n in spell_files) == expected, f"spell assets {suffix}")
    require(not any(n.endswith((".dll", ".pdb", ".log", ".pas", ".tmp")) for n in spell_files),
            "unexpected build or diagnostic file")
    first = MAGIC + "core/meshes/actors/character/_1stperson/animations/openanimationreplacer/mme_milksprayfirstperson/"
    for group, clips in {"playerleft": 68, "playerright": 65, "playerboth": 75,
                         "drawleft": 5, "drawright": 5, "drawboth": 7}.items():
        folder = first + group + "/"
        require(folder + "config.json" in install.index, folder)
        require(sum(n.startswith(folder) and n.endswith(".hkx") for n in spell_files) == clips, folder)
    base = json.loads(read(install.index[(BUNDLE + "manifest.json").casefold()]))
    existing = {x["file"] for x in base["invocation"]["actions"]}
    frameworks = install.groups["Animation Framework Setup"]
    languages = install.groups["In-game language"]
    require((len(frameworks), len(languages)) == (3, 4), "framework/language coverage")
    count = 0
    for backend, language, magic, roster, hud in product(frameworks, languages, *([(False, True)] * 3)):
        selected = [backend.get("name"), language.get("name"), "Vanilla — Keep My Settings"]
        if magic:
            selected.append("Milk Magic")
        if hud:
            selected.append("Player Milk Bar")
        if roster:
            selected.append("Milk Maid Dashboard (Magelight UI)")
        files = install.resolve(selected, {"MilkModNEW.esp": "Active"})
        ostim = backend.find("conditionFlags/flag[@name='mmeNoSexLab']").text == "true"
        locale = language.findtext("conditionFlags/flag[@name='mmeLanguage']", "en")
        context = str(selected)

        def data(key):
            return read(files[key.casefold()][1])

        for asset in ("mme extensions - player milk bar.esp", "interface/exported/widgets/mmeextensions/playermilkbar.swf",
                      "scripts/mmeplayermilkbar.pex", "scripts/mmeplayermilkbarmath.pex",
                      "scripts/mmeplayermilkbartests.pex"):
            require((asset in files) == hud, (context, asset))
        runner = data("Scripts/MMERegressionTests.pex").lower()
        require((b"mmeplayermilkbartests" in runner) == hud, (context, "HUD regression coverage"))
        require(b"mmenativetests" in runner and b"runnativeregression" in data("Scripts/MMENativeTests.pex").lower(),
                (context, "native regression coverage"))
        native_api = bindings(files["scripts/mmeextensionsnative.pex"][1])
        plugin = bindings(files["skse/plugins/mmeextensions.dll"][1])
        for binding in (b"writediagnostic", b"diagnosticstats", b"beginnativeregression", b"runnativeregression",
                        b"finishnativeregression", b"milkcastingready", b"milkcastready", b"milkneedsaid", b"milkvolleylimit",
                        b"startmilkvolley", b"milkvolleyresult", b"aimmilkstream", b"milkspellpower"):
            require(binding in native_api and binding in plugin, (context, binding))
        menu = data("Scripts/MMEAlertsMCM.pex")
        require(all(key in menu for key in (b"playerMilkBarX", b"playerMilkBarY")) == (magic or hud), (context, "HUD offsets"))
        if magic:
            settings = data("Scripts/MMESpraySettings.pex")
            for key in (b"blastSpeed", b"ammoMode", b"milkBudget", b"npcJetInterval", b"sprayCharacterPower",
                        b"blastCharacterPower", b"npcSprayCharacterPower", b"npcBlastCharacterPower"):
                require(key in settings, (context, key))
            require(b"milkspellpower" in settings.lower(), (context, "spell preview"))
            require(b"Power per Character Level" in menu and b"Milk Maid Level Bonus" in menu, (context, "spell power sliders"))
            require(b"Shot Interval" in menu and b"{2} seconds" in menu, (context, "NPC Jet interval"))
            require(b"Ammo Mode" in menu and b"Milk Budget" in menu and b"Progressive" in menu, (context, "NPC ammo menu"))
            control = data("Scripts/MMESprayControl.pex").lower()
            for binding in (b"milkvolleylimit", b"startmilkvolley", b"milkvolleyresult", b"aimmilkstream", b"milkspellpower"):
                require(binding in control, (context, binding))
            spells = data("MMESprayTest.esp")
            require(spells.count(b"MMEMilkLanceHit") == 2, (context, "projectile impacts"))
            require(spells.count(b"FULL\x09\x00Milk Jet\x00") == 4, (context, "Milk Jet spells and effects"))
            require(b"Milk Jet - Player" in menu and b"Milk Jet - NPCs" in menu, (context, "Milk Jet menus"))
        require(("mmespraytest.esp" in files) == magic, context)
        require(("scripts/mmemaidrosterui.pex" in files) == roster, context)
        require(("scripts/mmespraycontrol.pex" in files) == magic, context)
        mesh = "meshes/mami/mmelance.nif"
        mist = "textures/mmeextensions/milkjetmist.dds"
        require((mesh in files) == magic and (mist in files) == magic, (context, "Jet assets"))
        if magic:
            require(mist.replace("/", "\\").encode() in data(mesh).lower() and data(mist).startswith(b"DDS "),
                    (context, "Jet mist texture"))
        first_person = first.removeprefix(MAGIC + "core/")
        require(sum(key.startswith(first_person) and key.endswith(".hkx") for key in files) == (225 if magic else 0),
                (context, "first-person clips"))
        if magic:
            for script in ("mmespraycontrol", "mmeextensionsnative"):
                require(b"nextsprayframe" in data(f"scripts/{script}.pex").lower(), (context, script))
        require(any(origin.startswith(MAGIC) for _, origin in files.values()) == magic, context)
        for name, marker in [("MMEAlertsMCM", b"MMESpraySettings"),
                             ("MMEAlertsController", b"MMERequestMilkAid"),
                             ("MMEAlertsSkyrimNet", b"SprayOutcome")]:
            for key in ("Source/Scripts/" + name + ".psc", "Scripts/" + name + ".pex"):
                require((marker.lower() in data(key).lower()) == magic, (context, key))
                require(("/ostim-only/" in files[key.casefold()][1]) == (ostim and name != "MMEAlertsMCM"),
                        (context, key))
        if roster:
            require((b"mmesprayroster" in data("Scripts/MMEMaidRosterUI.pex").lower()) == magic, context)
            require((b"spray_on" in data("Magelight/mmeextensions/views/roster/index.html")) == magic, context)
        if locale != "en":
            dictionary = data(f"SKSE/Plugins/StorageUtilData/MMEAlerts/Localization/{locale}.json")
            strings = json.loads(dictionary)["strings"]
            require(bool(strings.get("Milk Magic")) == magic, (context, locale))
            if magic:
                for key in ("Ammo Mode", "Milk Budget", "Conservative", "Progressive", "Ammo Only", "Budget Only", "Unlimited",
                            "Shot Interval", "{2} seconds", "Power per Character Level", "Milk Maid Level Bonus"):
                    require(strings.get(key), (context, locale, key))
        for prompt in ("submodules/user_final_instructions/0790_mme_spray.prompt",
                       "components/context/component_recent_events.prompt"):
            key = (BUNDLE + "prompts/" + prompt).casefold()
            require((key in files) == magic, (context, prompt))
        manifest = json.loads(data(BUNDLE + "manifest.json"))
        declared = {x["file"] for x in manifest["invocation"]["actions"]}
        require(declared == (existing | ACTIONS if magic else existing), (context, "action manifest"))
        for action in ACTIONS:
            require((action in declared) == magic and ((BUNDLE + action).casefold() in files) == magic,
                    (context, action))
        if magic:
            for name, (_, member) in files.items():
                if member.startswith(MAGIC) and name.endswith(".psc"):
                    key = "scripts/" + PurePosixPath(name).stem + ".pex"
                    require(key in files and files[key][1].split("/")[3] == member.split("/")[3], key)
        count += 1
    print(f"PASS: {count} spell, framework, dashboard, HUD and language combinations in release ZIP")


if __name__ == "__main__":
    with ZipFile(sys.argv[1]) as candidate:
        verify(candidate)
