"""Build the page index from visible MCM rows. A shared menu handler grants write access."""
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
    "MilkLeakOptions": "body",
    "ArousalPage": "arousal",
    "ArmorPage": "armor",
    "ArmorEffectsPage": "effects",
    "ArmorThoughtsPage": "reactions",
    "TrapsPage": "traps",
    "SkyrimNetPage": "skyrimnet",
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
            kind = "toggle" if widget == "Toggle" else number.lower()
            groups[page].append((field, kind, default, label))
    return groups


def generate(menu):
    keys = re.findall(r'ToggleMenuSwitch\(option, "([\w.]+)"\)', menu)
    remaining = set(keys)
    groups = inventory(menu)
    lines = ['; Generated from the menu by tools/build_mcm_catalog.py.',
             'String Function Pages() Global', '    Return "' + '|'.join(groups) + '"', 'EndFunction', '',
             'String Function Page(String section) Global']
    for index, (section, rows) in enumerate(groups.items()):
        lines.append('    ' + ('ElseIf' if index else 'If') + ' section == "' + section + '"')
        codes = []
        for field, kind, default, label in rows:
            key = section + '.' + field
            if key in remaining:
                if kind != "toggle" or default not in ("1", "0"):
                    raise ValueError(key)
                remaining.remove(key)
                kind = "switch"
            codes.append('~'.join((field, kind, default, label)))
        for i in range(0, len(codes), 5):
            prefix = 'String entries = "' if not i else 'entries += "|'
            lines.append('        ' + prefix + '|'.join(codes[i:i + 5]) + '"')
        lines.append('        Return entries')
    if remaining or len(keys) != len(set(keys)):
        raise ValueError(f"Menu switch without a unique row: {remaining}")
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
