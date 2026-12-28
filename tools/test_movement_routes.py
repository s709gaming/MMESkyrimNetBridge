"""Behavioral settings/route checks plus binary record and loop-asset isolation."""
import array,json,struct,subprocess,unittest,wave
from pathlib import Path
from types import SimpleNamespace as NS
from unittest.mock import Mock
from test_tentacle_tiers import Memory, translate
from prepare_movement_routes import build,ROUTES,LANDINGS
from prepare_movement_slap import records,subrecords
ROOT=Path(__file__).resolve().parents[1]
SOURCE=(ROOT/'Source/Scripts/MMEMovementSounds.psc').read_text()
class MovementRoutes(unittest.TestCase):
 def test_menu_labels_survive_skyui_end_of_list_markers(self):
  # SkyUI ConfigPanel.setMenuDialogOptions stops at empty or literal "none".
  # Exercise the production Name function, not a second copy of our captions.
  def visible(labels):
   result=[]
   for label in labels:
    if not label or label.lower()=='none':break
    result.append(label)
   return result
  self.assertEqual(visible(['None','Slow slaps']),[])
  self.assertEqual(visible(['NONE','Slow slaps']),[])
  self.assertEqual(visible(['','Slow slaps']),[])
  catalog=json.loads((ROOT/'SKSE/Plugins/MMEExtensions/MovementSounds.json').read_text())['sounds']
  labels_by_id={0:'Off',**{e['id']:e['label'] for e in catalog}}
  for language in ('English','ru','zh-CN'):
   table={} if language=='English' else json.loads((ROOT/f'tools/localization/manual_{language}.json').read_text(encoding='utf-8'))
   ns={'MMELocalization':NS(Text=lambda text:table.get(text,text)), 'MMEExtensionsNative':NS(GetMovementSoundName=lambda i:labels_by_id.get(i,'Unavailable sound'))}
   exec(translate('Name','choice',SOURCE),ns)
   labels=[ns['Name'](choice) for choice in labels_by_id]
   with self.subTest(language=language):
    self.assertEqual(len(visible(labels)),len(labels_by_id))
    self.assertEqual(labels[0],table.get('Off','Off'))
    self.assertEqual(len(set(labels)),len(labels_by_id))
 def setUp(self):
  self.settings={};self.ns={'JsonUtil':NS(GetFloatValue=lambda f,k,d:self.settings.get(k,d),GetIntValue=lambda f,k,d:self.settings.get(k,d))}
  src=SOURCE.replace('+ route +','+ str(route) +')
  for name,args in [('Key','route,suffix'),('Threshold',''),('BaseRoute','current,maximum'),('DefaultSelection','route'),('Route','player,current,maximum'),('Selection','route'),('GainForActor','route,sneaking,npc'),('Gain','route,sneaking')]:exec(translate(name,args,src),self.ns)
 def test_all_families_across_tiers_and_rollback(self):
  class Ids(list):
   def Find(self,value): return self.index(value) if value in self else -1
  catalog=json.loads((ROOT/'SKSE/Plugins/MMEExtensions/MovementSounds.json').read_text())['sounds']
  ids={e['key']:e['id'] for e in catalog}
  speeds=['slow','fast','faster']
  native=NS(GetMovementSoundIDsForPace=lambda p:Ids([0]+[v for k,v in ids.items() if k.startswith(speeds[p]+'_')]))
  saved=[]; alarms=[]
  self.ns.update(MMEExtensionsNative=native,MMELog=NS(GetSettingsFile=lambda:'settings',MasterDiagnostic=lambda *a:None,Alarm=alarms.append),Invalidate=lambda:None)
  self.ns['JsonUtil'].__dict__.update(HasIntValue=lambda f,k:k in self.settings,GetIntValue=lambda f,k,d=0:self.settings.get(k,d),
   SetIntValue=lambda f,k,v:self.settings.update({k:v}),UnsetIntValue=lambda f,k:self.settings.pop(k,None),Save=lambda *a:saved.append(a) or True)
  src=SOURCE.replace('new Bool[3]','new Int[3]').replace('+ pace +','+ str(pace) +').replace('+ family)', '+ str(family))').replace('+ tier +','+ str(tier) +').replace('+ tier)', '+ str(tier))')
  for fn,args in [('FamilySound','family,pace'),('DisplayRoute','row'),('GroupSelection','tier'),('SetGroup','tier,family')]:exec(translate(fn,args,src),self.ns)
  apply=self.ns['SetGroup']; read=self.ns['GroupSelection']
  self.assertEqual([read(t) for t in range(3)],[2,1,4])
  self.settings.update(movementSound4Volume=65,landingVolume=125)
  for tier,routes in enumerate(((0,4,1),(2,5,3),(6,7,8))):
   for family,stem in enumerate(('', 'slaps','flops','moan_slaps','plops')):
    old=dict(self.settings)
    self.assertTrue(apply(tier,family))
    for pace,route in enumerate(routes):
     old[f'movementSound{route}Selection']=ids[speeds[pace]+'_'+stem] if stem else 0
    self.assertEqual(self.settings,old)
    self.assertEqual(read(tier),family)
   self.settings[f'movementSound{routes[1]}Selection']=0
   self.assertEqual(read(tier),-1)
  self.assertEqual(len(saved),15)
  for bad in [(-1,2),(3,1),(1,-1),(2,5)]:self.assertFalse(apply(*bad))
  del self.settings['movementSound4Selection']
  before=dict(self.settings);self.ns['JsonUtil'].Save=lambda *a:False
  self.assertFalse(apply(0,2));self.assertEqual(self.settings,before)
  native.GetMovementSoundIDsForPace=lambda pace:Ids([0])
  self.assertFalse(apply(0,3));self.assertEqual(self.settings,before)
  self.assertEqual(len(alarms),2)
 def test_landing_volume_and_tail(self):
  exec(translate('LandingGain','volume,master',SOURCE),self.ns)
  gain=self.ns['LandingGain']
  self.assertEqual([gain(*v) for v in [(0,200),(200,0),(200,100),(300,100),(300,200),(50,50)]],[0,0,2/3,1,1,1/12])
  for clip in ('flop','plop'):
   with wave.open(str(ROOT/'assets/sounds/Landing'/(clip+'.wav'))) as w:
    a=array.array('h',w.readframes(w.getnframes()))
    energy=[x*x for x in a]
    self.assertLess(sum(energy[:2205]),.7*sum(energy))
    self.assertGreater(sum(energy[2205:6615])/4410,1500**2)
 def test_fullness_and_motion_matrix(self):
  for milk,base in [(0,0),(49.99,0),(50,2),(100,6),(110,6)]:
   for run,sprint,sneak,offset in [(False,False,False,0),(True,False,False,4),(False,True,False,1),(True,True,True,0)]:
    actor=NS(IsSneaking=lambda:sneak,IsRunning=lambda:run,IsSprinting=lambda:sprint)
    expected = (6 if sneak else 8 if sprint else 7 if run else 6) if base==6 else ((4 if base==0 else 5) if offset==4 else base+offset)
    self.assertEqual(self.ns['Route'](actor,milk,100),expected)
 def test_threshold_boundaries_and_saved_customization(self):
  for threshold in (0,5,50,95,100):
   self.settings['movementSoundFlopThreshold']=threshold
   self.assertEqual(self.ns['BaseRoute'](threshold,100),6 if threshold==100 else 2)
   if threshold>0:self.assertEqual(self.ns['BaseRoute'](threshold-.01,100),0)
  self.settings['movementSoundFlopThreshold']=-5;self.assertEqual(self.ns['Threshold'](),0)
  self.settings['movementSoundFlopThreshold']=500;self.assertEqual(self.ns['Threshold'](),100)
  self.assertEqual(self.ns['BaseRoute'](10,0),0)
  self.settings.update(movementSound1Selection=2,movementSound3Selection=0,movementSound1Volume=0)
  self.assertEqual(self.ns['Selection'](1),2)
  self.assertEqual(self.ns['Selection'](3),0)
  self.assertEqual(self.ns['Gain'](1,False),0)
 def test_six_option_ids_and_reset_do_not_capture_unrelated_controls(self):
  source=(ROOT/'Source/Scripts/MMEAlertsMCM.psc').read_text()
  reset=source.split('Event OnPageReset(String page)')[1].split('EndEvent')[0]
  for field in ('movementSoundMenus','movementSoundVolumes'):
   self.assertIn(field+' = Utility.CreateIntArray(9, -1)',reset)
  self.assertIn('movementGroupMenus = Utility.CreateIntArray(3, -1)',reset)
  ns={'movementSoundMenus':[-1]*9,'movementSoundVolumes':[-1]*9}
  # Papyrus array casts only test presence; replace that boundary with Python's None check.
  source=source.replace('!(options as Bool)','options == None')
  exec(translate('MovementOptionRoute','option,menu',source),ns)
  self.assertEqual(ns['MovementOptionRoute'](0,True),-1)
  ns['movementSoundMenus']=[100+i for i in range(9)]
  for i in range(9):self.assertEqual(ns['MovementOptionRoute'](100+i,True),i)
 def test_player_and_npc_share_threshold_without_changing_notifications(self):
  player=(ROOT/'Source/Scripts/MMEAlertsController.psc').read_text()
  npc=(ROOT/'Source/Scripts/MMEMovementSoundPlayback.psc').read_text()
  self.assertIn('MMEMovementSounds.BaseRoute(currentMilk, maximumMilk)',player)
  self.assertIn('MMEMovementSounds.BaseRoute(current, maximum)',npc)
  self.assertIn('current <= maximum * 0.5',npc)
  self.assertIn('choices.Length != count',SOURCE)
  self.assertIn('!npc && api >= 3',SOURCE)
  self.assertIn('choices[9] = landingChoice',SOURCE)
  self.assertGreater(SOURCE.index('choices[9] = landingChoice'),SOURCE.index('StorageUtil.IntListCopy'))
  refresh=SOURCE.split('Function RefreshLanding()',1)[1].split('EndFunction',1)[0]
  self.assertNotIn('UpdatePolling()',refresh)
  self.assertIn('controller.UpdatePlayerMovementSlap()',refresh)
  close=player.split('Event OnMenuClose(',1)[1].split('EndEvent',1)[0]
  self.assertIn('UpdatePlayerMovementSlap()',close)
  self.assertNotIn('MMEMovementSoundPlayback.Update()',close)
  native=(ROOT/'src/MovementSoundPlayback.cpp').read_text()
  self.assertIn('count != 6 && count != 9',native)
  self.assertIn('LookupSound(choice)',native)
 def test_analog_walk_uses_actor_gait(self):
  native=(ROOT/'src/MovementSoundPlayback.cpp').read_text()
  self.assertIn('Route(slot.base, actor->IsRunning(),',native)
  self.assertNotIn('state->IsRunning()',native)
 def test_selections_defaults_none_and_corruption(self):
  for route in range(9):
   self.assertEqual(self.ns['Selection'](route),[3,6,1,5,4,2,10,11,12][route])
   for choice in range(13):self.settings[f'movementSound{route}Selection']=choice;self.assertEqual(self.ns['Selection'](route),choice)
   self.settings[f'movementSound{route}Selection']=99;self.assertEqual(self.ns['Selection'](route),99)
 def test_volume_migration_sneak_and_combined_cap(self):
  self.assertEqual(self.ns['Gain'](0,False),.5);self.assertEqual(self.ns['Gain'](0,True),.25)
  self.settings['movementSlapVolume']=60;self.assertEqual(self.ns['Gain'](3,False),.3)
  self.settings['movementSound3Volume']=200;self.settings['movementSoundSneakVolume']=200
  self.assertEqual(self.ns['Gain'](3,True),1)
  self.settings['reactionSoundVolume']=0;self.assertEqual(self.ns['Gain'](3,False),0)
  self.settings['reactionSoundVolume']=100;self.settings['movementSound3Volume']=-10;self.assertEqual(self.ns['Gain'](3,False),0)
 def test_records_repeatable_and_isolated(self):
  old=subprocess.check_output(['git','show','HEAD:MMEAlert.esp'],cwd=ROOT);now=(ROOT/'MMEAlert.esp').read_bytes();self.assertEqual(build(now),now)
  # Exercise each input independently. Other features may legitimately edit the live plugin.
  route_ids=set(LANDINGS) | {identifier for desc,marker,_,_ in ROUTES for identifier in (desc,marker)}
  for original in (old,now):
   before={struct.unpack_from('<I',r,12)[0]:r for r in records(original) if r[:4]!=b'TES4'}
   after={struct.unpack_from('<I',r,12)[0]:r for r in records(build(original)) if r[:4]!=b'TES4'}
   unrelated=lambda rows:{key:value for key,value in rows.items() if key&0xffffff not in route_ids}
   self.assertEqual(unrelated(before),unrelated(after))
   self.assertEqual({key&0xffffff for key in after}&route_ids,route_ids)
  collision=now.replace(b'MMEAlerts_SNDR_SlowSlaps',b'MMEAlerts_SNDR_WrongName');self.assertEqual(len(collision),len(now))
  with self.assertRaisesRegex(AssertionError,'collision'):build(collision)
 def test_npc_multiplier_before_final_cap(self):
  self.settings['movementSoundNPCVolume']=50
  self.assertEqual(self.ns['GainForActor'](0,False,True),.25)
  self.assertEqual(self.ns['Gain'](0,False),.5)
  self.settings.update(movementSound0Volume=200,reactionSoundVolume=200)
  self.assertEqual(self.ns['GainForActor'](0,False,True),1)
  self.settings['movementSoundNPCVolume']=0
  self.assertEqual(self.ns['GainForActor'](0,False,True),0)
  self.settings['movementSoundNPCVolume']=200
  self.assertEqual(self.ns['GainForActor'](0,True,True),1)
 def test_player_landing_sounds(self):
  data=(ROOT/'MMEAlert.esp').read_bytes()
  local={struct.unpack_from('<I',r,12)[0]&0xffffff:r for r in records(data)}
  self.assertEqual(list(LANDINGS),list(range(0xFDF,0xFE3)))
  self.assertEqual([len(files) for _,files in LANDINGS.values()],[4,4,4,4])
  unique=set()
  for identifier,(label,files) in LANDINGS.items():
   sound=local[identifier]
   self.assertEqual(sound[:4],b'SNDR')
   fields=list(subrecords(sound[24:]))
   self.assertFalse(dict(fields)[b'LNAM'][1]&8)
   paths=[v.rstrip(b'\0').decode().replace('\\','/') for k,v in fields if k==b'ANAM']
   self.assertEqual(paths,['fx/MMESkyrimNetBridge/Landing/'+name+'.wav' for name in files])
   for name in files:
    with wave.open(str(ROOT/'assets/sounds/Landing'/(name+'.wav'))) as w:
     self.assertEqual((w.getnchannels(),w.getsampwidth(),w.getframerate()),(1,2,44100))
     self.assertLess(w.getnframes(),44100)
     raw=w.readframes(w.getnframes())
     unique.add(raw)
     samples=array.array('h',raw)
     self.assertGreater(max(map(abs,samples[:660])),5000) # impact within 15 ms
     self.assertLess(max(map(abs,samples)),32000)
     self.assertGreater(len(samples),int(.29*44100))
     self.assertGreater(sum(x*x for x in samples[2205:8820])/6615,1400**2)
     self.assertGreater(sum(x*x for x in samples[8820:11025])/2205,320**2)
     self.assertEqual(samples[-1],0)
  self.assertEqual(len(unique),16)
 def test_four_assets_and_marker_links(self):
  local={struct.unpack_from('<I',r,12)[0]&0xffffff:r for r in records((ROOT/'MMEAlert.esp').read_bytes())}
  for descriptor,marker,label,filename in ROUTES:
   d=dict(subrecords(local[descriptor][24:]));m=dict(subrecords(local[marker][24:]));self.assertEqual(m[b'SDSC'],local[descriptor][12:16]);self.assertEqual(d[b'LNAM'][1]&0x38,8)
   path=d[b'ANAM'].rstrip(b'\0').decode().replace('\\','/');self.assertEqual(path,'fx/MMESkyrimNetBridge/Movement Loops/'+filename)
   with wave.open(str(ROOT/'assets/sounds/Movement Loops'/filename),'rb') as w:
    self.assertEqual((w.getnchannels(),w.getsampwidth(),w.getframerate()),(1,2,44100));self.assertTrue(0<w.getnframes()/w.getframerate()<=60);a=array.array('h',w.readframes(w.getnframes()));self.assertLessEqual(abs(a[0]-a[-1]),max(abs(a[i]-a[i-1]) for i in range(1,len(a))));self.assertLess(max(abs(v) for v in a),32767)
 def test_resolver_matches_authored_markers(self):
  catalog=json.loads((ROOT/'assets/sounds/Movement Loops/catalog.json').read_text())['sounds']
  self.ns['MMEExtensionsNative']=NS(GetMovementSoundForm=lambda i:next(((int(e['marker'],16),'MMEAlert.esp') for e in catalog if e['id']==i),None))
  exec(translate('Resolve','choice',SOURCE.replace(' as Sound','')),self.ns)
  self.assertIsNone(self.ns['Resolve'](0))
  for entry in catalog:
   if not entry.get('retired',False):self.assertEqual(self.ns['Resolve'](entry['id']),(int(entry['marker'],16),'MMEAlert.esp'))
 def test_unrelated_record_groups_are_byte_identical(self):
  def groups(data):
   pos=24+struct.unpack_from('<I',data,4)[0];result={}
   while pos<len(data):
    self.assertEqual(data[pos:pos+4],b'GRUP');size=struct.unpack_from('<I',data,pos+4)[0];result[data[pos+8:pos+12]]=data[pos:pos+size];pos+=size
   return result
  for original in (subprocess.check_output(['git','show','HEAD:MMEAlert.esp'],cwd=ROOT),(ROOT/'MMEAlert.esp').read_bytes()):
   old=groups(original)
   now=groups(build(original))
   self.assertEqual(set(old),set(now))
   for signature in set(old)-{b'SNDR',b'SOUN'}:self.assertEqual(now[signature],old[signature],signature)
 def test_existing_guards_and_notifications_remain(self):
  s=(ROOT/'Source/Scripts/MMEAlertsController.psc').read_text();self.assertIn('MMEMovementSounds.Configure(MovementSlapPlayer, baseRoute, False)',s);self.assertIn('GetMovementAudioInstance',s)
  for guard in ['IsDhlpSuspended','IsMMEMilking','IsActorActive','IsActorInScene','MovementSlapGeneration','MovementSlapSession']:self.assertIn(guard,s)
  notification=s.split('Function TryMovementSlapNotification()')[1];self.assertIn('<= milkMaximum * 0.5',notification)
  m=(ROOT/'Source/Scripts/MMEAlertsMCM.psc').read_text();self.assertIn('SetSliderDialogInterval(5.0)',m);self.assertIn('Event OnOptionMenuAccept(Int option, Int index)',m);self.assertIn('index >= soundIDs.Length',m)

class MovementLease(unittest.TestCase):
    def setUp(self):
        self.store = Memory()
        self.store.UnsetIntValue = self.store.UnsetFloatValue
        self.settings = {}
        self.native = Mock()
        self.native.GetMovementAudioAPIVersion.return_value = 4
        self.native.GetMovementSlapSession.return_value = 1
        self.native.RenewMovementAudio.return_value = True
        read = Mock(side_effect=lambda actor,key: list(self.store.lists.get((actor,key),[])))
        self.store.IntListToArray = self.store.FloatListToArray = self.read = read
        def copy(actor,key,values):
            self.store.lists[actor,key] = list(values)
        self.store.IntListCopy = self.store.FloatListCopy = copy
        get = lambda file,key,default: self.settings.get(key,default)
        create = lambda n: [0] * n
        self.env = dict(StorageUtil=self.store, MMEExtensionsNative=self.native,
                        JsonUtil=NS(GetIntValue=get,GetFloatValue=get),
                        Utility=NS(CreateIntArray=create,CreateFloatArray=create),
                        Selection=Mock(side_effect=lambda route: route+1), Landing=lambda: 2,
                        GainForActor=lambda route,sneak,npc: .3 if npc else .6)
        for name,args in [('LandingGain','volume,master'),('Configure','target,baseRoute,npc'),('Invalidate','')]:
            exec(translate(name,args,SOURCE.replace('required; update','required, update')),self.env)
        self.configure = self.env['Configure']

    def test_warm_lease_skips_arrays_and_tracks_live_route(self):
        for npc in (False,True):
            actor = object()
            self.configure(actor,0,npc)
            self.native.reset_mock()
            self.read.reset_mock()
            self.settings.update(enableMovementSoundPolling=0,enablePapyrusTrace=1)
            self.configure(actor,6,npc)
            self.native.RenewMovementAudio.assert_called_once_with(actor,6,-1 if npc else 2,False,True)
            self.native.ConfigureMovementAudio.assert_not_called()
            self.read.assert_not_called()
            self.settings.clear()

    def test_renewal_denied_reuses_cache_and_latest_landing(self):
        self.configure('player',0,False)
        self.native.RenewMovementAudio.return_value = False
        self.env['Landing'] = lambda: 4
        self.configure('player',2,False)
        self.assertEqual(self.env['Selection'].call_count,9)
        self.assertEqual(self.native.ConfigureMovementAudio.call_count,2)
        actor, choices, gains, sneak, route, polling, trace = self.native.ConfigureMovementAudio.call_args.args
        self.assertEqual((actor,len(choices),choices[9],route),('player',10,4,2))
        self.assertEqual(len(gains),len(sneak))

    def test_reset_and_settings_change_refresh_both_caches(self):
        for trigger in ('first','invalidate','load'):
            self.native.reset_mock()
            if trigger == 'invalidate':
                self.env['Invalidate']()
                self.native.InvalidateMovementAudio.assert_called_once()
            elif trigger == 'load':
                self.native.GetMovementSlapSession.return_value += 1
            self.configure('npc',6,True)
            self.configure('player',2,False)
            self.native.RenewMovementAudio.assert_not_called()
            configs = self.native.ConfigureMovementAudio.call_args_list
            self.assertEqual([len(item.args[1]) for item in configs],[9,10])
            self.assertEqual([item.args[2][0] for item in configs],[.3,.6])

    def test_previous_api_never_calls_the_new_bindings(self):
        for version in (2,3):
            self.native.GetMovementAudioAPIVersion.return_value = version
            self.env['Invalidate']()
            for _ in range(2):
                self.configure('player',0,False)
            args = self.native.ConfigureMovementAudio.call_args.args
            self.assertEqual(len(args[1]),9 if version == 2 else 10)
        self.native.InvalidateMovementAudio.assert_not_called()
        self.native.RenewMovementAudio.assert_not_called()

    def test_queued_native_changes_block_renewal(self):
        native = (ROOT/'src/MovementSoundPlayback.cpp').read_text()
        renew = native.split('bool Renew(')[1].split('void Invalidate(')[0]
        for guard in ('state.pendingAudio.contains','!slot.configured','slot.lease <= Now()',
                      'slot.trace != trace','slot.polling != polling','slot.choices[LandingIndex] != landing'):
            self.assertLess(renew.index(guard),renew.index('slot.lease ='))
        self.assertIn('++state.configRevision',native)
        self.assertIn('data.pendingAudio.clear()',native)
        configure = native.split('void Configure(')[1].split('void Remove(')[0]
        self.assertLess(configure.index('revision != state.configRevision'),configure.index('slot.configured = true'))
        for section in (configure,native.split('void Remove(')[1].split('void Pause(')[0]):
            self.assertLess(section.index('++data.pendingAudio[id]'),section.index('AddTask('))
            self.assertLess(section.index('epoch != state.generation'),section.index('--state.pendingAudio[id]'))


if __name__=='__main__':unittest.main()
