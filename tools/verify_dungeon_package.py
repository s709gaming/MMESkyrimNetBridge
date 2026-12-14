"""Check the shipped trap payload against current source, bytecode and manifests."""
from pathlib import Path
import argparse,hashlib,json,zipfile
from verify_ostim_pairs import verify_ostim_pairs
ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('archive',type=Path,nargs='?',default=ROOT/'dist/MME Extensions.zip')
parser.add_argument('--native-dll',type=Path)
parser.add_argument('--report',type=Path,default=ROOT/'build/diagnostics/dungeon-surprises/paired-verification.json')
parser.add_argument('--published-path',type=Path)
parser.add_argument('--compare-published', action='store_true',
                    help='Report local OStim PEX differences separately. Still verify source and all manifest hashes.')
args=parser.parse_args()
archive=args.archive
core=['MMEMimicPlacement','MMEAlertsController','MMEAlertsMCM','MMEChestArmorTrap','MMEChestMilkTrap','MMEDungeonChestConversion','MMEChestEventPool','MMEDungeonSurprise','MMETrapMilking','MMEDungeonTrapText','MMEDungeonTrapReactions','MMEDungeonTrapEquipment','MMEArmorScript','MMEAlertsPlayerEffect','MMEAlertsSkyrimNet','MMEDevQuickStart']
with zipfile.ZipFile(archive) as z:
 assert z.testzip() is None
 if args.native_dll and z.read('SKSE/Plugins/MMEExtensions.dll') != args.native_dll.read_bytes():
  raise ValueError('Packaged MMEExtensions.dll differs from the native build')
 for name in core:
  for folder,suffix in [('Scripts','.pex'),('Source/Scripts','.psc')]:
   rel=folder+'/'+name+suffix;assert z.read(rel)==(ROOT/rel).read_bytes(),rel
 config='SKSE/Plugins/StorageUtilData/MMEAlerts/DungeonTraps.json'
 assert z.read(config)==(ROOT/config).read_bytes()
 stories='SKSE/Plugins/StorageUtilData/MMEAlerts/DungeonTrapStories.json'
 assert z.read(stories)==(ROOT/stories).read_bytes()
 prompt='SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/prompts/submodules/system_head/0265_mme_reaction.prompt'
 assert z.read(prompt)==(ROOT/'SkyrimNet/prompts/0265_mme_reaction.prompt').read_bytes()
 scenePrompt='SKSE/Plugins/SkyrimNet/external/s709gaming.mme-extensions/prompts/submodules/user_final_instructions/0501_mme_dungeon_scene.prompt'
 assert z.read(scenePrompt)==(ROOT/'SkyrimNet/prompts/0501_mme_dungeon_scene.prompt').read_bytes()
 assert not any('MMETNTRSequence' in n or 'MMEDungeonLiveProbe' in n for n in z.namelist())
 assert 'MME Pinemoon Mimic Test.esp' not in z.namelist()
 devtest='fomod/choices/dev-quickstart/MME Pinemoon Mimic Test.esp'
 assert z.read(devtest)==(ROOT/devtest).read_bytes()
 differences=[] if args.compare_published else None
 ostim_count=verify_ostim_pairs(z,ROOT,published_differences=differences)
 resources='fomod/choices/dungeon-surprises/'
 resource_manifest=json.loads(z.read(resources+'BuildManifest.json'))
 for row in resource_manifest['assets']:
  data=z.read(resources+row['path']);assert hashlib.sha256(data).hexdigest()==row['sha256'],row['path']
 module=resources+'MME Dungeon Surprises.esp';assert z.read(module)==(ROOT/module).read_bytes()
 report={'status':'build verified; runtime untested','corePairsVerified':len(core),'ostimPairsVerified':ostim_count,'resourceFilesVerified':len(resource_manifest['assets']),'archive':str((args.published_path or archive).resolve()),'bytes':archive.stat().st_size,'sha256':hashlib.sha256(archive.read_bytes()).hexdigest(),'installed':False,'gameTested':False,'requiresBehaviorGeneration':True}
if differences is not None:
 report['localOStimPexDifferences']=differences
 print('Published OStim bytecode differs from local files:',len(differences))
report_file=args.report
report_file.parent.mkdir(parents=True,exist_ok=True)
report_file.write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print('PASS:',len(core),'core source/PEX pairs;',ostim_count,'OStim pairs;',len(resource_manifest['assets']),'resource files; editable JSON; test plugin isolated under Developer choice; CRC clean.')
