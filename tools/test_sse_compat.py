"""Check the files players actually get, including upgrades with the patch disabled."""
from itertools import product
from pathlib import Path
import struct
import sys
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from build_paths import mo2_root
from build_sse_compat import BASE, HF, MAIN, OSTIM, PUMPS, PRIVATE, SHARED, convert
from test_body_display_records import fields, records

ROOT = Path(__file__).resolve().parents[1]
ORIGINAL = mo2_root() / 'mods/Milk-Mod-Economy-Scripts-20220522.7z'


def headers(data, se, start=0, end=None):
    end = len(data) if end is None else end
    while start < end:
        sig, size = struct.unpack_from('<4sI', data, start)
        group = sig == b'GRUP'
        stop = start + size + (0 if group else 24)
        assert start + 24 <= stop <= end
        if se and not group:
            assert struct.unpack_from('<H', data, start + 20)[0] == 44
        # Compare record identity, flags, order, group labels and timestamps.
        yield sig, data[start + 8:start + 20], data[start + (20 if group else 22):start + 24]
        if group:
            yield from headers(data, se, start + 24, stop)
        start = stop
    assert start == end


def check_plugin(key, original, result):
    assert result == convert(key, original), key
    assert result[30:34] == struct.pack('<f', 1.7)
    assert list(headers(original, False)) == list(headers(result, True))
    changes = 0
    for old, new in zip(records(original), records(result), strict=True):
        assert old[:2] == new[:2]
        if old[2] == new[2]:
            continue
        for (a, before), (b, after) in zip(fields(old[2]), fields(new[2]), strict=True):
            assert a == b
            if before == after:
                continue
            if key == PUMPS:
                assert (old[0], a) == (b'STAT', b'DNAM') and after == before + bytes(4)
            else:
                assert old[:2] == (b'ARMO', 0x7e3bb) and a == b'MOD2'
                assert before == SHARED and after == PRIVATE
            changes += 1
    assert changes == (10 if key == PUMPS else int(key != HF)), key


def applies(node, flags, files):
    if node.tag == 'flagDependency':
        return flags.get(node.get('flag')) == node.get('value')
    if node.tag == 'fileDependency':
        return files.get(node.get('file'), 'Missing') == node.get('state')
    assert node.tag == 'dependencies'
    return (any if node.get('operator') == 'Or' else all)(applies(child, flags, files) for child in node)


def selection(root, backend, files, opted_out=False):
    option = root.find(".//flag[@name='mmeSSE']/../..")
    flags = {f.get('name'): f.text for f in backend.findall('conditionFlags/flag')}
    kind = option.find('typeDescriptor/dependencyType')
    enabled = next((p.find('type').get('name') for p in kind.findall('patterns/pattern')
                    if applies(p.find('dependencies'), flags, files)), kind.find('defaultType').get('name'))
    selected = []
    if enabled == 'Recommended' and not opted_out:
        flags.update({f.get('name'): f.text for f in option.findall('conditionFlags/flag')})
        selected.extend(option.findall('files/*'))
    for pattern in root.findall('conditionalFileInstalls/patterns/pattern'):
        if applies(pattern.find('dependencies'), flags, files):
            selected.extend(pattern.findall('files/*'))
    files_by_source = {}
    for entry in selected:
        source = entry.get('source')
        if source.startswith(BASE):
            assert source not in files_by_source and int(entry.get('priority')) == 50
            files_by_source[source] = entry.get('destination')
    return files_by_source


def check_archive(path):
    with ZipFile(path) as z:
        root = ET.fromstring(z.read('fomod/ModuleConfig.xml'))
        for key in (MAIN, OSTIM, PUMPS, HF):
            original = z.read('fomod/choices/' + OSTIM) if key == OSTIM else (ORIGINAL / key).read_bytes()
            check_plugin(key, original, z.read(BASE + key))
        try:
            convert(MAIN, (ORIGINAL / MAIN).read_bytes() + b'changed')
        except ValueError:
            pass
        else:
            raise AssertionError('Unexpected input accepted')
        meshes = [k for k in z.namelist() if k.startswith(BASE) and k.endswith('.nif')]
        assert {k.removeprefix(BASE) for k in meshes} == {
            'main/meshes/armor/manga/m/milkcuirass_0.nif',
            'main/meshes/armor/manga/m/milkcuirass_1.nif',
            'main/meshes/' + PRIVATE[:-1].decode().replace('\\', '/'),
            'pumps/meshes/clutter/Signage/MME/MME_milksign.nif',
        }
        for name in meshes:
            data = z.read(name)
            assert data == (ROOT / name).read_bytes() and struct.unpack_from('<I', data, 52)[0] == 100
        assert {k for k in z.namelist() if k.startswith(BASE) and not k.endswith('/')} == (
            set(meshes) | {BASE + k for k in (MAIN, OSTIM, HF, PUMPS)})
        option = root.find(".//flag[@name='mmeSSE']/../..")
        assert option.find('typeDescriptor/dependencyType/defaultType').get('name') == 'NotUsable'
        group = root.find(".//group[@name='Milk Mod Economy'][@type='SelectAny']")
        assert group.findall("plugins/plugin") == [option]
        assert option.find("typeDescriptor/dependencyType/patterns/pattern/type").get("name") == "Recommended"
        assert not any(f.get('source', '').startswith(BASE) for f in root.find('requiredInstallFiles'))
        assert root.find("requiredInstallFiles/folder[@source='Scripts']") is not None
        for source in (ROOT / 'Source/MMECompatibilityOverrides').glob('*.psc'):
            assert z.read('Scripts/' + source.stem + '.pex')
        backends = root.findall(".//group[@name='Animation backend']/plugins/plugin")
        assert len(backends) == 3
        fallback = [item for backend in backends for item in backend.findall('files/file')
                    if item.get('destination') == MAIN]
        assert len(fallback) == 1 and int(fallback[0].get('priority')) == 40
        assert fallback[0].get('source').replace('\\', '/') == 'fomod/choices/' + OSTIM
        count = 0
        states = ['Active', 'Inactive', 'Missing']
        for backend, main, hf, pumps, off in product(backends, states, states, states, (True, False)):
            ostim = backend.get('name').startswith('OStim-only')
            expected = {}
            if not off and (main == 'Active' or (ostim and main == 'Inactive')):
                expected[BASE + (OSTIM if ostim else MAIN)] = MAIN
                expected[BASE + 'main/meshes'] = 'meshes'
                if hf == 'Active':
                    expected[BASE + HF] = HF
                if pumps == 'Active':
                    expected[BASE + PUMPS] = PUMPS
                    expected[BASE + 'pumps/meshes'] = 'meshes'
            actual = selection(root, backend, {MAIN: main, HF: hf, PUMPS: pumps}, off)
            assert actual == expected, (actual, expected)
            count += 1
        print('PASS: four SE plugins, four meshes and', count, 'installer combinations')


if __name__ == '__main__':
    check_archive(sys.argv[1] if len(sys.argv) > 1 else ROOT / 'dist/MME Extensions.zip')
