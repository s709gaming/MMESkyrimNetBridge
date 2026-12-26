"""Execute production readiness guards with mocked engine boundaries; no runtime acceptance claim."""
from pathlib import Path
from types import SimpleNamespace as NS
import re
import unittest
from test_tentacle_tiers import translate, Memory
ROOT = Path(__file__).resolve().parents[1]
BRIDGE = (ROOT/'Source/Scripts/MMEArousalBridge.psc').read_text()
ELSIE = (ROOT/'Source/Scripts/MMEElsieBreastfeeding.psc').read_text()

class Store(Memory):
    UnsetIntValue = Memory.UnsetFloatValue

class Guards(unittest.TestCase):
    def setUp(self):
        self.mods = {'SexLabAroused.esm'}
        self.legacy = True
        self.now = 0.0
        self.session = 1
        self.maids = None
        self.routes = {}
        self.pending = []
        self.lookups = []
        self.reads = []
        self.alarms = []
        self.traces = []
        self.framework = NS(slaArousalBlocked=object(), slaArousal=object(), slaExposure=object(),
                            GetActorArousal=lambda actor: self.reads.append(actor) or 65)
        self.ns = {'Game':NS(IsPluginInstalled=lambda mod:mod in self.mods, GetFormFromFile=self.form),
                   'Legacy':lambda framework:framework if self.legacy else None,
                   'Utility':NS(GetCurrentRealTime=lambda:self.now), 'StorageUtil':Store(),
                   'MMEExtensionsNative':NS(GetMovementSlapSession=lambda:self.session, GetArousalFrameworkKind=lambda framework:1 if self.legacy else 0),
                   'MMELog':NS(MasterDiagnostic=self.traces.append, Alarm=self.alarms.append)}
        source = BRIDGE.replace('framework as Quest','framework').replace('(framework) as slaUtilScr','Legacy(framework)').replace(' as slaFrameworkScr','').replace(' as Faction','')
        source = re.sub(r'(?m)^(\s*)(slaFrameworkScr|slaUtilScr|Faction) ',r'\1',source)
        source = source.replace('+ actorRef', '+ str(actorRef)')
        source = source.replace('+ StorageUtil.GetIntValue(None, healthKey, 0)', '+ str(StorageUtil.GetIntValue(None, healthKey, 0))')
        for name,args in [('IsAvailable',''),('IsReady','actorRef=None'),('ResolveFramework','actorRef'),('ReadArousal','actorRef,provider'),('GetCurrentArousal','actorRef')]:
            exec(translate(name,args,source),self.ns)
        exec(translate('IsDetected','',ELSIE),self.ns)
    def form(self, ident, mod):
        self.lookups.append((ident,mod))
        if mod not in self.mods: raise AssertionError('Missing plugin was queried')
        return self.framework
    def test_absent_optional_plugins_never_query_forms(self):
        self.mods.clear()
        self.assertFalse(self.ns['IsDetected']())
        self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual([],self.lookups)
        self.assertEqual([],self.alarms)
    def test_healthy_legacy_uses_authoritative_read(self):
        self.assertEqual(65,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual(['actor'],self.reads)
        self.assertEqual(1,len(self.lookups))
    def scan(self, actors):
        # Exercise the production loop up to the point where a reaction is chosen.
        src=(ROOT/'Source/Scripts/MMEArousalEffects.psc').read_text()
        tier = translate('DetermineTier','arousal,thresholds',src)
        src=src.split('    If MMELog.IsDiagnosticEnabled()',1)[0]+'    Return selectedActor, selectedTier, selectedArousal\nEndFunction'
        src=src.replace('Quest provider =','Actor provider =').replace('Faction maidFaction =','Actor maidFaction =')
        # A bare Papyrus array starts as None. Python would read an unbound local.
        src=re.sub(r'(?m)^( +Int\[\] \w+)[ \t]*$',r'\1 = None',src)
        src=re.sub(r'(?m)^( +)MMELog\..*',r'\1pass',src)
        store=self.ns['StorageUtil']
        store.GetStringValue=store.GetFloatValue
        def in_faction(a):
            return self.maids is None or a in self.maids
        self.ns['MMEExtensionsNative'].RoomMaidFacts=lambda actors,faction:[
            -1 if a is None else int(in_faction(a)) for a in actors]
        self.threshold_reads=0
        def thresholds():
            self.threshold_reads+=1
            return [20,50,80]
        env=dict(self.ns, IsEnabled=lambda:True, ClearAlarm=lambda k:None, GetNormalizedThresholds=thresholds,
                 IsValidCandidate=lambda a:a is not None, GetSettingsFile=lambda:'',
                 MMEState=NS(Milk=lambda:NS(MilkMaidFaction=object())),
                 MMEArmorScript=NS(IsMMEMilkMaid=lambda a,m:in_faction(a) or store.HasFloatValue(a,'MME.MilkMaid.Level')),
                 JsonUtil=NS(GetIntValue=lambda f,k,d:self.routes.get(k,d)),
                 QueueReaction=lambda *args:self.pending.append(args),
                 ClearPendingReaction=lambda a:store.UnsetIntValue(a,'MMEExtensions.ArousalEffects.PendingTier'),
                 MMEArousalBridge=NS(ResolveFramework=self.ns['ResolveFramework'],ReadArousal=self.ns['ReadArousal']))
        env['Utility'].RandomInt=lambda *a:1
        exec(tier,env)
        exec(translate('NeedsReading','maid,everyone,pendingTier,suppressed',src),env)
        exec(translate('ProcessScan','scannedActors,background',src),env)
        return env['ProcessScan'](actors,True)

    def test_current_membership_and_quiet_reentry(self):
        store = self.ns['StorageUtil']
        key = 'MMEExtensions.ArousalEffects.'
        self.maids = set()
        store.SetIntValue(1, 'MMEExtensions.KnownMilkmaid', 1)
        store.SetIntValue(1, key+'Tier', 1)
        self.scan([1,2,None])
        self.assertEqual(self.threshold_reads, 0)
        self.assertEqual((self.lookups,self.reads), ([],[]))
        self.maids.add(1)
        store.SetFloatValue(2, 'MME.MilkMaid.Level', 0.)
        self.scan([1,2,3])
        self.assertEqual(self.threshold_reads, 1)
        self.assertEqual(self.reads, [1,2])
        self.assertEqual(self.pending, [])
        self.framework.GetActorArousal = lambda a:85
        self.scan([1,2,3])
        self.assertEqual(self.pending, [(1,3,'Milk Maid'),(2,3,'Milk Maid')])
        self.maids.clear()
        store.SetIntValue(1, key+'PendingTier', 2)
        store.SetFloatValue(1, key+'PendingRoute', 'Milk Maid')
        self.assertIsNone(self.scan([1])[0])
        self.assertEqual(store.GetIntValue(1,key+'PendingTier'), 0)
        self.scan([1])
        self.maids.add(1)
        self.pending.clear()
        self.scan([1])
        self.assertEqual(self.pending, [])

    def test_bystander_drink_armor_and_route_settings(self):
        store = self.ns['StorageUtil']
        key = 'MMEExtensions.ArousalEffects.'
        self.maids = {3}
        self.routes['enableArousalMilkMaidRoute'] = 0
        store.SetIntValue(1,key+'PendingTier',2)
        store.SetFloatValue(1,key+'PendingRoute','milk drink')
        store.SetIntValue(2,'MMEExtensions.Tentacle.SuppressCrossing',1)
        self.assertEqual(self.scan([1,2,3]), (1,2,65))
        self.assertEqual(self.reads, [1,2])
        self.reads.clear()
        self.scan([1,2,3])
        self.assertEqual(self.reads, [])
        self.routes['enableArousalEveryoneRoute'] = 1
        self.scan([1,2,3])
        self.assertEqual(self.reads, [1,2,3])

    def test_startup_shares_inflight_work_and_resets_on_load(self):
        src = (ROOT/'Source/Scripts/MMEAlertsController.psc').read_text()
        store = self.ns['StorageUtil']
        store.GetStringValue = store.GetFloatValue
        store.SetStringValue = store.SetFloatValue
        self.ns['MMEExtensionsNative'].GetMovementSlapSession = lambda:str(self.session)
        calls = []
        def initialize(report):
            calls.append(self.session)
            if len(calls) == 1:
                self.ns['StartControllerOnce'](False)
        self.ns['InitializeController'] = initialize
        exec(translate('StartControllerOnce','reportStatus',src),self.ns)
        for session in (1,1,1,2,2):
            self.session = session
            self.ns['StartControllerOnce'](True)
        self.assertEqual(calls, [1,2])
        self.assertNotIn((None,'MME.Startup.1'), store.values)

    def test_scan_one_quest_individual_reads_and_no_repeat_writes(self):
        self.pending=[]
        self.framework.GetActorArousal=lambda actor:self.reads.append(actor) or actor
        self.scan([None])
        self.assertEqual(self.lookups,[])
        actors=list(range(5,75,10))
        self.scan(actors)
        self.assertEqual(self.reads,actors)
        self.assertEqual(len(self.lookups),1)
        store=self.ns['StorageUtil']
        key='MMEExtensions.ArousalEffects.'
        self.assertEqual([store.GetIntValue(a,key+'Tier') for a in actors],[0,0,1,1,1,2,2])
        writes=[]
        original=store.SetIntValue
        store.SetIntValue=lambda a,k,v:writes.append(k) or original(a,k,v)
        self.scan(actors)
        self.assertEqual(len(self.lookups),2)
        self.assertEqual(writes,[])
        self.assertEqual(self.pending,[])
        store.SetIntValue(5,key+'PendingTier',2)
        store.SetStringValue=store.SetFloatValue
        store.SetStringValue(5,key+'PendingRoute','milk drink')
        self.assertEqual(self.scan(actors),(5,2,5))
        store.SetIntValue(5,'MMEExtensions.Tentacle.SuppressCrossing',1)
        self.framework.GetActorArousal=lambda a:90
        self.scan([5,15])
        self.assertEqual(self.pending,[(15,3,'Milk Maid')])

    def test_scan_rechecks_session_and_retries_unavailable_provider(self):
        self.pending=[]
        def change_session(a):
            self.session+=1
            return 55
        self.framework.GetActorArousal=change_session
        self.scan([1,2])
        self.assertEqual(len(self.lookups),2)
        self.framework.slaArousal=None
        self.scan([1,2,3])
        self.assertEqual(len(self.lookups),3)
        self.assertEqual(self.threshold_reads,0)
        self.now=4.9
        self.framework.slaArousal=object()
        self.scan([1,2])
        self.assertEqual(len(self.lookups),3)
        self.now=5.
        self.scan([1])
        self.assertEqual(len(self.lookups),4)
        self.assertEqual(self.threshold_reads,1)

    def test_missing_legacy_property_backoff_alarm_and_recovery(self):
        self.framework.slaArousalBlocked = None
        for moment in (0,1,5,10,30,35,40):
            self.now = moment
            self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual([],self.reads)
        self.assertEqual(1,len(self.alarms))
        # One backoff request at t=1 did not re-resolve the third-party quest.
        self.assertEqual(6,len(self.lookups))
        self.framework.slaArousalBlocked = object()
        self.now = 45
        self.assertEqual(65,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual(1,len(self.alarms))
    def test_modern_osl_ng_do_not_touch_legacy_properties(self):
        self.legacy = False
        del self.framework.slaArousalBlocked
        del self.framework.slaArousal
        del self.framework.slaExposure
        self.assertEqual(65,self.ns['GetCurrentArousal']('actor'))
    def test_plugin_name_does_not_bypass_a_broken_legacy_script(self):
        self.mods.add('OSLAroused.esp')
        self.framework.slaArousalBlocked=None
        self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual([],self.reads)
    def test_missing_quest_does_not_try_an_event_or_read(self):
        self.framework = None
        self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual([],self.reads)
        mutation=BRIDGE.split('Bool Function SendAmount(',1)[1].split('EndFunction',1)[0]
        self.assertLess(mutation.index('!IsReady(target)'), mutation.index('framework.UpdateActorExposure'))
        self.assertNotIn('ModEvent.Create',mutation)
    def test_missing_exposure_and_arousal_are_blocked_before_api(self):
        for prop in ('slaExposure','slaArousal'):
            previous = getattr(self.framework,prop)
            setattr(self.framework,prop,None)
            self.session += 1
            self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
            self.assertEqual([],self.reads)
            setattr(self.framework,prop,previous)
    def test_unknown_scan_clears_pending_and_rebaselines(self):
        source=(ROOT/'Source/Scripts/MMEArousalEffects.psc').read_text()
        branch=source.split('; Unknown arousal must not become zero',1)[1].split('EndIf',1)[0]
        self.assertIn('ClearPendingReaction(candidate)',branch)
        self.assertIn('UnsetIntValue(candidate, "MMEExtensions.ArousalEffects.Generation")',branch)
        self.assertIn('UnsetIntValue(candidate, "MMEExtensions.ArousalEffects.Tier")',branch)
    def test_unavailable_native_metadata_suspends_api(self):
        self.ns['MMEExtensionsNative'].GetArousalFrameworkKind=lambda framework:-1
        self.assertEqual(-1,self.ns['GetCurrentArousal']('actor'))
        self.assertEqual([],self.reads)
    def test_native_checks_framework_parent_not_quest_sibling(self):
        source=(ROOT/'src/Plugin.cpp').read_text().split('std::int32_t GetArousalFrameworkKind(',1)[1].split('enum class SocialVenueKind',1)[0]
        self.assertIn('GetScriptObjectTypeNoLoad("slaFrameworkScr", type)',source)
        self.assertNotIn('FindBoundObject',source)
    def test_load_session_discards_backoff(self):
        self.framework.slaArousalBlocked=None
        self.ns['GetCurrentArousal']('actor')
        self.framework.slaArousalBlocked=object()
        self.session+=1
        self.assertEqual(65,self.ns['GetCurrentArousal']('actor'))
    def test_actual_armor_conditions_preserve_naked_and_special_routes(self):
        for path in ['Source/MMECompatibilityOverrides/MilkPlayerLoadGame.psc',
                     'fomod/choices/sexlab-pplus/Source/Scripts/MilkPlayerLoadGame.psc']:
            source=(ROOT/path).read_text().split('Function Orgasm(',1)[1].split('EndFunction',1)[0]
            first=source.split('if maidArmor != none &&',1)[1].split('if StorageUtil.GetIntValue',1)[0]
            first='maidArmor != none &&'+first
            second=source.split('elseif maidArmor != none &&',1)[1].split('MME_Storage.changeMilkCurrent',1)[0]
            second='maidArmor != none &&'+second
            def expression(text):
                text=text.replace('\\','').replace('&&',' and ').replace('||',' or ').replace(' as Armor','')
                return ' '.join(re.sub(r'\bnone\b','None',text,flags=re.I).split())
            # No armor is an ordinary milking route; SLSD remains independent of armor.
            for name,kind,slsd,expected in [('',0,False,(False,False)),('',0,True,(True,False)),
                                          ('Cow outfit',0,False,(True,False)),('robe',2,False,(False,True)),
                                          ('robe',3,False,(False,True)),('Tentacle Armor',0,False,(False,True))]:
                env={'maidArmor':None if name=='' else object(), 'maidArmorName':name, 'akActor':'actor',
                     'MilkQ':NS(MilkCuirass=object(),MilkCuirassFuta=object(),MMEExtSLSDCheck=lambda actor:slsd),
                     'MMEItemAttachments':NS(GetClassFast=lambda actor,armor:kind),
                     'MMEArmorNames':NS(IsMoraChestName=lambda text:text in ("C5Kev's Herme Mora Cuirass Bikini", "C5Kev's Herme Mora Cuirass 1-Pc")),
                     'StringUtil':NS(Find=lambda text,part:text.find(part))}
                actual=tuple(bool(eval(expression(text),{},env)) for text in (first,second))
                self.assertEqual(expected,actual,(path,name,kind,slsd))
    def test_both_orgasm_facades_guard_name_without_naked_return(self):
        for path in ['Source/MMECompatibilityOverrides/MilkPlayerLoadGame.psc',
                     'fomod/choices/sexlab-pplus/Source/Scripts/MilkPlayerLoadGame.psc']:
            source=(ROOT/path).read_text().split('Function Orgasm(',1)[1].split('EndFunction',1)[0]
            self.assertNotRegex(source,r'(?i)maidArmor\.getname\(\).*\\')
            fragment=source.split('String maidArmorName = ""',1)[1].split('if maidArmor != none',1)[0]
            self.assertRegex(fragment,r'(?s)If maidArmor != None\s+maidArmorName = maidArmor.GetName\(\)\s+Else')
            self.assertNotIn('Return',fragment)
            self.assertIn('MilkQ.PostMilk(akActor)',source)

if __name__=='__main__': unittest.main()

