"""Resolve developer inputs for package tools and standalone checks."""
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def input_root(variable, candidates, marker):
    configured = os.environ.get(variable)
    for base in ([Path(configured)] if configured else candidates):
        if (base / marker).is_file():
            return base.resolve()
    raise FileNotFoundError(f"Set {variable} to a folder containing {marker}")


def game_root():
    return input_root("MME_GAME_ROOT", [
        ROOT.parent / "MME-Framework-Lab/Skyrim Special Edition",
        Path("E:/Steam/steamapps/common/Skyrim Special Edition"),
    ], "Papyrus Compiler/PapyrusAssembler.exe")


def mo2_root():
    return input_root("MME_MO2_ROOT", [
        ROOT.parent / "MME-Framework-Lab",
        Path(os.environ.get("LOCALAPPDATA", "")) / "ModOrganizer/VortexToMO2",
    ], "mods/Milk-Mod-Economy-Scripts-20220522.7z/MilkModNEW.esp")


def assembler():
    return game_root() / "Papyrus Compiler/PapyrusAssembler.exe"


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("input", choices=("game", "mo2", "assembler"))
    name = parser.parse_args().input
    print({"game": game_root, "mo2": mo2_root, "assembler": assembler}[name]())
