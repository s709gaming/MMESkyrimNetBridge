"""Safety contracts, not a substitute for live Papyrus/visual acceptance."""
from pathlib import Path
import json,re,unittest,xml.etree.ElementTree as ET
from types import SimpleNamespace as NS
from test_tentacle_tiers import translate
ROOT=Path(__file__).resolve().parents[1]
def read(path):return (ROOT/path).read_text(encoding='utf-8-sig')
class MilkLeakSafety(unittest.TestCase):
    def test_scene_trigger_exclusion_and_independent_sexlab_switch(self):
        source=read('Source/Scripts/MMELeakTools.psc').replace('GlobalVariable setting =','setting =')
        source=source.replace('GlobalVariable pc =','pc =').replace('GlobalVariable npc =','npc =')
        switches=[0,0]
        flags=[40]
        written=[]
        def switch(player):
            i=int(player)
            return NS(SetValue=lambda v:switches.__setitem__(i,v),GetValue=lambda:switches[i])
        def change(i,v):
            written.append(i)
            flags[0]=(flags[0] & ~(1 << i)) | v << i
            return flags[0]
        ns=dict(Math=NS(LogicalAnd=lambda a,b:a&b,LeftShift=lambda a,b:a<<b),
                Game=NS(GetModByName=lambda name:2),DWSwitch=switch,AnyOverride=lambda:False,
                MMEExtensionsNative=NS(MilkFXTriggers=change),FXFlags=lambda:flags[0],
                MMEMilkLeakAPI=NS(HasDW=lambda:True))
        for fn,args in [('Flag','flags,mask'),('SceneTriggers','flags,hasSexLab'),('IsOn','setting'),
                        ('SetTrigger','triggerName,value')]:
            code=translate(fn,args,source.replace('enabled as Int','enabled'))
            exec(code.replace('+ verified','+ str(verified)'),ns)
        trigger=ns['SetTrigger']
        for key in ('dw_player','dw_npc'):
            self.assertIn('blocked',trigger(key,'on'))
        self.assertEqual(switches,[0,0])
        self.assertIn('verified=True',trigger('fx_sexlab','off'))
        self.assertEqual((written,flags),([5],[8]))
        self.assertIn('verified=True',trigger('dw_player','on'))
        for key in ('fx_sexlab','fx_climax'):
            self.assertIn('blocked',trigger(key,'on'))
        self.assertEqual(written,[5])
        self.assertIn('verified=True',trigger('dw_player','off'))
        ns['AnyOverride']=lambda:True
        self.assertIn('blocked',trigger('fx_sexlab','on'))
        ns['AnyOverride']=lambda:False
        self.assertIn('verified=True',trigger('fx_sexlab','on'))
        self.assertEqual(flags,[40])
        self.assertEqual(ns['SceneTriggers'](40,False),0)
        for flags[0] in (-2,9,40,41):
            self.assertIn('blocked',trigger('dw_npc','on'))
        self.assertEqual(switches,[0,0])

    def test_dw_patch_only_changes_scene_wide_milk_path(self):
        from build_dw_pplus_patch import patch
        sample = """Event OnSexLabOrgasm(String e)
      int idx = 0
      Orgasm(actors[idx], _args)
endEvent
Event OnSexLabOrgasmSeparate(Form who, Int thread)
  Orgasm(who, thread)
endEvent
Function Orgasm(Actor akActor, String _args)
  if processMilk && eligible
"""
        fixed=patch(sample)
        self.assertIn('SexLab.GetVersion() < 0x02000000',fixed)
        self.assertIn('MMEProcessOrgasm(actors[idx], _args, legacyMilk)',fixed)
        self.assertIn('Orgasm(who, thread)',fixed)
        self.assertIn('MMEProcessOrgasm(akActor, _args, True)',fixed)
        self.assertIn('if allowMilk && processMilk && eligible',fixed)
        with self.assertRaises(ValueError):
            patch(fixed)

    def test_dw_fallback_and_other_external_effects(self):
        code=read('Source/Scripts/MMEMilkLeakAPI.psc')
        code=code.replace('MagicEffect leftEffect =','leftEffect =').replace('MagicEffect rightEffect =','rightEffect =')
        code=code.replace(' as MagicEffect','').replace('Armor spray =','spray =')
        forms={0x8B5:'left',0x8B6:'right',0xD6B:'oninus'}
        lookups=[]
        def lookup(fid,plugin):
            lookups.append((fid,plugin))
            self.assertEqual(plugin,'OninusLactis.esp' if fid==0xD6B else 'DW.esp')
            return forms.get(fid)
        active=set()
        actor=NS(HasMagicEffect=lambda effect:effect in active,IsEquipped=lambda item:item in active)
        other=NS(HasMagicEffect=lambda effect:False,IsEquipped=lambda item:False)
        ns=dict(OriginalActive=lambda a:False,Game=NS(GetModByName=lambda name:255,GetFormFromFile=lookup),
                StorageUtil=NS(GetIntValue=lambda *args:0))
        for name in ['IsDetected','HasDW','DWActive','OninusActive','ExternalReason','ExternalBusy']:
            args='' if name in ('IsDetected','HasDW') else 'target'
            exec(translate(name,args,code),ns)
        self.assertFalse(ns['ExternalBusy'](actor))
        self.assertEqual(lookups,[])
        ns['Game'].GetModByName=lambda name:1 if name=='DW.esp' else 255
        for side in ('left','right'):
            active.add(side)
            self.assertEqual(ns['ExternalReason'](actor),'DW milk effect')
            self.assertFalse(ns['ExternalBusy'](other))
            active.remove(side)
            self.assertFalse(ns['ExternalBusy'](actor))
        del forms[0x8B5]
        active.add('right')
        self.assertTrue(ns['DWActive'](actor))
        del forms[0x8B6]
        self.assertFalse(ns['DWActive'](actor))
        ns['Game'].GetModByName=lambda name:1
        active.add('oninus')
        self.assertEqual(ns['ExternalReason'](actor),'Oninus spray')
        ns['StorageUtil'].GetIntValue=lambda *args:1
        self.assertEqual(ns['ExternalReason'](other),'Estrus milk effect')
        self.assertEqual(re.findall(r'\.DispelSpell\(([^)]+)\)',code), ['milk.MilkLeak'])
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        for fn in ('Observe','Advance','YieldVisual'):
            self.assertIn('MMEMilkLeakAPI.DWActive(target)',service.split('Function '+fn+'(',1)[1].split('EndFunction',1)[0])

    def test_original_handoff_is_scoped_to_the_actor_spell_and_session(self):
        source=read('Source/Scripts/MMEMilkLeakAPI.psc').replace('MagicEffect effect =','effect =')
        stopped=[]
        marks={}
        class Target:
            def HasMagicEffect(self,effect):return effect=='right'
            def DispelSpell(self,spell):stopped.append((self,spell))
        actor,other=Target(),Target()
        spell=NS(GetNumEffects=lambda:2,GetNthEffectMagicEffect=lambda i:['left','right'][i])
        ns=dict(MMEState=NS(Milk=lambda:NS(MilkLeak=spell)),
                MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
                MMEExtensionsNative=NS(GetMovementSlapSession=lambda:7),
                StorageUtil=NS(GetIntValue=lambda a,k,d:marks.get((a,k),d),
                               UnsetIntValue=lambda a,k:marks.pop((a,k))),
                TraceDecision=lambda *args:None)
        for name in ('OriginalActive','YieldOriginal'):
            exec(translate(name,'target',source),ns)
        marks[actor,'MMELeaks.OriginalSession']=7
        marks[other,'MMELeaks.OriginalSession']=6
        for target in (other,actor,actor):
            ns['YieldOriginal'](target)
        self.assertEqual(stopped,[(actor,spell)])
        controller=read('Source/Scripts/MMEAlertsController.psc')
        self.assertIn('RegisterForModEvent("MMEExtensions_DWMilk", "OnDWMilk")',controller)
        for marker in ('Function InitializeController(', 'Event OnNativeLifecycle('):
            self.assertIn('RegisterLeakEvents()', controller.split(marker,1)[1].split('End'+marker.split()[0],1)[0])
        self.assertIn('MMEMilkLeakAPI.YieldOriginal(target)',controller.split('Event OnDWMilk(')[1].split('EndEvent')[0])

    def test_dw_menu_uses_external_id_even_after_removal(self):
        menu=read('Source/Scripts/MMEAlertsMCM.psc')
        ns=dict(MMEMilkLeakAPI=NS(HasDW=lambda:True),MMELocalization=NS(Text=lambda x:x))
        exec(translate('LeakProviderLabel','provider',menu),ns)
        self.assertEqual(ns['LeakProviderLabel']('External only'),'External only (DW)')
        for name in ('Original MME','Oninus Lactis NG','Milk FX'):
            self.assertEqual(ns['LeakProviderLabel'](name),name)
        ns['MMEMilkLeakAPI'].HasDW=lambda:False
        self.assertEqual(ns['LeakProviderLabel']('External only'),'External only')
        accept=menu.split('State LeakProviderMenu',1)[1].split('Event OnMenuAcceptST',1)[1].split('EndEvent',1)[0]
        self.assertIn('StringUtil.Split(MMEMilkLeakAPI.Options()',accept)
        self.assertNotIn('LeakProviderLabel',accept)

    def test_exclusive_provider_matrix(self):
        import itertools
        ns={}
        source=read('Source/Scripts/MMEMilkLeakAPI.psc')
        exec(translate('Resolve','choice,enabled,oninus,fx',source),ns)
        for enabled,oninus,fx in itertools.product([False,True],repeat=3):
            preferred=3 if fx else 2 if oninus else 1
            for choice,want in [(-1,preferred if enabled else 1),(0,0),(1,1),
                                (2,2 if oninus else 0),(3,3 if fx else 0),(42,0)]:
                self.assertEqual(ns['Resolve'](choice,enabled,oninus,fx),want)

    def test_actor_reservation_and_original_yield(self):
        data={}
        clock=[0.0,42]
        events=[]
        ns=dict(StorageUtil=NS(GetIntValue=lambda a,k,d:data.get((a,k),d),
                GetFloatValue=lambda a,k,d:data.get((a,k),d),
                SetStringValue=lambda a,k,v:data.update({(a,k):v}),
                SetFloatValue=lambda a,k,v:data.update({(a,k):v}),
                SetIntValue=lambda a,k,v:data.update({(a,k):v})),
                Utility=NS(GetCurrentRealTime=lambda:clock[0]),
                MMEExtensionsNative=NS(GetMovementSlapSession=lambda:clock[1]),
                MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
                YieldOriginal=lambda t:None,MMEOStimIntegration=NS(IsActorBusy=lambda a:False),
                TraceDecision=lambda a,r: events.append(r),Provider=lambda:1,GetLeakSource=lambda a:0,ExternalReason=lambda a:'',
                MMELog=NS(MasterDiagnostic=events.append))
        source=read('Source/Scripts/MMEMilkLeakAPI.psc')
        for name,args in [('ReserveRequest','target,seconds,source'),('Reserve','target,seconds'),('Reserved','target'),('AllowOriginal','target,particles')]:
            exec(translate(name,args,source).replace('+ particles)', '+ str(particles))'),ns)
        cast=ns['AllowOriginal']
        self.assertTrue(cast('A',True))
        self.assertFalse(cast('A',True))
        self.assertTrue(cast('B',True))
        clock[0]+=1
        self.assertTrue(cast('A',True))
        ns['Reserve']('A',5)
        ns['Reserve']('A',3)
        clock[0]+=30  # The menu pauses gameplay while real time advances.
        self.assertFalse(cast('A',True))
        self.assertTrue(cast('B',False))
        ns['Utility'].Wait=lambda seconds:None
        ns['StorageUtil'].UnsetIntValue=ns['StorageUtil'].UnsetFloatValue=lambda a,k:data.pop((a,k))
        exec(translate('FinishReservation','target,seconds',source),ns)
        ns['FinishReservation']('A',3)
        self.assertTrue(cast('A',True))
        clock[1]+=1
        self.assertTrue(cast('A',False))
        for mode in (0,2,3):
            ns['Provider']=lambda:mode
            self.assertFalse(cast('A',True))
            self.assertFalse(cast('A',False))
        ns['Provider']=lambda:1
        ns['ExternalReason']=lambda a:'DW milk effect'
        self.assertFalse(cast('A',True))

    def test_decision_traces_are_gated_and_deduplicated(self):
        logs,states,logging=[],{},[False]
        ns=dict(MMELog=NS(IsDiagnosticEnabled=lambda:logging[0],MasterDiagnostic=logs.append),
                StorageUtil=NS(GetStringValue=lambda a,k,d:states.get((a,k),d),
                               SetStringValue=lambda a,k,v:states.update({(a,k):v})))
        exec(translate('TraceDecision','target,reason',read('Source/Scripts/MMEMilkLeakAPI.psc')),ns)
        trace=ns['TraceDecision']
        trace('A','blocked')
        self.assertFalse(logs or states)
        logging[0]=True
        for _ in range(50): trace('A','blocked')
        trace('B','blocked')
        trace('A','requested')
        self.assertEqual(len(logs),3)

    def test_handoff_checks_both_sides_of_equip(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        body=service.split('Function Advance(',1)[1].split('EndFunction',1)[0]
        self.assertRegex(body,r'(?s)AddItem.*YieldVisual.*EquipItem.*Utility.Wait.*YieldVisual')
        ns=dict(Enabled=lambda:True,ExternalArmor='spray',MMEMilkLeakAPI=NS(Reserved=lambda a:False,DWActive=lambda a:False,OriginalActive=lambda a:False),
                StorageUtil=NS(GetIntValue=lambda a,k,d:0))
        exec(translate('YieldVisual','target',service),ns)
        handoff=ns['YieldVisual']
        actor=NS(IsEquipped=lambda item:False)
        self.assertFalse(handoff(actor))
        self.assertTrue(handoff(NS(IsEquipped=lambda item:True)))
        ns['MMEMilkLeakAPI'].Reserved=lambda a:True
        self.assertTrue(handoff(actor))
        ns['MMEMilkLeakAPI'].Reserved=lambda a:False
        ns['StorageUtil'].GetIntValue=lambda a,k,d:int(k=='ECU.milk.active')
        self.assertTrue(handoff(actor))
        ns['StorageUtil'].GetIntValue=lambda a,k,d:0
        ns['MMEMilkLeakAPI'].DWActive=lambda a:True
        self.assertTrue(handoff(actor))
        ns['MMEMilkLeakAPI'].DWActive=lambda a:False
        ns['MMEMilkLeakAPI'].OriginalActive=lambda a:True
        self.assertTrue(handoff(actor))
        ns['MMEMilkLeakAPI'].OriginalActive=lambda a:False
        ns['Enabled']=lambda:False
        self.assertTrue(handoff(actor))

    def test_no_unowned_cleanup_or_unconditional_visual_dispatch(self):
        for base in ('Source/MMECompatibilityOverrides','fomod/choices/ostim-only/Source/Scripts',
                     'fomod/choices/estrus-unified/standard/Source/Scripts',
                     'fomod/choices/estrus-unified/ostim-only/Source/Scripts'):
            source=read(base+'/MilkQUEST.psc')
            self.assertIn('MMEMilkLeakAPI.AllowOriginal(akActor, True)',source)
            self.assertIn('MMEMilkLeakAPI.AllowOriginal(akActor, False)',source)
        fx=read('Source/Scripts/MMEMilkFX.psc')
        self.assertIn('MMEMilkLeakAPI.Provider() != 3',fx)
        self.assertIn('MMEMilkLeakAPI.ExternalReason(target)',fx)
        self.assertIn('MMEMilkLeakAPI.Reserved(target)',fx)
        self.assertIn('MMEMilkLeakAPI.Provider() == 2',read('Source/Scripts/MMEMilkLeaks.psc'))
        self.assertIn('body.milkLeakProvider',read('Source/Scripts/MMEAlertsMCM.psc'))

    def test_visual_leaks_allow_furniture_but_keep_busy_guards(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        self.assertNotIn('bInFurniture',service)
        for sit,furniture in [(0,None),(3,'chair'),(0,'leaning desk'),(4,'chair')]:
            flags={'combat':False,'scene':None,'framework':False,'milk':''}
            actor=NS(IsChild=lambda:False,IsDead=lambda:False,IsDisabled=lambda:False,
                     Is3DLoaded=lambda:True,GetDistance=lambda other:10,
                     IsInCombat=lambda:flags['combat'],GetCurrentScene=lambda:flags['scene'],
                     GetSitState=lambda:sit,GetFurnitureReference=lambda:furniture)
            ns={'Game':NS(GetPlayer=lambda:None),
                'MMEOStimIntegration':NS(IsActorBusy=lambda target:flags['framework']),
                'MMESelfMilking':NS(GetInvalidReason=lambda *args:flags['milk'])}
            exec(translate('BlockReason','target',service),ns)
            self.assertEqual(ns['BlockReason'](actor),'')
            flags['combat']=True;self.assertEqual(ns['BlockReason'](actor),'in combat');flags['combat']=False
            flags['scene']='scene';self.assertEqual(ns['BlockReason'](actor),'scene active');flags['scene']=None
            flags['framework']=True;self.assertEqual(ns['BlockReason'](actor),'framework scene');flags['framework']=False
            flags['milk']='actor is already milking';self.assertEqual(ns['BlockReason'](actor),flags['milk'])
    def test_eligibility_footprints_are_changed_only_and_master_gated(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        data={};master=[1];records=[]
        ns={'StorageUtil':NS(GetStringValue=lambda a,k,d:data.get((a,k),d),SetStringValue=lambda a,k,v:data.__setitem__((a,k),v)),
            'JsonUtil':NS(GetIntValue=lambda *args:master[0]),'settings':'settings','Record':lambda:records.append(True)}
        source=re.sub(r'(?m)^\s*Trace\("eligibility changed.*$', '        Record()',service)
        exec(translate('TraceEligibility','target,reason',source),ns)
        for _ in range(50):ns['TraceEligibility']('Hulda','')
        self.assertEqual(len(records),1)
        ns['TraceEligibility']('Hulda','scene active');self.assertEqual(len(records),2)
        master[0]=0;ns['TraceEligibility']('Player','in combat');self.assertEqual(len(records),2)
        self.assertIn('sitState=',service);self.assertIn('furniture=',service)
    def test_external_effects_are_never_modified(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        visual=read('fomod/choices/milk-leaks/Source/Scripts/MMELeakVisual.psc')
        self.assertNotRegex(service+visual,r'\.(?:StopNippleSquirt|ForceStopNippleSquirt|StopAllNippleSquirts|SetModelPath|SetLevel)\(')
        self.assertNotRegex(service,r'(?:UnequipItem|RemoveItem)\(ExternalArmor')
        for contract in ['existing spray','external spray pending','external request/disabled during setup','yield to external spray']:
            self.assertIn(contract,service)
        self.assertIn('IsEquipped(ExternalArmor)',service)
        self.assertIn('Form visualArmor = GetBaseObject()',visual)
        self.assertIn('!wearer.IsEquipped(visualArmor)',visual)
        self.assertNotIn('GetBaseObject()',visual.split('Utility.Wait(0.1)',1)[1])
    def test_no_milk_consumption_conversion_or_movement_lock(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        self.assertNotRegex(service,r'\.(?:setMilkCurrent|changeMilkCurrent|MilkMaidAdd|DisablePlayerControls|SetUnconscious|SetDontMove|SendAnimationEvent)\(')
        self.assertIn('MME_Storage.getMilkCurrent(target) / capacity',service)
        self.assertIn('MMEArmorScript.IsMMEMilkMaid(target, milk)',service)
        self.assertIn('target.IsChild()',service)
        self.assertIn('MMEOStimIntegration.IsActorBusy(target)',service)
        self.assertIn('MMESelfMilking.GetInvalidReason',service)
    def test_sustained_low_and_threshold_exit(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        advance=service.split('Function Advance(Int slot)',1)[1].split('EndFunction',1)[0]
        self.assertIn('If stage < 0\n        stage = 0',advance)
        self.assertIn('/ capacity < Threshold()',advance)
        self.assertIn('reason = "fullness below threshold"',advance)
        self.assertNotIn('sequence complete',advance)
        self.assertIn('If visibleStages[slot] != stage',advance)
        self.assertIn('started[slot] = started[slot] - 10.0',service)
        self.assertNotIn('Narrate(',service)
        self.assertNotIn('SkyrimNet',service)
        self.assertNotIn('RegisterForUpdate(',service)
        self.assertIn('Quest.GetQuest("OninusLactis")',read('fomod/choices/milk-leaks/Source/Scripts/MMELeakVisual.psc'))
        self.assertIn('rightOffset[0] = -offset[0]',read('fomod/choices/milk-leaks/Source/Scripts/MMELeakVisual.psc'))
    def test_optional_installation_and_defaults(self):
        api=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertIn('Game.GetModByName("MME Extensions - Milk Leaks.esp") == 255',api)
        self.assertNotIn('milkLeakIntensity',api)
        self.assertIn('maximumStages[slot] = 2',read('Source/Scripts/MMEMilkLeaks.psc'))
        self.assertIn('"milkLeakThreshold", 100.0',api)
        self.assertNotIn("milkLeakNarration",api)
        tree=ET.fromstring(read('fomod/ModuleConfig.xml'))
        option=tree.find(".//plugin[@name='Oninus Lactis milk leaking']")
        self.assertIsNotNone(option)
        self.assertEqual(option.find('.//fileDependency').attrib,{'file':'OninusLactis.esp','state':'Active'})
        self.assertEqual(option.find('.//pattern/type').attrib['name'],'Recommended')
        for node in option.findall('./files/*'):
            self.assertTrue((ROOT/node.attrib['source']).exists(),node.attrib)
    def test_shared_scheduler_and_master_logging(self):
        controller=read('Source/Scripts/MMEAlertsController.psc')
        # Scope to the actual function: presence elsewhere missed the original bug.
        scan=re.search(r'(?ms)^Function ScanNearbyMilkMaids\([^\n]*\)\n(.*?)^EndFunction',controller).group(1)
        self.assertEqual(controller.count('MMEMilkLeakAPI.Observe(nearbyActors)'),1)
        self.assertIn('MMEMilkLeakAPI.Observe(nearbyActors)',scan)
        self.assertLess(scan.index('MMEMilkLeakAPI.Observe'),scan.index('If !processReactions'))
        self.assertIn('If milkLeakDue || capacityDue',controller)
        polling=re.search(r'(?ms)^Function UpdatePolling\(\)\n(.*?)^EndFunction',controller).group(1)
        self.assertIn('ConfigureLeakDeadline(now)',polling)
        self.assertIn('ElseIf provider == 2\n            NextMilkLeakUpdate = now + 15.0',controller)
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        self.assertIn('MMELog.MasterDiagnostic("[MME Milk Leaks]',service)
        self.assertIn('>= 60.0',service)
        self.assertNotIn('Debug.Notification',service)
        self.assertNotRegex(service,r'(tracked|visuals|started|maximumStages|visibleStages|busy)\s*==\s*None')
        self.assertIn('scanNow - lastScanTrace >= 60.0',service)
        self.assertIn('MMELeaks.ThresholdState',service)
    def test_milk_fx_dispatch_and_interruption(self):
        # Run the dispatch loop with two actors, including a duplicate roster slot.
        class Actors(list):
            def Find(self,actor):
                return self.index(actor) if actor in self else -1
        sent=[]
        def actor(name,amount):
            return NS(name=name,amount=amount,pending=False,external=False,source=0,
                      scene=None,milking=False,IsInCombat=lambda:False,GetCurrentScene=lambda:None,
                      SendModEvent=lambda effect:sent.append((name,effect)))
        a,b=actor('A',9),actor('B',10)
        mode=[3]
        manager=NS(GetLeakSource=lambda t:t.source)
        api=NS(Manager=lambda:manager,Provider=lambda:mode[0],Reserved=lambda t:t.pending,
               ExternalReason=lambda t:'DW milk effect' if t.external else '',ReserveRequest=lambda t,s,source:setattr(t,'pending',True),
               TraceDecision=lambda t,r:None)
        ns=dict(Actors=Actors,MMEMilkLeakAPI=api,Game=NS(GetPlayer=lambda:a),
                MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
                Quest=NS(GetQuest=lambda q:NS(MilkMaid=Actors([a,b,b,None]))),
                MME_Storage=NS(getMilkMaximum=lambda t:10,getMilkCurrent=lambda t:t.amount),
                IsNearbyMaid=lambda *args:True,MMEOStimIntegration=NS(IsActorBusy=lambda t:t.scene),
                MMESelfMilking=NS(GetInvalidReason=lambda t,*args:'milking' if t.milking else ''))
        code=read('Source/Scripts/MMEMilkFX.psc').replace('new Actor[128]','Actors([None]*128)')
        code=code.replace('MMEMilkLeaks oninus =','oninus =')
        for f,args in [('Effect','amount,capacity,wasBelow'),('BlockReason','target,oninus'),('Observe','below,radius')]:
            exec(translate(f,args,code),ns)
        observe=ns['Observe']
        below=observe(Actors(),2000)
        self.assertEqual(sent,[('B','MilkFX_Leak')])
        a.amount=10
        below=observe(below,2000)
        self.assertEqual(sent,[('B','MilkFX_Leak'),('A','MilkFX_Spurt')])
        a.pending=False
        sent.clear()
        for flag in ('scene','external','milking','source'):
            setattr(a,flag,True)
            below=observe(below,2000)
            setattr(a,flag,False)
        for mode[0] in (0,1,2):
            observe(below,2000)
        # A provider change between roster lookup and dispatch cancels the send.
        reads=iter([3,0])
        api.Provider=lambda:next(reads)
        observe(below,2000)
        self.assertFalse(sent)

    def test_milk_fx_fullness(self):
        ns={}
        source=read('Source/Scripts/MMEMilkFX.psc')
        exec(translate('Effect','amount,capacity,wasBelow',source),ns)
        effect=ns['Effect']
        below=False
        requests=[]
        for amount in (10,10,4,10,11,0,10):
            requests.append(effect(amount,10,below))
            below=amount<10
        self.assertEqual(requests,['MilkFX_Leak','MilkFX_Leak','','MilkFX_Spurt','MilkFX_Leak','','MilkFX_Spurt'])
        self.assertEqual(effect(1,0,True),'')
        self.assertNotIn('MilkFX_Stop',source)
        self.assertNotIn('setMilkCurrent',source)
        self.assertIn('target.SendModEvent(request)',source)
        self.assertIn('MMEOStimIntegration.IsActorBusy(target)',source)
        self.assertIn('oninus.GetLeakSource(target)',source)

    def test_milk_fx_install_and_fallback(self):
        tree=ET.fromstring(read('fomod/ModuleConfig.xml'))
        options=tree.findall(".//group[@name='Compatibility Patches']/plugins/plugin")
        names=[p.attrib['name'] for p in options]
        fx=options[names.index('Oninus Lactis milk leaking')+1]
        self.assertEqual(fx.attrib['name'],'Milk FX compatibility')
        self.assertEqual(fx.find('typeDescriptor/type').attrib['name'],'Optional')
        marker=fx.find('files/file').attrib
        self.assertTrue((ROOT/marker['source']).is_file())
        service=read('Source/Scripts/MMEMilkFX.psc')
        self.assertIn('Data/'+marker['destination'],service)
        self.assertIn('SKSE.GetPluginVersion("MilkFX")',service)
        for prefix in ('','fomod/choices/ostim-only/'):
            controller=read(prefix+'Source/Scripts/MMEAlertsController.psc')
            polling=controller.split('Function UpdatePolling()',1)[1].split('EndFunction',1)[0]
            self.assertIn('ConfigureLeakDeadline(now)',polling)
            self.assertIn('If milkLeakDue && UseMilkFX()',controller)
            self.assertRegex(controller,r'If MMEMilkLeakAPI.Provider\(\) == 2\s+MMEMilkLeakAPI.Observe')
            choice=controller.split('Bool Function HasMilkFX()',1)[1].split('EndFunction',1)[0]
            self.assertIn('If session != MilkFXSession',choice)
            self.assertIn('MilkFXReady = MMEMilkFX.Detect()',choice)
            self.assertIn('MilkFXBelow = new Actor[128]',choice)
            self.assertRegex(controller,r'MMEMilkFX.Observe\(MilkFXBelow, NearbyRange\)\s+milkLeakDue = False')
            self.assertIn('roster.Find(target) == i',service)
            self.assertIn('NextMilkLeakUpdate = now + 5.0',controller)

    def test_simplified_mcm_and_array_guards(self):
        mcm=read('Source/Scripts/MMEAlertsMCM.psc')
        self.assertNotIn('AddSliderOptionST("LeakIntensity"',mcm)
        self.assertNotIn('AddTextOptionST("LeakEditor"',mcm)
        self.assertIn('AddToggleOptionST("LeakDetected"',mcm)
        facade=read('Source/Scripts/MMEOriginalSettings.psc')
        self.assertNotRegex(facade,r'(?:maids|milk.MilkMaid)\s*==\s*None')
        self.assertIn('maids.Find(candidate) < 0',facade)
        self.assertIn("'MMEOriginalSettings'",read('tools/Test-ScanArrayContracts.ps1'))
    def test_leak_narration_removed_fullness_preserved(self):
        schema=json.loads(read('tools/narration-schema.json'))
        self.assertNotIn('MilkLeaks',schema)
        self.assertIn('Fullness',schema)
        self.assertFalse((ROOT/'SKSE/Plugins/StorageUtilData/MMEAlerts/Narration/MilkLeaks.json').exists())
        mcm=read('Source/Scripts/MMEAlertsMCM.psc')
        self.assertNotIn('State LeakNarration',mcm)
        self.assertNotIn('State LeakCooldown',mcm)
        self.assertNotIn('openMilkLeaksEditor',read('fomod/choices/maid-roster-ui/Magelight/mmeextensions/views/roster/dashboard.js'))
if __name__=='__main__':unittest.main()
