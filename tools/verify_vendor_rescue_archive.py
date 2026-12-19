"""Check the shipped vendor dialogue in each installable language plugin."""
import struct
import sys
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).parent / "localization"))
from common import fields, records


def check(data):
    rows = {}
    names = {}
    for kind, header, body in records(data):
        if kind not in (b"DIAL", b"INFO", b"GLOB", b"MESG", b"QUST"):
            continue
        form = int.from_bytes(header[12:16], "little")
        values = {}
        for tag, value, *_ in fields(body):
            values.setdefault(tag, []).append(value)
        rows[form] = values
        if b"EDID" in values:
            names[values[b"EDID"][0].rstrip(b"\0")] = form

    for editor, local_id in ((b"MME_BF_PlayerDrinksConfirm", 0x8D1),
                             (b"MME_BF_PlayerProvidesConfirm", 0x8D2)):
        form = names[editor]
        assert form & 0xffffff == local_id, editor
        assert rows[form].get(b"INAM") == [bytes(4)], editor
        assert len(rows[form].get(b"ITXT", [])) == 2, editor

    quest_names = [b"MMEExt_GroupShoutController"]
    quest_names.extend(f"MMEExt_BreastfeedingSession{i}".encode() for i in range(1, 6))
    for local_id, editor in enumerate(quest_names, 0xB10):
        form = names[editor]
        assert form & 0xffffff == local_id, editor
        assert rows[form].get(b"ANAM") == [bytes(4)], editor

    def links(row):
        return [int.from_bytes(v, "little") for v in row.get(b"TCLT", [])]

    parent = names[b"MMEExt_VendorArmorHelp"]
    children = [names[b"MMEExt_TrapArmorRemovalTopic"], names[b"MMEExt_FollowerArmorRescueTopic"]]
    opening, = [row for key, row in rows.items() if key & 0xffffff == 0x06544b]
    assert links(opening).count(parent) == 1 and not set(children).intersection(links(opening))
    menu, = [row for row in rows.values() if links(row) == children]
    assert b"VMAD" not in menu and menu.get(b"NAM1") and menu.get(b"RNAM")
    gates = menu[b"CTDA"]
    assert [(gate[0], struct.unpack_from("<H", gate, 8)[0],
             struct.unpack_from("<I", gate, 12)[0] & 0xffffff) for gate in gates] == [
        (0, 74, 0xfde), (0, 71, 0x051596), (1, 71, 0x05091d),
        (1, 71, 0x05091c), (0, 71, 0x05091e)]
    assert all(struct.unpack_from("<f", gate, 4)[0] == 1 for gate in gates)
    replies = []
    for name, action in ((b"MMEExt_TrapArmorRemoval", b"Fragment_RemoveTimedTrapArmor"),
                         (b"MMEExt_FollowerArmorRescue", b"Fragment_RescueFollowerArmor")):
        base = rows[names[name]]
        assert action in base[b"VMAD"][0]
        assert rows[names[name + b"Topic"]][b"TIFC"] == [struct.pack("<I", 3)]
        # Each profession excludes earlier trades so a merchant gets exactly one reply.
        for index, suffix in enumerate((b"", b"Alchemist", b"Mage")):
            row = rows[names[name + suffix]]
            assert row[b"VMAD"] == base[b"VMAD"] and row[b"RNAM"] == base[b"RNAM"]
            assert len(row[b"CTDA"]) == index + 1
            for pos, condition in enumerate(row[b"CTDA"]):
                expected = bytearray(gates[2 + pos])
                expected[0] = 0
                struct.pack_into("<f", expected, 4, float(pos == index))
                assert condition == expected, (name, suffix)
            line, = row[b"NAM1"]
            assert line.rstrip(bytes(1)) and line not in replies
            replies.append(line)
    return [menu[b"RNAM"][0], *replies]


if __name__ == "__main__":
    with ZipFile(sys.argv[1]) as archive:
        paths = [p for p in archive.namelist() if p.replace("\\", "/").split("/")[-1] == "MMEAlert.esp"]
        assert len(paths) == 4, paths
        versions = [check(archive.read(path)) for path in paths]
        for line in zip(*versions):
            assert len(set(line)) == 4, "missing translated rescue dialogue"
    print("PASS: player and follower rescue replies for three trades in all four languages")
