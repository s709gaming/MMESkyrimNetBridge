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

    def test_attack_guard_covers_empty_hands_and_transitions(self):
        cpp = (ROOT/'src/MilkSpray.cpp').read_text(encoding='utf8')
        guard = cpp.split('bool PlayerAttackReady(', 1)[1].split('}', 1)[0]
        self.assertIn('actor && actor->IsPlayerRef()', guard)
        self.assertIn('GetWeaponState() != RE::WEAPON_STATE::kSheathed', guard)
        self.assertNotIn('GetEquipped', guard)
        self.assertNotIn('PlayerMilkHands', guard)
        self.assertIn('PlayerAttackReady(tag, actor) && PlayerMilkHands(actor)', cpp)
        self.assertIn('PlayerAttackReady', source('ExtensionsNative'))
        self.assertIn('"PlayerAttackReady"', (ROOT/'src/Plugin.cpp').read_text(encoding='utf8'))

    def test_attack_stance_prevents_only_the_player_fullness_pose(self):
        code = translate('FullnessPoseEnabled', 'candidate,crossing', source('SkyrimNetVoiceControls'))
        for player, ready, crossing in product((False, True), (False, True), (1, 2)):
            actor = object()
            env = dict(Game=NS(GetPlayer=lambda: actor if player else None), JsonUtil=NS(GetIntValue=lambda *args: 1),
                       MMEExtensionsNative=NS(PlayerAttackReady=lambda who: ready))
            exec(code, env)
            self.assertEqual(env['FullnessPoseEnabled'](actor,crossing), not (player and ready))

    def test_draw_during_pose_never_resets_casting_or_leaks_the_lock(self):
        for owner, optional in [('ArousalAnimation.female.2', True), ('FullnessAnimation.PLAYER.1', True),
                                ('ArmorReaction.PLAYER', True), ('Tentacle Effects', False), ('Preview', False)]:
            for drawn in (True, False):
                events = []
                env = dict(MMEExtensionsNative=NS(PlayerAttackReady=lambda actor: drawn), StringUtil=NS(Find=str.find),
                           MMEAnimationSafety=NS(TryAcquire=lambda *_: True, GetResetBlockReason=lambda *_: '',
                                                Release=lambda *_: events.append('release')),
                           Report=lambda *_: None, Quest=NS(GetQuest=lambda _: None), GetActorName=str,
                           UnlockMovement=lambda *_: events.append('unlock'),
                           Debug=NS(SendAnimationEvent=lambda actor, event: events.append(event)))
                for name, args in [('Incidental','owner'), ('YieldToAttack','target,owner'), ('AcquirePose','target,owner,requestLabel,diagnostic'),
                                   ('Reset','target,owner,requestLabel,diagnostic')]:
                    exec(translate(name, args, source('ReactionAnimation')), env)
                skip = optional and drawn
                self.assertEqual(env['AcquirePose']('player', owner, '', False), not skip)
                self.assertEqual(events, ['release'] if skip else [])
                events.clear()
                env['Reset']('player', owner, '', False)
                self.assertEqual(events, ([] if skip else ['IdleForceDefaultState']) + ['unlock', 'release'])

    def test_drawing_releases_only_incidental_movement(self):
        for owner in ('', 'ArousalAnimation.female.2', 'FullnessAnimation.PLAYER.1', 'ArmorReaction.PLAYER',
                      'Preview', 'Trap', 'Tentacle Effects', 'Exhaustion'):
            events = []
            env = dict(StringUtil=NS(Find=str.find),
                       StorageUtil=NS(HasIntValue=lambda *_: True),
                       MMEAnimationSafety=NS(GetOwner=lambda p: owner, Release=lambda p, o: events.append(o)),
                       UnlockMovement=lambda p, o, label: events.append('unlock'))
            exec(translate('Incidental','owner',source('ReactionAnimation')),env)
            exec(translate('ReleaseForDraw','playerActor',source('ReactionAnimation')),env)
            env['ReleaseForDraw']('player')
            self.assertEqual(events, ['unlock',owner] if '.' in owner else [])

    def test_draw_between_acquisition_and_movement_lock(self):
        for owns, drawn, expected in [([False], False, []), ([True, False], False, [True, False]),
                                       ([True, True], True, [True, False]), ([True, True], False, [True])]:
            locks = []
            actor = NS(SetDontMove=locks.append)
            env = dict(Game=NS(GetPlayer=lambda: actor), StringUtil=NS(Find=str.find),
                       MMEAnimationSafety=NS(Owns=lambda *_: owns.pop(0), Release=lambda *_: None),
                       MMEExtensionsNative=NS(GetMovementSlapSession=lambda: 1, PlayerAttackReady=lambda _: drawn),
                       StorageUtil=NS(SetIntValue=lambda *_: None, SetStringValue=lambda *_: None, FormListAdd=lambda *_: None),
                       GetMovementActorListKey=str, GetPlayerMovementOwnerKey=str, GetActorName=str, Report=lambda *_: None,
                       UnlockMovement=lambda target, owner, label: target.SetDontMove(False))
            for name, args in [('Incidental','owner'), ('LockMovement','target,owner,requestLabel')]:
                exec(translate(name, args, source('ReactionAnimation')), env)
            env['LockMovement'](actor,'ArmorReaction.Player','armor')
            self.assertEqual(locks, expected)

    def test_draw_inside_movement_setup_and_interrupted_save_cleanup(self):
        for timing in ('before_lock','after_lock','reload','legacy','missing_session'):
            locks = []
            owner = 'FullnessAnimation.PLAYER.11'
            class Player:
                pose = owner
                def SetDontMove(self, locked):
                    if locked and timing == 'before_lock':
                        env['ReleaseForDraw'](self)
                    locks.append(locked)
                    if locked and timing == 'after_lock':
                        env['ReleaseForDraw'](self)
            actor, storage, session = Player(), Store(), 10
            storage.HasIntValue = storage.HasFloatValue
            storage.UnsetIntValue = storage.UnsetFloatValue
            env = dict(Game=NS(GetPlayer=lambda: actor), StringUtil=NS(Find=str.find), StorageUtil=storage,
                       MMEAnimationSafety=NS(GetOwner=lambda a:a.pose, Owns=lambda a,o:a.pose==o,
                                           Release=lambda a,o:setattr(a,'pose','') if a.pose==o else None,
                                           GetResetBlockReason=lambda *_:'external scene'),
                       MMEExtensionsNative=NS(GetMovementSlapSession=lambda:session, PlayerAttackReady=lambda _:False),
                       Quest=NS(GetQuest=lambda _:None), GetActorName=str, Report=lambda *_:None)
            for name, args in [('Incidental','owner'), ('GetPlayerMovementOwnerKey',''), ('GetMovementActorListKey',''),
                               ('UnlockMovement','target,owner,requestLabel'), ('LockMovement','target,owner,requestLabel'),
                               ('ReleaseForDraw','playerActor'), ('Reset','target,owner,requestLabel,diagnostic'),
                               ('RestorePlayerMovementIfNeeded','target,reason')]:
                exec(translate(name, args, source('ReactionAnimation')),env)
            env['LockMovement'](actor,owner,'pose')
            if timing in ('reload','legacy','missing_session'):
                env['RestorePlayerMovementIfNeeded'](actor,'same session')
                self.assertEqual(locks, [True])
                if timing == 'legacy':
                    storage.FormListClear(None,env['GetMovementActorListKey']())
                if timing in ('legacy','missing_session'):
                    storage.UnsetIntValue(actor,'MMEExtensions.Reaction.MovementSession')
                session += 1
                env['RestorePlayerMovementIfNeeded'](actor,'after load')
            self.assertEqual(locks, [True,False],timing)
            self.assertEqual(storage.FormListCount(None,env['GetMovementActorListKey']()),0)
            self.assertEqual(storage.values,{})
            self.assertEqual(actor.pose,'')

    def test_meter_refreshes_once_and_rejects_late_reads(self):
        meter = (ROOT/'tools/player-milk-bar/MMEPlayerMilkBar.psc').read_text()
        events = meter.replace('EndEvent','EndFunction').replace('Event ','Function ')
        calls = []
        updates = []
        reads = []
        native = NS(MilkBarRevision=lambda: 7, ResetMilkBar=calls.append,
                    SyncMilkBar=lambda *args: calls.append(args) or True)
        state = NS(CanRead=lambda who: True, Amount=lambda who: reads.append(who) or 0.,
                   Capacity=lambda who: 4.)
        env = dict(enabled=True, blocked=False, generation=1, digits=True, size=100, horizontal=0,
                   offset=0, WidgetRoot='bar', Ready=True, ExtensionsController=True,
                   Game=NS(GetPlayer=lambda:'player'), Utility=NS(IsInMenuMode=lambda: False),
                   UI=NS(IsMenuOpen=lambda name:name=='HUD Menu',GetBool=lambda *_:True,GetFloat=lambda *_:0),
                   MMEState=state, MMEAlertsController=NS(IsExtensionsEnabled=lambda: True),
                   MMEExtensionsNative=native, MMELog=NS(IsDiagnosticEnabled=lambda:False,
                                                       MasterDiagnostic=lambda *_:self.fail('meter logged while off')),
                   RegisterForSingleUpdate=updates.append, Retry=lambda *args: updates.append(args))
        import re
        # The translator doesn't implement the VM's implicit string conversion.
        events = re.sub(r'MMELog.MasterDiagnostic\(.*', 'MMELog.MasterDiagnostic()', events)
        exec(translate('OnUpdate','',events),env)
        env['OnUpdate']()
        self.assertEqual(calls, [(7,'bar',0.,4.,[0,100,0,1,0,0,0,0])])
        self.assertFalse(updates)
        native.SyncMilkBar = lambda *_: False
        env['OnUpdate']()
        self.assertEqual(updates, [(1,False)])
        env['enabled'] = False
        env['OnUpdate']()
        env.update(enabled=True,blocked=True)
        env['OnUpdate']()
        self.assertEqual(reads, ['player','player'])

    def test_meter_ignores_repeated_gameplay_mode_events(self):
        meter = (ROOT/'tools/player-milk-bar/MMEPlayerMilkBar.psc').read_text()
        events = meter.replace('EndEvent','EndFunction').replace('Event ','Function ')
        body = translate('HudModeChanged','eventName,mode,numArg,sender',events)
        body = body.replace('sender):', 'sender):\n    global blocked')
        calls = []
        env = dict(enabled=True,blocked=False,RefreshSoon=lambda: calls.append('resume'),
                   SuspendBar=lambda: calls.append('suspend'))
        exec(body,env)
        for mode in ['Default','Default','StealthMode','DialogueMode','DialogueMode','Default','Default']:
            env['HudModeChanged']('SKIWF_hudModeChanged',mode,0,None)
        self.assertEqual(calls,['suspend','resume'])

    def test_meter_refreshes_on_player_cell_entry_and_lifecycle(self):
        meter = (ROOT/'tools/player-milk-bar/MMEPlayerMilkBar.psc').read_text()
        for event in ('MMEExt_BottleCellEntered','MMEExtensions_Lifecycle','MME_PlayerBarRefresh'):
            self.assertIn(f'RegisterForModEvent("{event}", "RefreshPlayer")',meter)
            self.assertIn(f'UnregisterForModEvent("{event}")',meter)
        self.assertIn('retries -= 1',meter)
        self.assertNotIn('RegisterForUpdate(',meter)

    def test_hud_receives_global_cycle_and_only_the_players_milking(self):
        meter = (ROOT/'tools/player-milk-bar/MMEPlayerMilkBar.psc').read_text()
        quest = (ROOT/'Source/MMECompatibilityOverrides/MilkQUEST.psc').read_text()
        self.assertIn('SendModEvent( "MME_MilkCycleComplete" )',quest)
        events = meter.replace('EndEvent','EndFunction').replace('Event ','Function ')
        updates = []
        env = dict(enabled=True, Game=NS(GetPlayer=lambda:'player'),RegisterForSingleUpdate=updates.append,
                   MMELog=NS(MasterDiagnostic=lambda *_:None))
        exec(translate('MilkCycle','eventName,strArg,numArg,sender',events),env)
        exec(translate('Milked','who,bottles,count,other',events),env)
        env['MilkCycle']('MME_MilkCycleComplete','',0,'quest')
        env['Milked']('npc',1,1,0)
        self.assertEqual(updates, [0.05])
        env['Milked']('player',1,1,0)
        env['enabled']=False
        env['MilkCycle']('MME_MilkCycleComplete','',0,'quest')
        self.assertEqual(updates, [0.05,0.05])

    def test_drink_cannot_start_if_drawn_during_ownership_checks(self):
        code = translate('StartIdle', 'target,animationIdle,owner,holdMovement,label,idleLabel,diagnostic',
                         source('MinorAnimations'))
        for ready, expected in [([True], []), ([False, True], ['acquire','release']), ([False, False], ['acquire','play'])]:
            events = []
            actor = NS(PlayIdle=lambda _: events.append('play') or True)
            env = dict(MMEExtensionsNative=NS(PlayerAttackReady=lambda _: ready.pop(0)),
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
            env = dict(MMEExtensionsNative=NS(PlayerAttackReady=lambda _: ready.pop(0)),
                       MMEAnimationSafety=NS(GetResetBlockReason=lambda *_: '', Release=lambda *_: events.append('release')),
                       Game=NS(GetFormFromFile=lambda *_: 1), Quest=NS(GetQuest=lambda _: None), Report=lambda *_: None,
                       ReleaseMovement=lambda *_: events.append('unlock'),
                       Debug=NS(SendAnimationEvent=lambda *_: events.append('fallback')))
            exec(translate('Complete','target,owner,label,diagnostic', source('MinorAnimations')), env)
            env['Complete'](actor, 'DrinkAnimation.PLAYER', 'Drink', False)
            self.assertEqual(events, expected + ['unlock', 'release'])

    def test_arousal_keeps_sound_and_notification_without_a_pose_retry(self):
        events = []
        env = dict(MMEExtensionsNative=NS(PlayerAttackReady=lambda _: True),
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

    def test_draw_listeners_are_renewed_on_existing_saves(self):
        tracker = source('DrinkTracker')
        for event in ('OnPlayerLoadGame', 'OnInit'):
            self.assertIn('RegisterNativeDrink()', tracker.split('Event '+event+'(')[1].split('EndEvent')[0])
        register = tracker.split('Function RegisterNativeDrink()')[1].split('EndFunction')[0]
        for code in ('RegisterForActorAction(7)', 'RegisterForActorAction(8)', 'RegisterForControl("Ready Weapon")'):
            self.assertIn(code, register)
        self.assertIn('&& who == Game.GetPlayer()', tracker.split('Event OnActorAction')[1].split('EndEvent')[0])
        action = tracker.split('Event OnControlDown')[1].split('EndEvent')[0]
        self.assertIn('!Utility.IsInMenuMode()', action)
        for guard in ('!MMEReactionAnimation.Incidental(hold)', '!MMEAnimationSafety.Owns(playerRef, hold)',
                      'Game.IsFightingControlsEnabled()', '!MMEExtensionsNative.PlayerAttackReady(playerRef)'):
            self.assertLess(action.index(guard), action.index('playerRef.DrawWeapon()'))
        self.assertNotIn('RegisterForActorAction', source('AlertsPlayerEffect'))

    def test_prompt_fields_match_public_json_path(self):
        script = source('ActorPromptState').replace(' as Int','').replace('unavailable;', 'unavailable,')
        writer = translate('PublishActorState','target,includeJson',script)
        writer += '\n'+translate('WriteActorState','target,includeJson,knownMilk,knownMaid',script.replace('MMEMilkLeaks service','service = None'))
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
                       MMEMilkLeakAPI=NS(Manager=lambda:NS(GetLeakSource=lambda _:1)),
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

    def test_scan_skips_are_zero_even_if_the_pause_check_yields(self):
        for folder, capacity, arousal in product((ROOT, ROOT/'fomod/choices/ostim-only'), (True, False), (True, False)):
            script = source('AlertsController', folder)
            sample = script.split('Function ScanNearbyMilkMaids(', 1)[1].split('Float afterArmor', 1)[1]
            sample = 'Function TimeParts()\nFloat afterArmor' + sample.split('; Prompt maintenance', 1)[0] + 'EndFunction'
            code = translate('TimeParts', 'processReactions,processArousalEffects', sample)
            for value in ('(afterArmor - scanTime)', '(afterCapacity - afterArmor)', 'arousalSeconds'):
                code = code.replace(' + ' + value, ' + str(' + value + ')')
            clock, messages = NS(now=3.0), []
            def spend(seconds):
                clock.now += seconds
                return seconds
            env = dict(measure=True, nearbyActors=[], scanTime=2, activeStart=2, scanSession=5,
                       CheckCapacityCrossings=lambda actors:spend(0.25),
                       MMEArousalEffects=NS(ProcessScan=lambda *args:spend(0.5)),
                       Utility=NS(GetCurrentRealTime=lambda:clock.now),
                       MMELog=NS(Elapsed=lambda *args:spend(3.25), MasterDiagnostic=messages.append))
            exec(code, env)
            env['TimeParts'](capacity, arousal)
            self.assertEqual(messages, [f'[MME Nearby] seconds | armor=1.0 | capacity={0.25 if capacity else 0.0} | arousal={0.5 if arousal else 0.0}'])

    def test_balance_timing_ignores_pause_load_and_disabled_tracing(self):
        code = translate('RunNearbyScan', '', source('AlertsController')).replace(
            'def RunNearbyScan():', 'def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate, NextBalanceUpdate, NextBodyEffectsUpdate')
        # Papyrus implicitly converts numbers to strings during concatenation.
        for value in ('changed.__len__()', 'bodyChanged', 'reactions', 'batchElapsed'):
            code = code.replace(' + ' + value, ' + str(' + value + ')')
        for test in ('normal', 'pause', 'reload', 'off'):
            with self.subTest(test=test):
                samples, completed, timers = [], [], []
                clock = NS(wall=10, active=5, session=4)
                def drain(radius):
                    clock.wall += 10 if test == 'pause' else .25
                    clock.active += .25
                    clock.session += test == 'reload'
                    return []
                native = NS(BeginNearbyScan=lambda:123, EndNearbyScan=completed.append,
                            GetMovementSlapSession=lambda:clock.session, TakeMilkChanges=drain, TakeBodyChange=lambda:False)
                env = dict(Utility=NS(GetCurrentRealTime=lambda:clock.wall), MMEExtensionsNative=native,
                           ActiveTime=lambda:timers.append(True) or clock.active, NextBalanceUpdate=9,
                           NextCapacityUpdate=20, NextArousalEffectUpdate=20, NextTentacleDiscovery=20,
                           CapacityRequested=False, NearbyRange=2000)
                exec(translate('CheckedTime','duration,played',source('Log')),env)
                exec(translate('Elapsed','started,active,session',source('Log')),env)
                env['MMELog'] = NS(IsDiagnosticEnabled=lambda:test!='off', ActiveTime=env['ActiveTime'],
                                   Elapsed=env['Elapsed'], MasterDiagnostic=samples.append)
                exec(code,env)
                env['RunNearbyScan']()
                self.assertEqual(completed,[123])
                self.assertEqual(len(samples),1 if test == 'normal' else 0)
                if samples: self.assertIn('elapsed seconds=0.25',samples[0])
                if test == 'off': self.assertEqual(timers,[])

    def test_balance_batch_never_enters_full_scan_or_steals_its_deadline(self):
        for enabled,due,occupied in product((True,False),repeat=3):
            with self.subTest(enabled=enabled,due=due,occupied=occupied):
                code = translate('RunNearbyScan','',source('AlertsController'))
                code = code.replace('def RunNearbyScan():','def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate, NextBalanceUpdate, NextBodyEffectsUpdate')
                calls = []
                people = ['first','second']
                native = NS(BeginNearbyScan=lambda:0 if occupied else 123,
                            TakeMilkChanges=lambda radius:calls.append(('take',radius)) or people,
                            TakeBodyChange=lambda:calls.append('debt') or True,EndNearbyScan=calls.append)
                body = NS(Reconcile=calls.append,GetUpdateInterval=lambda:15)
                env = dict(Utility=NS(GetCurrentRealTime=lambda:100), NextBalanceUpdate=99, NextBodyEffectsUpdate=112,
                           NextCapacityUpdate=(100 if due else 110) if enabled else 0, NextArousalEffectUpdate=120,
                           MMEExtensionsNative=native, MMEBodyEffects=body, NearbyRange=2000,
                           MMELog=NS(IsDiagnosticEnabled=lambda:False), CheckCapacityCrossings=calls.append,
                           NextTentacleDiscovery=120, CapacityRequested=False, SettingsFile='test',
                           ScanNearbyMilkMaids=lambda *args:calls.append(('room',args)),
                           JsonUtil=NS(GetFloatValue=lambda file,key,default:default))
                exec(code,env)
                env['RunNearbyScan']()
                self.assertEqual(env['NextBalanceUpdate'],99 if occupied else 0)
                if occupied:
                    self.assertEqual(calls,[])
                    continue
                expected=[('take',2000),'debt','milk changed']
                if enabled:
                    expected.append(('room',(False,True,False,False)) if due else people)
                self.assertEqual(calls,expected+[123])
                self.assertEqual(env['NextCapacityUpdate'],(115 if due else 110) if enabled else 0)
                self.assertEqual(env['NextBodyEffectsUpdate'],115)

    def test_expiry_ignores_quiet_ticks_but_handles_clock_rollback(self):
        reads = []
        writes = []
        env = dict(StorageUtil=NS(FormListCount=lambda *a:reads.append(a) or 0,
                                  SetFloatValue=lambda *args:writes.append(args)),
                   Utility=NS(GetCurrentRealTime=lambda:100.0))
        exec(translate('ExpireRecent','',source('ActorPromptState')),env)
        for deadline in (0, 110, 190, 191, 95, 100):
            env['NextExpiry'] = lambda:deadline
            env['ExpireRecent']()
        self.assertEqual(len(reads),3)
        self.assertEqual(len(writes),3)

    def test_disabled_arousal_timer_does_not_scan_or_consume_capacity_work(self):
        code = translate('RunNearbyScan','',source('AlertsController'))
        code = code.replace('def RunNearbyScan():','def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate, NextBalanceUpdate')
        scans, releases, traces = [], [], []
        env = dict(NextCapacityUpdate=115, NextArousalEffectUpdate=100, NextTentacleDiscovery=110, NextBalanceUpdate=0,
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
            code = code.replace('def RunNearbyScan():','def RunNearbyScan():\n    global CapacityRequested, NextCapacityUpdate, NextArousalEffectUpdate, NextBalanceUpdate')
            scans, releases = [], []
            def scan(*args):
                scans.append(args)
                self.assertEqual(env['NextArousalEffectUpdate'],105)
                if len(scans)==1:
                    self.assertEqual(env['NextCapacityUpdate'],115)
                    env['CapacityRequested']=True
                    env['RunNearbyScan']()
            env = dict(NextCapacityUpdate=99, NextArousalEffectUpdate=100, NextTentacleDiscovery=110, NextBalanceUpdate=0,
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
        gateReads = []
        env = dict(StorageUtil=data, Enabled=lambda:gateReads.append(now) or enabled, Game=NS(GetPlayer=lambda:1),
                   Utility=NS(GetCurrentRealTime=lambda:now), AlarmOnce=lambda k,d:alarms.append(k))
        for name,args in [('CheckWatchdogs',''),('ResetWatchdogs',''),('EndCycle',''),
                          ('BeginCycle','hours'),('Trigger','target')]:
            exec(translate(name,args,source('MilkingDiagnostics').replace('; it', ', it').replace('; check', ', check')),env)
        for _ in range(120):
            env['CheckWatchdogs']()
        self.assertEqual(len(writes),2)
        self.assertEqual(gateReads,[0])
        enabled=True
        for _ in range(120):
            env['CheckWatchdogs']()
        self.assertEqual(gateReads,[0])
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
