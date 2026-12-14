"""Inspect the actual mod-manager archive and its source/build pairs."""
from pathlib import Path
import hashlib
import json
import argparse
import posixpath
import re
import zipfile
from xml.etree import ElementTree
from verify_ostim_pairs import verify_payload

ROOT=Path(__file__).resolve().parents[1]
def digest(data): return hashlib.sha256(data).hexdigest().lower()

def verify_guides(archive):
    version = ElementTree.fromstring(archive.read('fomod/info.xml')).findtext('Version')
    readme = archive.read('README.md').decode('utf-8-sig')
    status = next((line for line in readme.splitlines() if line.startswith('Release status:')), '')
    assert version and status.rstrip('\\ ') == f'Release status: {version}', 'README and installer versions differ'
    names = set(archive.namelist())
    for name in names:
        if not name.endswith('.md'):
            continue
        if name.startswith('docs/'):
            assert not name.endswith(('-Proof.md', '-Implementation.md', '-Review.md')), f'Internal notes in ZIP: {name}'
        text = archive.read(name).decode('utf-8-sig', errors='replace')
        for link in re.findall(r'\]\(([^):#]+\.md)(?:#[^)]*)?\)', text):
            target = posixpath.normpath(posixpath.join(posixpath.dirname(name), link))
            assert target in names, f'{name} links to missing guide {target}'

def verify(path_to_zip, report_path, compare_published=False):
    differences = [] if compare_published else None
    with zipfile.ZipFile(path_to_zip) as archive:
        names=archive.namelist()
        assert len(names)==len(set(names)), 'Duplicate archive entries'
        assert 'fomod/ModuleConfig.xml' in names and 'Scripts/MMETentacleTiers.pex' in names
        # Older releases may include retired notes. Check current policy on new builds.
        if not compare_published:
            verify_guides(archive)
        for name in names:
            assert not any(part.lower() in ('build','diagnostics','__pycache__','.git') for part in Path(name).parts),name
            assert Path(name).suffix.lower() not in ('.pas','.log','.tmp','.bak','.pyc','.pdb','.obj'),name
            assert Path(name).name.lower() not in ('overrides.json','overrides.previous.json','profile.lock'),name
        pairs={}
        flavor_inventory=json.loads((ROOT/'docs/Remaining-Flavor-JSON-Inventory.json').read_text(encoding='utf-8'))['entries']
        flavor_scripts={Path(row['source']).stem for row in flavor_inventory}|{'MMEFlavorText'}
        for script in sorted(flavor_scripts|{'MMETentacleTiers','MMETentacleEffects','MMEAlertsController','MMEAlertsMCM','MMEAlertsSkyrimNet','MMEArousalEffects'}):
            source=f'Source/Scripts/{script}.psc';compiled=f'Scripts/{script}.pex'
            assert archive.read(source)==(ROOT/source).read_bytes(),source
            assert archive.read(compiled)==(ROOT/compiled).read_bytes(),compiled
            # A fresh checkout can write the source after the corresponding binary.
            if not compare_published:
                assert (ROOT/compiled).stat().st_mtime >= (ROOT/source).stat().st_mtime,script+' was edited after compilation'
            pairs[script]={'sourceSHA256':digest(archive.read(source)),'compiledSHA256':digest(archive.read(compiled))}
        flavor_path='SKSE/Plugins/StorageUtilData/MMEAlerts/FlavorNotifications.json'
        assert archive.read(flavor_path)==(ROOT/flavor_path).read_bytes()
        pools = json.loads(archive.read(flavor_path))
        for entry in flavor_inventory:
            key = entry['proposedId'].rsplit('.', 1)[-1]
            assert pools[key], key
        for name in ('Injection','TentacleEffectNarration'):
            path=f'SKSE/Plugins/StorageUtilData/MMEAlerts/{name}.json'
            current=json.loads(archive.read(path))
            assert set(current.pop('tiers'))=={'low','medium','high','extreme'}
            assert archive.read(path) == (ROOT / path).read_bytes(), path
        for manifestPath in ('fomod/choices/maid-roster-ui/BuildManifest.json','fomod/choices/ostim-only/BuildManifest.json'):
            manifest=json.loads(archive.read(manifestPath).decode('utf-8-sig'))
            base=manifestPath.rsplit('/',1)[0]
            for pair in manifest['pairs']:
                assert digest(archive.read(f'{base}/Source/Scripts/{pair["script"]}.psc'))==pair['sourceSHA256'].lower()
                assert digest(archive.read(f'{base}/Scripts/{pair["script"]}.pex'))==pair['compiledSHA256'].lower()
                if 'maid-roster-ui' in base:
                    verify_payload(archive, ROOT, f'{base}/Source/Scripts/{pair["script"]}.psc', differences)
                    verify_payload(archive, ROOT, f'{base}/Scripts/{pair["script"]}.pex', differences)
            if 'dashboardSHA256' in manifest:
                page=f'{base}/Magelight/mmeextensions/views/roster/dashboard.js'
                assert digest(archive.read(page))==manifest['dashboardSHA256'].lower()
                assert archive.read(page)==(ROOT/page).read_bytes()
        dll='SKSE/Plugins/MMEExtensions.dll'
        assert archive.read(dll)==(ROOT/'build/native-release/package'/dll).read_bytes()
        report={'entries':len(names),'pairs':pairs,'nativeSHA256':digest(archive.read(dll)),
                'runtimeValidated':False,'flavorMatchesSource':True,'archiveSHA256':digest(path_to_zip.read_bytes())}
        if compare_published:
            report['localRosterPexDifferences'] = differences
        out=report_path
        out.parent.mkdir(exist_ok=True, parents=True)
        out.write_text(json.dumps(report,indent=2)+'\n')
        print(f'PASS: {len(names)} archive entries; source/PEX/native/UI pairs; manifests; flavor matches source; no diagnostics or personal data.')

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('archive', type=Path, nargs='?', default=ROOT/'dist/MME Extensions.zip')
    parser.add_argument('--report', type=Path, default=ROOT/'build/diagnostics/tentacle-package-verification.json')
    parser.add_argument('--compare-published', action='store_true')
    args = parser.parse_args()
    verify(args.archive, args.report, args.compare_published)
