"""Check installer references and the core Papyrus files in the release ZIP."""
from pathlib import Path
import sys
import zipfile
import xml.etree.ElementTree as ET


def verify_core_scripts(archive, project):
    # Discover scripts independently of the builder's list. Optional choices
    # and compiler shims live outside these two directories.
    pairs = 0
    errors = []
    for folder in ("Source/Scripts", "Source/MMECompatibilityOverrides"):
        sources = sorted((project / folder).glob("*.psc"))
        if not sources:
            raise ValueError(f"No core sources in {folder}")
        for source in sources:
            compiled = f"Scripts/{source.stem}.pex"
            for name, local in ((f"Source/Scripts/{source.name}", source), (compiled, project / compiled)):
                try:
                    payload = archive.read(name)
                except KeyError:
                    errors.append(f"missing {name}")
                    continue
                if not local.is_file():
                    errors.append(f"missing build input {name}")
                elif not payload or payload != local.read_bytes():
                    errors.append(f"stale or empty {name}")
            pairs += 1
    if errors:
        raise ValueError("Core Papyrus archive mismatch: " + ", ".join(errors))
    return pairs


def verify(path):
    with zipfile.ZipFile(path) as archive:
        names = {name.replace('\\', '/').casefold() for name in archive.namelist()}
        config = next(name for name in archive.namelist()
                      if name.replace('\\', '/').casefold() == 'fomod/moduleconfig.xml')
        root = ET.fromstring(archive.read(config))
        missing = []
        for element in root.iter():
            source = element.get('source')
            if source is None:
                continue
            source = source.replace('\\', '/').strip('/').casefold()
            if element.tag == 'file':
                found = source in names
            elif element.tag == 'folder':
                found = any(name.startswith(source + '/') for name in names)
            else:
                continue
            if not found:
                missing.append(element.get('source'))
        if missing:
            raise ValueError('Missing FOMOD sources: ' + ', '.join(missing))
        print('PASS: every FOMOD file/folder source exists in the release archive')
        pairs = verify_core_scripts(archive, Path(__file__).resolve().parents[1])
        print(f'PASS: {pairs} core Papyrus source and compiled pairs match the build')


if __name__ == '__main__':
    verify(sys.argv[1])
