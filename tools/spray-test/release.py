"""Assemble and validate a local Milk Magic layer without changing the QA install."""
from concurrent.futures import ThreadPoolExecutor
import argparse
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
# Keep the three shared declarations in sync with the installed core.
COMMON = ('MMEExtensionsNative', 'MMENarrationDefaults', 'MMEChestCurseNarration')
PATCHES = ('MMEAlertsMCM', 'MMEAlertsController', 'MMEAlertsSkyrimNet',
           'MMEPatronOptions', 'MMESpraySettings', 'MMEMaidRosterUI')
MAGIC = ('MMEMageAliases', 'MMESprayWardrobe', 'MMESprayControl', 'MMESprayReserve',
         'MMESprayNotices', 'MMESprayHit', 'MMEMilkLanceHit', 'MMESprayRoster', 'MMESprayAssist')
DATA = Path('SKSE/Plugins/StorageUtilData/MMEAlerts')


def run(tool, *args):
    subprocess.run([sys.executable, '-B', '-X', 'utf8', str(HERE/tool), *map(str, args)],
                   cwd=ROOT, check=True)


def compile_all(game, generated, output, jobs):
    sources = output/'Source/Scripts'
    scripts = output/'Scripts'
    sources.mkdir(parents=True)
    scripts.mkdir()
    for names, origin in [(COMMON, ROOT/'Source/Scripts'), (PATCHES, generated), (MAGIC, HERE)]:
        for name in names:
            shutil.copyfile(origin/(name+'.psc'), sources/(name+'.psc'))
    # Keep all SDK declarations out of the output. Always prefer current game
    # code over SDK facades, and never draw older overrides from the active profile.
    imports = [sources, generated, ROOT/'Source/Scripts', ROOT/'tools/skyui-sdk',
               ROOT/'tools/mme-sdk', ROOT/'tools/ostim-sdk', ROOT/'tools/omania-sdk',
               ROOT/'tools/arousal-sdk', ROOT/'tools/skyrimnet-sdk', game/'Data/Scripts/Source',
               game/'Data/Source/Scripts', HERE/'sdk']
    compiler = game/'Papyrus Compiler/PapyrusCompiler.exe'
    flags = game/'Data/Source/Scripts/TESV_Papyrus_Flags.flg'

    def compile_one(src):
        paths = imports
        if src.stem == 'MMEMaidRosterUI':
            paths = [sources, ROOT/'tools/magelight-sdk',
                     ROOT/'fomod/choices/maid-roster-ui/Source/Scripts', *imports[1:]]
        cmd = [str(compiler), str(src), '-f='+str(flags),
               '-i='+';'.join(map(str, paths)), '-o='+str(scripts)]
        result = subprocess.run(cmd, cwd=generated, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT)
        if result.returncode or not (scripts/(src.stem+'.pex')).is_file():
            raise RuntimeError(f'Failed to compile {src.name}\n'+result.stdout.decode(errors='replace'))
        print('Compiled', src.name, flush=True)

    with ThreadPoolExecutor(jobs) as pool:
        list(pool.map(compile_one, sorted(sources.glob('*.psc'))))


def destination(path):
    output = Path(os.path.abspath(path))
    if ROOT/'build' not in output.parents or output.resolve() != output:
        raise ValueError('Use an isolated output folder inside the repository build directory')
    if output.exists() and any(output.iterdir()) and not (output/'MMESprayTest.esp').is_file():
        raise ValueError('Refusing to replace an unrelated output directory')
    return output


def publish(stage, output, previous):
    # A development build, user import, or unrelated package must never be
    # silently displaced. Limit replacements to our own verified file set.
    if output.exists():
        for entry in output.rglob('*'):
            if entry.resolve() != entry or not (stage / entry.relative_to(output)).exists():
                raise ValueError(f'Unexpected pre-existing file in Milk Magic staging: {entry}')
        output.rename(previous)
    try:
        stage.rename(output)
    except OSError:
        if previous.exists():
            previous.rename(output)
        raise


def build(options):
    if not __debug__:
        raise RuntimeError('Enable Python assertions for the Milk Magic verifier')
    output = destination(options.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    native = ROOT/'build/native-release/package/SKSE/Plugins/MMEExtensions.dll'
    motion = options.mo2.resolve()/'mods'
    game = options.game.resolve()
    if not native.is_file():
        raise FileNotFoundError('Build the native core first to verify Milk Magic bindings')
    with tempfile.TemporaryDirectory(prefix='magic-', dir=output.parent) as folder:
        work = Path(folder)
        stage, gen = work/'layer', work/'generated'
        gen.mkdir()
        run('page.py', gen, stage)
        run('build.py', options.assets.resolve(), stage, motion, game/'Data/Skyrim.esm', '--release')
        compile_all(game, gen, stage, options.jobs)
        for names, base in [(('DwemerArmor', 'TentacleArmor', 'MilkDrinking', 'MilkMaidCreation',
                              'Thoughts', 'MilkCravings', 'ShoutBreastfeeding'), DATA/'Narration'),
                            (('DungeonTraps', 'TentacleEffectNarration', 'DwemerEffectNarration',
                              'DwemerSuitNarration', 'DwemerAttachmentNarration'), DATA)]:
            (stage/base).mkdir(parents=True, exist_ok=True)
            for name in names:
                shutil.copyfile(ROOT/base/(name+'.json'), stage/base/(name+'.json'))
        run('verify.py', stage, motion, '--native', native, '--game', game)
        publish(stage, output, work/'previous')
    print('Verified Milk Magic layer:', output)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ('output', 'game', 'mo2', 'assets'):
        parser.add_argument('--'+key, type=Path, required=True)
    parser.add_argument('--jobs', type=int, default=min(6, os.cpu_count() or 1))
    build(parser.parse_args())
