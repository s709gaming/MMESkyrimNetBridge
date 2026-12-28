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
        ns=dict(MMEExtensionsNative=NS(MilkFXState=lambda a:-1),OriginalActive=lambda a:False,Game=NS(GetModByName=lambda name:255,GetFormFromFile=lookup),
                StorageUtil=NS(GetIntValue=lambda *args:0))
        for name in ['IsDetected','HasDW','DWActive','OninusActive','ExternalReason','ExternalBusy']:
            args='' if name in ('IsDetected','HasDW') else 'target'
            exec(translate(name,args,code),ns)
        self.assertFalse(ns['ExternalBusy'](actor))
        self.assertEqual(lookups,[])
        ns['MMEExtensionsNative'].MilkFXState=lambda a:int(a is actor)
        self.assertEqual(ns['ExternalReason'](actor),'Milk FX active')
        self.assertFalse(ns['ExternalBusy'](other))
        ns['MMEExtensionsNative'].MilkFXState=lambda a:0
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
        self.assertIn('reason = ExternalReason(target)',code)
        for fn in ('Advance','YieldVisual'):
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

    def test_shared_dropdown_and_legacy_off(self):
        menu=read('Source/Scripts/MMEAlertsMCM.psc')
        catalog=read('Source/Scripts/MMEMenuCatalog.psc')
        self.assertIn('value == "External only"',catalog)
        self.assertIn('Return "Off|Original MME|Oninus Lactis NG|Milk FX"',read('Source/Scripts/MMEMilkLeakAPI.psc'))
        self.assertNotIn('MMEMilkLeakAPI.Provider() != 2',catalog)
        self.assertIn('Milk Maids leak when they reach the chosen fullness level.',menu)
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
                MMEExtensionsNative=NS(MilkLeakTime=lambda:clock[0],GetMovementSlapSession=lambda:clock[1]),
                MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
                ThroughClothing=lambda:True,YieldOriginal=lambda t:None,MMEOStimIntegration=NS(IsActorBusy=lambda a:False),
                Collecting=lambda a:False,TraceDecision=lambda a,r: events.append(r),Provider=lambda:1,GetLeakSource=lambda a:0,ExternalReason=lambda a:'',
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
            self.assertIn('MMEMilkLeakAPI.QueueAfter(akActor)',source)
            self.assertIn('if akActor.IsNearPlayer() && !MMEAlertsController.IsExtensionsEnabled()',source)
            self.assertIn('MMEMilkLeakAPI.AllowOriginal(akActor, False)',source)
        api=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertIn('choice != Provider()',api)
        self.assertIn('ExternalBusy(target)',api)
        self.assertIn('Reserved(target)',api)
        self.assertIn('MMEMilkLeakAPI.Provider() == 2',read('Source/Scripts/MMEMilkLeaks.psc'))
        self.assertIn('body.milkLeakProvider',read('Source/Scripts/MMEAlertsMCM.psc'))

    def test_visual_leaks_allow_furniture_but_keep_busy_guards(self):
        service=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertNotIn('bInFurniture',service)
        for sit,furniture in [(0,None),(3,'chair'),(0,'leaning desk'),(4,'chair')]:
            flags={'combat':False,'scene':None,'framework':False,'milk':''}
            actor=NS(IsChild=lambda:False,IsDead=lambda:False,IsDisabled=lambda:False,
                     Is3DLoaded=lambda:True,GetDistance=lambda other:10,
                     IsInCombat=lambda:flags['combat'],GetCurrentScene=lambda:flags['scene'],
                     GetSitState=lambda:sit,GetFurnitureReference=lambda:furniture)
            ns={'Game':NS(GetPlayer=lambda:None),
                'MMEOStimIntegration':NS(IsActorBusy=lambda target:flags['framework']),
                'MMEState':NS(Milk=lambda:NS(BeingMilkedPassive=None)),
                'MMEArmorScript':NS(IsMMEMilkMaid=lambda *args:True),
                'StorageUtil':NS(GetIntValue=lambda *args:int(bool(flags['milk']))),
                'Collecting':lambda actor:flags.get('gear',False)}
            ns['ThroughClothing']=lambda:True
            exec(translate('BlockReason','target,afterMilking=False',service),ns)
            self.assertEqual(ns['BlockReason'](actor),'')
            flags['combat']=True;self.assertEqual(ns['BlockReason'](actor),'')
            flags['gear']=True;self.assertEqual(ns['BlockReason'](actor),'milk collected by equipment')
            flags['gear']=False
            flags['scene']='scene';self.assertEqual(ns['BlockReason'](actor),'scene active');flags['scene']=None
            flags['framework']=True;self.assertEqual(ns['BlockReason'](actor) , 'scene active');flags['framework']=False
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
        for contract in ['existing spray','effect pending','external request/disabled during setup','yield to external spray']:
            self.assertIn(contract,service+read('Source/Scripts/MMEMilkLeakAPI.psc'))
        self.assertIn('IsEquipped(ExternalArmor)',service)
        self.assertIn('Form visualArmor = GetBaseObject()',visual)
        self.assertIn('!wearer.IsEquipped(visualArmor)',visual)
        self.assertNotIn('GetBaseObject()',visual.split('Utility.Wait(0.1)',1)[1])
    def test_no_milk_consumption_conversion_or_movement_lock(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        service+=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertNotRegex(service,r'\.(?:setMilkCurrent|changeMilkCurrent|MilkMaidAdd|DisablePlayerControls|SetUnconscious|SetDontMove|SendAnimationEvent)\(')
        self.assertIn('100.0 * amount / capacity',service)
        self.assertIn('MMEArmorScript.IsMMEMilkMaid(target, milk)',service)
        self.assertIn('target.IsChild()',service)
        self.assertIn('MMEOStimIntegration.IsActorBusy(target)',service)
        self.assertNotIn('MMESelfMilking.GetInvalidReason',service)
        self.assertIn('milk.BeingMilkedPassive',service)
    def test_sustained_low_and_threshold_exit(self):
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        advance=service.split('Function Advance(Int slot)',1)[1].split('EndFunction',1)[0]
        self.assertIn('If stage < 0\n        stage = 0',advance)
        self.assertIn('MMEMilkLeakAPI.Percent(target) < MMEMilkLeakAPI.Threshold()',advance)
        self.assertIn('reason = "fullness below threshold"',advance)
        self.assertNotIn('sequence complete',advance)
        self.assertIn('If visibleStages[slot] != stage',advance)
        self.assertIn('elapsed >= durations[slot]',service)
        self.assertNotIn('Narrate(',service)
        self.assertNotIn('SkyrimNet',service)
        self.assertNotIn('RegisterForUpdate(',service)
        self.assertIn('Quest.GetQuest("OninusLactis")',read('fomod/choices/milk-leaks/Source/Scripts/MMELeakVisual.psc'))
        self.assertIn('rightOffset[0] = -offset[0]',read('fomod/choices/milk-leaks/Source/Scripts/MMELeakVisual.psc'))
    def test_optional_installation_and_defaults(self):
        api=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertIn('Game.GetModByName("MME Extensions - Milk Leaks.esp") == 255',api)
        self.assertNotIn('milkLeakIntensity',api)
        self.assertIn('maximumStages[slot] = intensity',read('Source/Scripts/MMEMilkLeaks.psc'))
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
        self.assertNotIn('MMEMilkLeakAPI.Observe',scan)
        self.assertEqual(controller.count('MMEMilkLeakAPI.Observe('),1)
        self.assertIn('If provider > 0 && MMEMilkLeakAPI.NeedsWatch()',controller)
        self.assertIn('NextOriginalCleanup',controller)
        service=read('Source/Scripts/MMEMilkLeaks.psc')
        self.assertIn('MMELog.MasterDiagnostic("[MME Milk Leaks]',service)
        self.assertIn('>= 60.0',service)
        self.assertNotIn('Debug.Notification',service)
        self.assertNotRegex(service,r'(tracked|visuals|started|maximumStages|visibleStages|busy)\s*==\s*None')
        self.assertNotRegex(service,r'(durations|triggers)\\s*==\\s*None')
        self.assertNotIn('below != None',read('Source/Scripts/MMEMilkLeakAPI.psc'))

    def test_request_lock_and_failed_dispatch(self):
        source=read('Source/Scripts/MMEMilkLeakAPI.psc')
        active=set()
        sent=[]
        def acquire(a):
            if a in active:return 0
            active.add(a)
            return 1
        def dispatch(a,*args):
            sent.append(a)
            self.assertFalse(ns['RequestLeak'](a,'test',1,10))
            return 'blocked' if a=='B' else ''
        ns=dict(MMEExtensionsNative=NS(BeginMilkLeak=acquire,EndMilkLeak=lambda a,t:active.remove(a),GetMovementSlapSession=lambda:1),
                Dispatch=dispatch,TraceDecision=lambda *a:None,ProviderName=lambda:'Milk FX')
        exec(translate('RequestLeak','target,cause,intensity,duration',source),ns)
        for a in ('A','B','A'):
            self.assertEqual(ns['RequestLeak'](a,'test',2,15),a=='A')
        self.assertFalse(active)
        for bad in (('A','',0,10),('A','test',3,10),('A','test',0,0),('A','test',0,61)):
            self.assertFalse(ns['RequestLeak'](*bad))
        self.assertEqual(sent,['A','B','A'])

    def test_shared_roster_timing(self):
        class Actors(list):
            @property
            def Length(self):return len(self)
            def Find(self,a):return self.index(a) if a in self else -1
        def actor(amount):
            return NS(amount=amount,Is3DLoaded=lambda:True,IsDisabled=lambda:False,IsChild=lambda:False,
                      IsDead=lambda:False,GetDistance=lambda p:10)
        a,b=actor(4),actor(5)
        roster=Actors([a,b,None,b])
        sent=[]
        flags=[True,0,0]
        def read_value(t,k,d=0):
            return {'MME.MilkMaid.MilkCount':t.amount,'MME.MilkMaid.MilkMaximum':10,
                    'MMELeaks.LastSession':8,'MMELeaks.Provider':flags[1],'MMELeaks.Next':flags[2]}.get(k,d)
        ns=dict(Actors=Actors,MMEState=NS(Milk=lambda:NS(MilkMaid=roster)),Automatic=lambda:flags[0],
                Provider=lambda:flags[1],MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
                Game=NS(GetPlayer=lambda:a),Threshold=lambda:50,Utility=NS(GetCurrentRealTime=lambda:100),
                ImpactEnabled=lambda:True,Duration=lambda:15,MMEExtensionsNative=NS(
                    LeakWatchActors=lambda roster,radius:Actors(x for i,x in enumerate(roster) if x and roster.Find(x)==i
                        and x.Is3DLoaded() and not x.IsDead() and not x.IsDisabled() and not x.IsChild() and x.GetDistance(a)<=radius),
                    WatchMilkImpacts=lambda actors:None,MilkLeakTime=lambda:100,GetMovementSlapSession=lambda:8),MMEArmorScript=NS(IsMMEMilkMaid=lambda *a:True),
                StorageUtil=NS(GetFloatValue=read_value,GetIntValue=read_value),RequestLeak=lambda *x:sent.append(x))
        code=read('Source/Scripts/MMEMilkLeakAPI.psc').replace('new Actor[128]','Actors([None]*128)')
        exec(translate('FullnessStage','amount,capacity,limit,wasBelow',code),ns)
        exec(translate('Observe','below,radius',code),ns)
        for provider in (0,1,2,3):
            flags[:]=[True,provider,0]
            sent.clear()
            a.amount=4
            below=ns['Observe'](Actors(),2000)
            self.assertFalse(sent, 'starting full must stay silent')
            flags[2]=120
            a.amount=5
            sent.clear()
            below=ns['Observe'](below,2000)
            self.assertEqual(sent,[(a,'fullness',2,15)] if provider else [])
            sent.clear()
            for _ in range(6):
                below=ns['Observe'](below,2000)
            self.assertFalse(sent)
            a.amount=3
            below=ns['Observe'](below,2000)
            a.amount=6
            below=ns['Observe'](below,2000)
            self.assertEqual(sent,[(a,'fullness',2,15)] if provider else [])
            flags[0]=False
            flags[2]=0
            sent.clear()
            ns['Observe'](below,2000)
            self.assertFalse(sent)

    def test_one_impact_and_one_notice_per_confirmed_leak(self):
        source=read('Source/Scripts/MMEMilkLeakAPI.psc')
        ns={}
        exec(translate('ImpactReady','cause,elapsed,cooldown,lastWasStagger',source),ns)
        for last in (False,True):
            for cause in ('stagger','knockback'):
                ready=ns['ImpactReady']
                self.assertFalse(ready(cause,0.5,15,last))
                self.assertEqual(ready(cause,5,15,last),last and cause=='knockback')
                self.assertTrue(ready(cause,15,15,last))
        self.assertEqual(source.count('Confirmed(target, cause)'),1)
        self.assertIn('If choice != 3 && choice == Provider()',source)
        self.assertEqual(len(re.findall(r'MMELocalization.Text\("[^"]*\{actor\}',source)),5)
        # Only SkyrimNet context depends on combat. Leak triggers and notices still work outside it.
        before, fact = source.split('Function CombatFact(',1)
        fact, after = fact.split('EndFunction',1)
        self.assertNotIn('IsInCombat(', before + after)
        self.assertIn('!target.IsInCombat()',fact)
        self.assertNotIn('DirectNarration',fact)
        self.assertIn('If cause == "stagger" || cause == "knockback"\n        CombatFact(target,cause)',after)
        self.assertNotIn('MilkSelf',source.split('Function BlockReason(')[1].split('EndFunction')[0])

    def test_confirmed_combat_fact_cooldown(self):
        source = read('Source/Scripts/MMEMilkLeakAPI.psc')
        state, events = {}, []
        config = NS(combat=False, now=10, session=1, result=0)
        target = NS(IsInCombat=lambda:config.combat,GetDisplayName=lambda:'Lydia')
        def register(*args):
            events.append(args)
            return config.result
        def put(_, key, value): state[key]=value
        def get(_, key, default=0): return state.get(key,default)
        storage = NS(GetFloatValue=get,GetIntValue=get,SetFloatValue=put,SetIntValue=put,
                     IntListAdd=lambda *_:0,IntListRemove=lambda *_:None)
        ns = dict(false=False,StorageUtil=storage,MMEAlertsSkyrimNet=NS(IsAvailable=lambda:True),
                  SkyrimNetApi=NS(RegisterShortLivedEvent=register),
                  MMEExtensionsNative=NS(GetMovementSlapSession=lambda:config.session,MilkLeakTime=lambda:config.now),
                  JsonUtil=NS(GetIntValue=lambda *_:1), MMELog=NS(MasterDiagnostic=lambda *_:None,Alarm=lambda *_:None))
        exec(translate('CombatFact','target,cause',source).replace('+ target +','+ str(target) +').replace('+ result','+ str(result)'),ns)
        send=ns['CombatFact']
        send(target,'stagger')
        self.assertEqual(events,[])
        config.combat=True
        send(target,'knockback')
        self.assertIn('knocked back',events[0][2])
        self.assertEqual(events[0][4:],(30000,target,None))
        config.now=309.9
        send(NS(IsInCombat=lambda:True),'stagger')
        self.assertEqual(len(events),1)
        config.now=310
        send(target,'stagger')
        self.assertIn('staggered',events[1][2])
        config.session=2
        config.result=-1
        send(target,'stagger')
        config.result=0
        send(target,'stagger')
        self.assertEqual(len(events),4)

    def test_cleanup_reclaims_only_owned_effects(self):
        service=read('Source/Scripts/MMEMilkLeakAPI.psc')
        self.assertIn('stale && owner != -1 && OriginalActive(target)',service)
        self.assertIn('StorageUtil.FormListAdd(None, "MMELeaks.Originals", target, False)',service)
        cpp=read('src/MovementSoundPlayback.cpp')
        self.assertIn('state.puddles.contains(id)',cpp)
        self.assertIn('CleanupSpills(data, true)',cpp)
        self.assertIn('parent->DetachChild',cpp)
        model=(ROOT/'meshes/MMEExtensions/MilkSpill.nif').read_bytes()
        for tag in (b'bhk',b'BSWaterShaderProperty'):
            self.assertNotIn(tag,model)
        self.assertIn('parent->world.Invert() * placement',cpp)
        self.assertIn('parent->AttachChild(model.get()',cpp)
        self.assertIn(b'NiAlphaProperty',model)
        for name in (rb'textures\puddle\decalpuddles.dds',rb'textures\puddle\decalpuddles_n.dds'):
            self.assertIn(name,model.lower())
        self.assertNotIn(b'milkspill.dds',model.lower())
        self.assertNotIn('MilkSpill.dds',read('build-package.ps1'))

    def test_shared_fullness_boundaries_and_milk_fx(self):
        ns={}
        source=read('Source/Scripts/MMEMilkLeakAPI.psc')
        exec(translate('FullnessStage','amount,capacity,limit,wasBelow',source),ns)
        for limit in (1,50,80,100):
            for amount in (0,limit-.01,limit,limit+1):
                for prior in (False,True):
                    self.assertEqual(ns['FullnessStage'](amount,100,limit,prior),-1 if amount<limit else 2 if prior else 0)
        self.assertEqual(ns['FullnessStage'](1,0,100,True),-1)
        fx=read('Source/Scripts/MMEMilkFX.psc')
        sent=[]
        guards=[]
        watched=[]
        ns['MMEExtensionsNative']=NS(ExpectMilkFX=lambda actor,spurt:watched.append(spurt),MilkFXState=lambda a:-1)
        ns['MMEMilkLeakAPI']=NS(ReserveRequest=lambda actor,seconds,event:guards.append(seconds))
        exec(translate('Play','target,intensity,duration',fx),ns)
        for level in (0,1,2):ns['Play'](NS(SendModEvent=lambda *a:sent.append(a)),level,5+10*level)
        self.assertEqual(sent,[('MilkFX_Leak','',5),('MilkFX_Leak','',15),('MilkFX_Spurt','',0)])
        self.assertEqual(guards,[5,15,6])
        self.assertEqual(watched,[False,False,True])
        ns['MMEExtensionsNative'].MilkFXState=lambda a:0
        ns['Play'](NS(SendModEvent=lambda *a:sent.append(a)),1,60)
        self.assertEqual(guards[-1],2)
        self.assertEqual(sent[-1],('MilkFX_Leak','',60))
        self.assertNotIn('MilkFX_Stop',fx)
        self.assertNotIn('setMilkCurrent',fx)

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
            self.assertIn('MMEMilkLeakAPI.Observe(MilkFXBelow, NearbyRange)',controller)
            self.assertIn('RegisterForModEvent("MMEExtensions_DWMilk", "OnDWMilk")',controller)
            choice=controller.split('Bool Function HasMilkFX()',1)[1].split('EndFunction',1)[0]
            self.assertIn('If session != MilkFXSession',choice)
            self.assertIn('MilkFXReady = MMEMilkFX.Detect()',choice)
            self.assertIn('MilkFXBelow = new Actor[128]',controller)
            self.assertIn('LeakWatchActors(milk.MilkMaid, radius)',read('Source/Scripts/MMEMilkLeakAPI.psc'))
            watch = read('src/Plugin.cpp').split('LeakWatchActors(RE::StaticFunctionTag*',1)[1].split('return result;\n    }',1)[0]
            for guard in ('seen.insert(actor->GetFormID()).second','Is3DLoaded()', 'actor->IsDisabled()', 'actor->IsDead()', 'actor->IsChild()', 'GetDistance(origin) <= radius'):
                self.assertIn(guard,watch)
            self.assertIn('cell != here && (cell->IsInteriorCell() || here->IsInteriorCell()',watch)
            self.assertIn('player->GetWorldspace() != actor->GetWorldspace()',watch)
            self.assertIn('actor->IsDeleted()',watch)
            self.assertIn('NextMilkLeakUpdate = now + 5.0',controller)

    def test_simplified_mcm_and_array_guards(self):
        mcm=read('Source/Scripts/MMEAlertsMCM.psc')
        self.assertNotIn('AddSliderOptionST("LeakIntensity"',mcm)
        self.assertNotIn('AddTextOptionST("LeakEditor"',mcm)
        self.assertIn('AddToggleOptionST("LeakAtCapacity"',mcm)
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
