"""Run the shipped scan decisions with fake actors, clocks and storage."""
from itertools import product
import json
from pathlib import Path
from types import SimpleNamespace as NS
import unittest
from test_tentacle_tiers import translate, Memory, ActorSnapshot
from test_direct_prompt_state import Store

ROOT = Path(__file__).resolve().parents[1]


def source(name, folder=ROOT):
    return (folder/'Source/Scripts'/('MME'+name+'.psc')).read_text(encoding='utf-8-sig')


class Performance(unittest.TestCase):
    def test_room_drops_disabled_actors_before_rebuilding_prompt_state(self):
        native = (ROOT/'src/Plugin.cpp').read_text(encoding='utf-8')
        scan = native.split('std::vector<RE::Actor*> GetNearbyActors(', 1)[1].split('return result;\n    }', 1)[0]
        reject = scan.split('processLists->ForAllActors', 1)[1].split('return RE::BSContainer::ForEachResult::kContinue;', 1)[0]
        for check in ('actor->IsDeleted()', 'actor->IsDisabled()', '!actor->Is3DLoaded()'):
            self.assertIn(check, reject)
        self.assertEqual(scan.count('result.push_back(player)'), 1)

    def test_drawn_milk_magic_prevents_only_the_player_fullness_pose(self):
        code = translate('FullnessPoseEnabled', 'candidate,crossing', source('SkyrimNetVoiceControls'))
        for player, ready, crossing in product((False, True), (False, True), (1, 2)):
            actor = object()
            env = dict(Game=NS(GetPlayer=lambda: actor if player else None), JsonUtil=NS(GetIntValue=lambda *args: 1),
                       MMEExtensionsNative=NS(MilkCastingReady=lambda who: ready))
            exec(code, env)
            self.assertEqual(env['FullnessPoseEnabled'](actor,crossing), not (player and ready))

    def test_draw_during_pose_never_resets_casting_or_leaks_the_lock(self):
        for owner, optional in [('ArousalAnimation.female.2', True), ('FullnessAnimation.PLAYER.1', True),
                                ('ArmorReaction.PLAYER', True), ('Tentacle Effects', False), ('Preview', False)]:
            for drawn in (True, False):
                events = []
                env = dict(MMEExtensionsNative=NS(MilkCastingReady=lambda actor: drawn), StringUtil=NS(Find=str.find),
                           MMEAnimationSafety=NS(TryAcquire=lambda *_: True, GetResetBlockReason=lambda *_: '',
                                                Release=lambda *_: events.append('release')),
                           Report=lambda *_: None, Quest=NS(GetQuest=lambda _: None), GetActorName=str,
                           UnlockMovement=lambda *_: events.append('unlock'),
                           Debug=NS(SendAnimationEvent=lambda actor, event: events.append(event)))
                for name, args in [('YieldToCasting','target,owner'), ('AcquirePose','target,owner,requestLabel,diagnostic'),
                                   ('Reset','target,owner,requestLabel,diagnostic')]:
                    exec(translate(name, args, source('ReactionAnimation')), env)
                skip = optional and drawn
                self.assertEqual(env['AcquirePose']('player', owner, '', False), not skip)
                self.assertEqual(events, ['release'] if skip else [])
                events.clear()
                env['Reset']('player', owner, '', False)
                self.assertEqual(events, ([] if skip else ['IdleForceDefaultState']) + ['unlock', 'release'])

    def test_drink_cannot_start_if_drawn_during_ownership_checks(self):
        code = translate('StartIdle', 'target,animationIdle,owner,holdMovement,label,idleLabel,diagnostic',
                         source('MinorAnimations'))
        for ready, expected in [([True], []), ([False, True], ['acquire','release']), ([False, False], ['acquire','play'])]:
            events = []
            actor = NS(PlayIdle=lambda _: events.append('play') or True)
            env = dict(MMEExtensionsNative=NS(MilkCastingReady=lambda _: ready.pop(0)),
                       MMEAnimationSafety=NS(GetStartBlockReason=lambda *_: '', Release=lambda *_: events.append('release'),
                                            TryAcquire=lambda *_: events.append('acquire') or True),
                       Quest=NS(GetQuest=lambda _: None), Report=lambda *_: None, GetActorName=lambda _: 'player')
            exec(code, env)
            started = env['StartIdle'](actor, 1, 'DrinkAnimation.PLAYER', False, 'Drink', 'IdleDrink', False)
            self.assertEqual(started, 'play' in expected)
            self.assertEqual(events, expected)

    def test_drink_gives_way_even_during_a_failed_idle_stop(self):
        for ready, expected in [([True], []), ([False, True], ['stop']), ([False, False], ['stop','fallback'])]:
            events = []
            actor = NS(PlayIdle=lambda _: events.append('stop'))
            env = dict(MMEExtensionsNative=NS(MilkCastingReady=lambda _: ready.pop(0)),
                       MMEAnimationSafety=NS(GetResetBlockReason=lambda *_: '', Release=lambda *_: events.append('release')),
                       Game=NS(GetFormFromFile=lambda *_: 1), Quest=NS(GetQuest=lambda _: None), Report=lambda *_: None,
                       ReleaseMovement=lambda *_: events.append('unlock'),
                       Debug=NS(SendAnimationEvent=lambda *_: events.append('fallback')))
            exec(translate('Complete','target,owner,label,diagnostic', source('MinorAnimations')), env)
            env['Complete'](actor, 'DrinkAnimation.PLAYER', 'Drink', False)
            self.assertEqual(events, expected + ['unlock', 'release'])

    def test_arousal_keeps_sound_and_notification_without_a_pose_retry(self):
        events = []
        env = dict(MMEExtensionsNative=NS(MilkCastingReady=lambda _: True),
                   MMESkyrimNetVoiceControls=NS(DialogueBusy=lambda: False),
                   StorageUtil=NS(GetIntValue=lambda *_: 0), JsonUtil=NS(GetIntValue=lambda *_: 1),
                   GetSettingsFile=lambda: '', MMELog=NS(MasterDiagnostic=lambda *_: None),
                   BuildNotification=lambda *_: 'notice', Debug=NS(Notification=events.append),
                   PlayReactionSound=lambda *_: events.append('sound'))
        code = source('ArousalEffects').replace('\\\n', '')
        exec(translate('DispatchReaction', 'target,tier,arousal', code), env)
        self.assertTrue(env['DispatchReaction']('player', 2, '72'))
        self.assertEqual(events, ['notice', 'sound'])

    def test_orders_yield_only_the_current_npc_pose(self):
        code = translate('YieldFullnessPose', 'target', source('SkyrimNetVoiceControls'))
        for owner, expected in (('',False),('FullnessAnimation.PLAYER.1',False),('Patron',False),
                                ('FullnessAnimation.NPC',True),('FullnessAnimation.NPC.27',True)):
            resets = []
            env = dict(MMEAnimationSafety=NS(GetOwner=lambda actor:owner),
                       StringUtil=NS(Find=str.find),
                       MMEReactionAnimation=NS(Reset=lambda actor,key,*args:resets.append((actor,key))),
                       MMELog=NS(IsDiagnosticEnabled=lambda:False,MasterDiagnostic=lambda msg:None))
            exec(code,env)
            env['YieldFullnessPose']('Hulda')
            self.assertEqual(resets, [('Hulda',owner)] if expected else [])

    def test_poses_never_hold_the_scan(self):
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            script = source('AlertsController',folder)
            crossing = script.split('Function ReactToCapacity(',1)[1].split('EndFunction',1)[0]
            self.assertIn('ModEvent.Create("MMEExtensions_FullnessPose")',crossing)
            self.assertNotRegex(crossing, r'Utility\.Wait|PlayFullnessSelfMilkAnimation')
            callback = script.split('Event OnFullnessPose(',1)[1].split('EndEvent',1)[0]
            for guard in ('GetMovementSlapSession()', 'StateKey', 'DialogueBusy()', 'IsExtensionsEnabled()'):
                self.assertLess(callback.index(guard),callback.index('PlayFullnessSelfMilkAnimation'))

    def test_body_discovery_is_for_npcs_and_skips_existing_entries(self):
        script = source('MaidBodyScaling')
        discover = script.split('MMEExtensionsNative.GetNearbyActors(',1)[1].split('EndFunction',1)[0]
        self.assertIn('i = 1',discover)
        self.assertIn('facts[i] >= 0',discover)
        self.assertIn('StorageUtil.FormListFind(None, ManagedKey(), member) < 0',discover)
        self.assertIn('MMEExtensionsNative.BodyMaid(candidate',script)

    def test_sound_priority_keeps_128_crossings_and_both_narrators(self):
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            script = source('AlertsController', folder)
            scan = script.split('Function ScanNearbyMilkMaids(', 1)[1].split('EndFunction', 1)[0]
            self.assertLess(scan.index('CheckCapacityCrossings(nearbyActors)'),scan.index('MMEActorPromptState.ObserveFrom'))
            body = script.split('Function CheckCapacityCrossings(', 1)[1].split('EndFunction', 1)[0]
            self.assertNotIn('new Actor[128]', body)
            self.assertNotIn('new Int[128]', body)
            loop = body[body.index('    Int crossings'):body.index('        ; Configurable stripping')]
            loop += '''        i += 1
    EndWhile
    Return soundActor, soundKind, halfFullNarrationActor, fullNarrationActor
EndFunction'''
            env = {'Game': NS(GetPlayer=lambda:None),  "samples": [], "RecordCapacity":lambda actor,s:s, "ReactToCapacity":lambda a,s,b:s, "IsMMEMilkMaid":lambda a:True}
            loop = loop.replace("candidate.Is3DLoaded()", "True")
            exec(translate('Scan' , 'nearbyActors', 'Function Scan()\n'+loop), env)
            def compare(values):
                actors = list(enumerate(values))
                env["samples"] = values
                events = [a for a in actors if a[1]]
                winner = max(events[:128], key=lambda a:a[1], default=None)
                first = [next((a for a in events if a[1] == tier), None) for tier in (1, 2)]
                self.assertEqual(env['Scan'](actors), (winner, winner[1] if winner else 0, *first))
            for n in range(10):
                for values in product(range(3), repeat=n):
                    compare(values)
            for n in (127,128,129,256):
                for i in range(n):
                    for filler in (0,1):
                        compare([filler]*i + [2] + [filler]*(n-i-1))
            compare([0,1]*127+[2,1])

    def test_player_seeded_once_even_if_scan_is_empty(self):
        for script, method in [('ArmorFamiliarity','Seed'), ('ItemAttachments','Reconcile')]:
            calls = []
            env = {'Game':NS(GetPlayer=lambda:1), "MMEState":NS(Milk=lambda:1), method:lambda actor,*args:calls.append(actor)}
            exec(translate('Observe','actors',source(script).replace(' as Bool','').replace('MilkQUEST milk =', 'milk =')), env)
            for actors in ([],[1,2,3],[2,3]):
                calls.clear()
                env['Observe'](actors)
                self.assertEqual(calls, [1]+[a for a in actors if a!=1])

    def test_prompt_fields_match_public_json_path(self):
        script = source('ActorPromptState').replace(' as Int','').replace('unavailable;', 'unavailable,')
        writer = translate('PublishActorState','target,includeJson',script)
        writer += '\n'+translate('WriteActorState','target,includeJson,knownMilk,knownMaid',script)
        writer = writer.replace('"soreness_" + sorenessLevel', '"soreness_" + str(sorenessLevel)')
        public = translate('GetActorState','target',script)
        flags = translate('StatusFlags','milkEnabled,armorEnabled',script)
        class Target:
            def IsDead(self): return False
            def Is3DLoaded(self): return True
            def IsDisabled(self): return False
        actor = Target()
        formatted = 0

        def check(public_call):
            data, actions, escaped = Store(), [], []
            data.FormListFind = lambda a,k,v: ActorSnapshot(data.lists.get((a,k),[])).Find(v)
            config = dict(enableSkyrimNetMilkStatuses=milk,enableNearbyMilkArmorStatus=armor)
            bridge = NS(IsExtensionsEnabled=lambda:True,IsAvailable=lambda:True,
                        ResolveActorName=lambda *_:'A',EscapeJsonString=lambda v:escaped.append(v) or v)
            env = dict(StorageUtil=data,MMEAlertsSkyrimNet=bridge,
                       Game=NS(GetPlayer=lambda:actor if player else None),
                       JsonUtil=NS(GetIntValue=lambda file,key,default:config.get(key,default)),
                       MMEArmorContext=NS(Choices=lambda *a:actions.append(a),Describe=lambda *_:'gear' if worn else ''),
                       Quest=NS(GetQuest=lambda _:True), MMEArmorScript=NS(IsValidMilkMaid=lambda *_:maid),
                       MMEFollowerArmorRescue=NS(IsKnownAlly=lambda _:ally),
                       MMEForcedMilkDrink=NS(IsEligibleActor=lambda _:True),
                       MMEMilkLeakAPI=NS(Manager=lambda:True,GetLeakSource=lambda _:1),
                       MMENippleSoreness=NS(Enabled=lambda:sore,Level=lambda _:2,ApplyVisual=lambda *a:actions.append(a)),
                       MMENarrationText=NS(GetRaw=lambda *_:'text'),MMEThoughts=NS(RenderActorToken=lambda *_:'text'),
                       TraceSnapshot=lambda a,unused,m:actions.append(('trace',a,m)))
            exec(flags,env)
            exec(writer,env)
            exec(public,env)
            if public_call:
                result = json.loads(env['GetActorState'](actor))
                self.assertEqual(len(escaped),3 if result['enabled'] else 0)
            else:
                env['MMEArmorScript'].IsValidMilkMaid=lambda *_:self.fail('repeated membership check')
                env['WriteActorState'](actor,False,True,maid)
                self.assertFalse(escaped)
            return (data.values,data.lists,actions),bool(escaped)

        for maid,ally,player,armor,milk,worn,sore in product((False,True),repeat=7):
            baseline, built = check(True)
            self.assertEqual(baseline,check(False)[0])
            formatted += built
        self.assertEqual(formatted,60)

    def test_capacity_cannot_postpone_other_timers(self):
        import re
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            code = translate('ScheduleNextUpdate','',source('AlertsController',folder))
            code = code.replace('def ScheduleNextUpdate():','def ScheduleNextUpdate():\n    global NextTentacleDiscovery')
            env = {key:0.0 for key in re.findall(r'(?<!\.)\bNext\w+',code)}
            delays = []
            clock = {'Utility.GetCurrentRealTime':100.0}
            for owner, name in re.findall(r'(\w+)\.(\w+)\(\)',code):
                setattr(env.setdefault(owner,NS()),name,lambda k=owner+'.'+name:clock.get(k,0.0))
            env.update(RegisterForSingleUpdate=delays.append, CapacityRequested=False)
            exec(code,env)
            for earlier in ('MMEAutoRelief.NextDeadline','MMETentacleTiers.NextCompletion',
                            'NextTentacleDiscovery','MMEArmorRemoval.GetNextVerificationDeadline'):
                where = env if earlier in env else clock
                for due, capacity, expected in [(101,115,1),(90,115,1),(115,105,5),(115,0,15)]:
                    env['NextCapacityUpdate'] = capacity
                    where[earlier] = due
                    env['ScheduleNextUpdate']()
                    self.assertEqual(delays.pop(),expected,earlier)
                where[earlier] = 0
            env.update(CapacityRequested=True,NextCapacityUpdate=115)
            env['ScheduleNextUpdate']()
            self.assertEqual(delays,[1])

    def test_thresholds_are_initialized_once_without_a_none_array_cast(self):
        scan = source('ArousalEffects').split('Function ProcessScan(', 1)[1].split('EndFunction', 1)[0]
        # The compiler accepts an explicit None array cast, but the VM logs
        # an error for it on every scan, even with no eligible actors.
        self.assertNotRegex(scan, r'(?i)int\[\]\s+thresholds\s*=\s*none')
        self.assertEqual(scan.count('GetNormalizedThresholds()'), 1)
        self.assertLess(scan.index('If readableCount == 0'), scan.index('thresholds = GetNormalizedThresholds()'))
        self.assertLess(scan.index('thresholds = GetNormalizedThresholds()'), scan.index('readableCount += 1'))

    def test_disabled_arousal_timer_does_not_scan_or_consume_capacity_work(self):
        code = translate('RunNearbyScan','',source('AlertsController'))
        code = code.replace('def RunNearbyScan():','def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate')
        scans, releases, traces = [], [], []
        env = dict(NextCapacityUpdate=115, NextArousalEffectUpdate=100, NextTentacleDiscovery=110,
                   CapacityRequested=False, ScanNearbyMilkMaids=lambda *args:scans.append(args),
                   MMEExtensionsNative=NS(BeginNearbyScan=lambda:9,EndNearbyScan=releases.append),
                   MMELog=NS(IsDiagnosticEnabled=lambda:traces.append(True)), Utility=NS(GetCurrentRealTime=lambda:100),
                   MMEArousalEffects=NS(IsEnabled=lambda:False))
        exec(code,env)
        env['RunNearbyScan']()
        self.assertEqual(env['NextArousalEffectUpdate'],0)
        self.assertEqual((scans,traces),([],[]))
        env.update(NextArousalEffectUpdate=100,CapacityRequested=True)
        env['RunNearbyScan']()
        self.assertEqual(scans,[(False,True,False,False)])
        self.assertEqual(releases,[9,9])
        self.assertFalse(env['CapacityRequested'])

    def test_room_owner_reserves_due_checks_and_keeps_one_late_event(self):
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            code = translate('RunNearbyScan','',source('AlertsController',folder))
            code = code.replace('def RunNearbyScan():','def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate')
            scans, releases = [], []
            def scan(*args):
                scans.append(args)
                self.assertEqual(env['NextArousalEffectUpdate'],105)
                if len(scans)==1:
                    self.assertEqual(env['NextCapacityUpdate'],115)
                    env['CapacityRequested']=True
                    env['RunNearbyScan']()
            env = dict(NextCapacityUpdate=99, NextArousalEffectUpdate=100, NextTentacleDiscovery=110,
                       CapacityRequested=False, SettingsFile='', ScanNearbyMilkMaids=scan,
                       MMEExtensionsNative=NS(BeginNearbyScan=lambda:int(len(releases)==len(scans)),EndNearbyScan=releases.append),
                       MMELog=NS(IsDiagnosticEnabled=lambda:False), Utility=NS(GetCurrentRealTime=lambda:100),
                       JsonUtil=NS(GetFloatValue=lambda f,k,d:d), MMEArousalEffects=NS(IsEnabled=lambda:True,GetScanInterval=lambda:5))
            exec(code,env)
            env['RunNearbyScan']()
            self.assertTrue(env['CapacityRequested'])
            env['NextCapacityUpdate']=0
            env['RunNearbyScan']()
            env['RunNearbyScan']()
            self.assertEqual(scans,[(False,True,False,True),(False,True,False,False)])
            self.assertEqual(releases,[1,1,1])
            self.assertFalse(env['CapacityRequested'])
            self.assertEqual(env['NextCapacityUpdate'],0)

    def test_arousal_filter_uses_resolved_race_and_skips_empty_slots(self):
        source_cpp = (ROOT/'src/Plugin.cpp').read_text()
        body = source_cpp.split('bool IsArousalCandidate(',1)[1].split('template <',1)[0]
        for check in ('!actor', '!base', 'IsDead()', 'IsDisabled()', 'IsChild()', 'Is3DLoaded()',
                      'IsInCombat()', 'IsUnconscious()', 'base->GetRace()', '0x013794', 'race->HasKeyword(npc)'):
            self.assertIn(check,body)
        actor = NS(GetLeveledActorBase=lambda:'resolved')
        env = dict(MMEExtensionsNative=NS(IsArousalCandidate=lambda a,b:a==actor and b=='resolved'))
        exec(translate('IsValidCandidate','candidate',source('ArousalEffects')),env)
        self.assertFalse(env['IsValidCandidate'](None))
        self.assertTrue(env['IsValidCandidate'](actor))

    def test_reaction_cannot_block_room_or_replay_after_load(self):
        script = source('ArousalEffects')
        scan = script.split('Function ProcessScan(',1)[1].split('EndFunction',1)[0]
        self.assertNotIn('Utility.Wait',scan)
        self.assertIn('Return ProcessScan(scannedActors, False)',script)
        self.assertIn('ModEvent.Create("MMEExtensions_RoomReaction")',scan)
        self.assertLess(scan.index('If ModEvent.Send(handle)'),scan.index('Return PresentSelected('))
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            c = source('AlertsController',folder)
            self.assertEqual(c.count('RegisterForModEvent("MMEExtensions_RoomReaction", "OnRoomReaction")'),2)
            c = c.replace('Event OnRoomReaction(', 'Function OnRoomReaction(').replace('EndEvent','EndFunction')
            args = 'subject,tier,arousal,count,session,generation'
            code = translate('OnRoomReaction',args,c).replace('):\n','):\n    global ReactionSession\n',1)
            played = []
            def play(*call):
                played.append(call)
                self.assertEqual(env['ReactionSession'],9)
            env = dict(ReactionSession=-1, StorageUtil=Memory(),MMEExtensionsNative=NS(GetMovementSlapSession=lambda:9),
                       MMEArousalEffects=NS(IsEnabled=lambda:True,IsValidCandidate=lambda a:a=='a',PresentSelected=play))
            exec(code,env)
            for actor,session,generation in [('a',8,1),('b',9,1),('a',9,0),('a',9,1)]:
                env['OnRoomReaction'](actor,2,64,2,session,generation)
            self.assertEqual(env['ReactionSession'],-1)
            env['ReactionSession']=9
            env['OnRoomReaction']('a',2,64,2,9,1)
            self.assertEqual(played,[('a',2,64,2)])

    def test_session_check_reads_only_the_atomic_counter(self):
        cpp = (ROOT/'src/Plugin.cpp').read_text()
        self.assertIn('RegisterFunction("GetMovementSlapSession", "MMEExtensionsNative", GetMovementSlapSession, true)',cpp)
        body = cpp.split('GetMovementSlapSession(RE::StaticFunctionTag*)',1)[1].split('}',1)[0].split('{',1)[1]
        self.assertEqual(body.strip(),'return static_cast<std::int32_t>(gMovementSlapSession.load() & 0x7FFFFFFFU);')
        self.assertIn('std::atomic<std::uint32_t> gMovementSlapSession',cpp)

    def test_idle_group_fast_path_only_after_recovery(self):
        for folder in (ROOT, ROOT/'fomod/choices/ostim-only'):
            script = source('GroupShoutController',folder)
            env = {'MMEExtensionsNative':NS(GetMovementSlapSession=lambda:7)}
            exec(translate('IdleForPrompts','RecoveredSession,Phase,Building,Updating',script),env)
            for session,phase,building,updating in product((-1,6,7),range(4),(0,1),(0,1)):
                self.assertEqual(env['IdleForPrompts'](session,phase,building,updating),
                                 (session,phase,building,updating)==(7,0,0,0))
            recover = script.split('Function Recover()',1)[1].split('EndFunction',1)[0]
            self.assertLess(recover.index('RecoveredSession = -1'), recover.index('ClearWorker(item)'))
            self.assertLess(recover.index('ClearWorker(item)'), recover.index('RecoveredSession = session'))
            self.assertIn('If MMEPatronEncounterCoordinator.Reserved(target)',script)
            self.assertIn('ReservePatronPair(4 + Count, source, drinker, Epoch)',script)
            self.assertEqual(script.count('.IdleForPrompts()'),1)

    def test_quiet_watchdogs_clear_once_and_rearm(self):
        data = Memory()
        data.UnsetIntValue = data.UnsetFloatValue
        writes, alarms = [], []
        now = 0
        enabled = False
        def record(actor,key,value):
            writes.append((actor,key,value))
            data.values[actor,key]=value
        data.SetFloatValue = record
        env = dict(StorageUtil=data, Enabled=lambda:enabled, Game=NS(GetPlayer=lambda:1),
                   Utility=NS(GetCurrentRealTime=lambda:now), AlarmOnce=lambda k,d:alarms.append(k))
        for name,args in [('CheckWatchdogs',''),('ResetWatchdogs',''),('EndCycle',''),
                          ('BeginCycle','hours'),('Trigger','target')]:
            exec(translate(name,args,source('MilkingDiagnostics').replace('; it', ', it').replace('; check', ', check')),env)
        for _ in range(120):
            env['CheckWatchdogs']()
        self.assertEqual(len(writes),2)
        enabled=True
        env['BeginCycle'](1)
        env['Trigger'](1)
        now=301
        env['CheckWatchdogs']()
        self.assertEqual(alarms,['cycle','dispatch'])
        env['Trigger'](1)
        enabled=False
        env['CheckWatchdogs']()
        self.assertEqual(data.GetFloatValue(1,'MMEExtensions.MilkingDiagnostic.Trigger'),-1)

    def test_idle_exhaustion_still_verifies_poses(self):
        calls = []
        env = dict(CheckPoseExits=lambda:calls.append('poses'),StorageUtil=Memory(),
                   Root=lambda:'', Quest=NS(GetQuest=lambda k:calls.append('quest')))
        exec(translate('Tick','',source('Exhaustion')),env)
        env['Tick']()
        self.assertEqual(calls,['poses'])


if __name__=='__main__':
    unittest.main()
