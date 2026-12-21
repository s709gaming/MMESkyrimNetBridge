"""Execute the actual Papyrus wording facade; source checks complement runtime QA."""
import json
from pathlib import Path
import re
from types import SimpleNamespace as NS
import unittest
from test_tentacle_tiers import translate

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT/'Source/Scripts/MMEFlavorText.psc').read_text(encoding='utf-8')
INVENTORY = json.loads((ROOT/'tools/fixtures/flavor-notifications.json').read_text(encoding='utf-8'))

class FacadeTests(unittest.TestCase):
    def setUp(self):
        self.personal = []
        self.base = ['{actor} meets {armorName}.']
        self.calls = []; self.alarms = []; self.sources = []; self.rolls = []
        self.exists = True; self.good = True; self.member = True
        def roll(low,high): self.rolls.append((low,high)); return high
        self.ns = {
            'StringUtil': NS(GetLength=len,Find=lambda text,needle,start=0:text.find(needle,start), Substring=lambda text,start,length=0:text[start:start+length] if length else text[start:]),
            'MMENarrationOverrides': NS(PersonalPool=lambda *args:self.personal,TraceSource=lambda *args:self.sources.append(args)),
            'JsonUtil': NS(JsonExists=lambda f:self.exists,IsGood=lambda f:self.good,GetErrors=lambda f:'test parse failure',IsPathObject=lambda f,path:path=='.',IsPathArray=lambda *args:isinstance(self.base,list) and self.member,PathCount=lambda *args:len(self.base),IsPathString=lambda *args:isinstance(self.base[0],str),GetPathStringValue=lambda *args:self.base[0]),
            'Utility': NS(RandomInt=roll, CreateStringArray=lambda count:['']*count, CreateIntArray=lambda count:[0]*count),
            'IsBlank': lambda text:not text.strip(),
            'HasCanonicalMember': lambda *args:self.member,
            'Entry': lambda f,p,i,ordinary:self.base[i] if isinstance(self.base[i],str) else '',
            'ReportFailure': lambda *args:self.alarms.append(args),
            'Report': lambda *args: self.alarms.append(args),
            'CanonicalToken': lambda token: {'ACTOR':'actor','ActorName':'actor'}.get(token,token),
        }
        picker=(ROOT/'Source/Scripts/MMETextPool.psc').read_text(encoding='utf-8')
        # A bare Papyrus array declaration initializes to None.
        picker=picker.replace("Int[] positions\n","Int[] positions = None\n")
        # Papyrus automatically converts numbers in a message.
        for key in ('count','validCount','selected'):
            picker=picker.replace(' + '+key+' + ',' + str('+key+') + ')
        self.traces=[]
        self.ns['MMELog']=NS(IsDiagnosticEnabled=lambda:False,MasterDiagnostic=self.traces.append)
        exec(translate('Pick','fileName,pool,fallbackText,subject,sourceLabel',picker),self.ns)
        def pick(*args): self.calls.append(args); return self.ns['Pick'](*args)
        self.ns['MMETextPool']=NS(IsBlank=self.ns['IsBlank'],Pick=pick,ReportFailure=self.ns['ReportFailure'])
        renderer=(ROOT/'Source/Scripts/MMENarrationText.psc').read_text(encoding='utf-8')
        exec(translate('Render','value,k1="",v1="",k2="",v2="",k3="",v3="",k4="",v4="",k5="",v5="",k6="",v6=""',renderer),self.ns)
        self.ns['MMENarrationText']=NS(Render=self.ns['Render'])
        for name,params in [('Select','pool,subject'),('ValidTemplate','template,k1="",k2=""'),('Text','pool,fallbackText,subject=None,k1="",v1="",k2="",v2=""')]:
            exec(translate(name,params,SOURCE),self.ns)
    def test_pool_indices_only_when_logging(self):
        self.base = ['a','b']
        def unexpected(count): self.fail("No index array needed when tracing is off")
        self.ns['Utility'].CreateIntArray=unexpected
        self.assertEqual(self.ns['Pick']('file','pool','fallback','name','label'),'b')
        self.assertFalse(self.traces)
        self.ns['Utility'].CreateIntArray=lambda count:[0]*count
        self.ns['MMELog'].IsDiagnosticEnabled=lambda:True
        self.assertEqual(self.ns['Pick']('file','pool','fallback','name','label'),'b')
        self.assertIn('index=1',self.traces[0])

    def text(self):
        return self.ns['Text']('test','ORIGINAL {literal name}', 'NPC','actor','Maid {literal}','armorName','Armor } Snow')
    def test_single_base_no_random_picker_and_names_not_reparsed(self):
        self.assertEqual(self.text(),'Maid {literal} meets Armor } Snow.')
        self.assertFalse(self.calls)
        self.assertFalse(self.rolls)
        self.assertEqual(self.sources[0][1],'base')
    def test_single_personal_wins_without_random_picker(self):
        self.personal=['{armorName} greets {actor}.']
        self.assertEqual(self.text(),'Armor } Snow greets Maid {literal}.')
        self.assertFalse(self.calls)
    def test_multi_variant_uses_existing_picker(self):
        self.base=['{actor} / {armorName}','{armorName} / {actor}']
        self.assertEqual(self.text(),'Armor } Snow / Maid {literal}')
        self.assertEqual(len(self.calls),1)
    def test_missing_pool_and_optional_native_absence_fall_back(self):
        self.base=[]
        self.assertEqual(self.text(),'ORIGINAL {literal name}')
        self.assertEqual(self.sources[-1][1],'compiled fallback')
    def test_file_failures_and_wrong_types(self):
        for base,exists,good in [([],False,True),([],True,False),('wrong type',True,True),([None,5],True,True)]:
            with self.subTest(base=base,exists=exists,good=good):
                self.base=base;self.exists=exists;self.good=good
                self.assertEqual(self.text(),'ORIGINAL {literal name}')
                self.assertTrue(self.alarms)
    def test_multi_personal_and_mixed_base(self):
        self.personal=['{actor} / {armorName}','{armorName} / {actor}']
        self.assertEqual(self.text(),'Armor } Snow / Maid {literal}')
        self.assertEqual(self.rolls[-1],(0,1))
        self.personal=[];self.base=[None,'{actor} / {armorName}',5,'{armorName} / {actor}']
        self.assertEqual(self.text(),'Armor } Snow / Maid {literal}')
        self.assertTrue(any('invalid entries skipped' in a for a in self.alarms))
    def test_invalid_templates_preserve_original(self):
        for template in ['{actor}', '{armorName}', '{actor} {armorName} {unknown}', '{actor} {armorName}}', '{{actor}} {armorName}', '{actor} {armorName', '   ']:
            with self.subTest(template=template):
                self.base=[template]
                self.assertEqual(self.text(),'ORIGINAL {literal name}')
    def test_literal_and_numeric_contracts(self):
        valid=self.ns['ValidTemplate']
        self.assertTrue(valid('Plain text'))
        self.assertTrue(valid('For {hours} hours: {levels} levels.','hours','levels'))
        self.assertFalse(valid('For some hours: {levels} levels.','hours','levels'))
        self.assertFalse(valid('Plain {unknown} text'))
    def test_actor_context_reaches_resolver_and_failure(self):
        self.base=['{actor} {unknown}']
        self.text()
        self.assertEqual(self.alarms[-1][2],'NPC')
        self.assertEqual(self.sources[-1][-1],'NPC')

RESCUE_DEFAULTS = {
    "armor_lock_player": "Your armor insists on a {days}-day embrace. How very forward!",
    "armor_lock_npc": "{actor}'s armor insists on a {days}-day embrace!",
    "armor_released": "The lock on {actor}'s armor clicks open. Such a satisfying little sound!",
    "rescue_blacksmith_single": "The smith teases {actor} out of that clingy armor. Quite the expert!",
    "rescue_blacksmith_group": "The smith frees {count} companions from their overly affectionate armor.",
    "rescue_direct_single": "{actor} slips free of that wonderfully clingy armor!",
    "rescue_direct_group": "{count} companions slip free of their overly affectionate armor!"
}

class ArmorServiceTests(unittest.TestCase):
    def setUp(self):
        self.lines=[]
        self.config=json.loads((ROOT/'SKSE/Plugins/StorageUtilData/MMEAlerts/FlavorNotifications.json').read_text(encoding='utf-8'))
        script=(ROOT/'Source/Scripts/MMEArmorNotices.psc').read_text(encoding='utf-8')
        self.env=env=dict(Game=NS(GetPlayer=lambda:'player'),MMEForcedMilkDrink=NS(GetActorName=str),
            MMELocalization=NS(Text=str),StringUtil=NS(GetLength=len,Find=lambda s,t,start=0:s.find(t,start)),
            MMETimedArmorLock=NS(IsLocked=lambda who:False),Debug=NS(Notification=self.lines.append),
            MMELog=NS(MasterDiagnostic=lambda detail:None))
        renderer=(ROOT/'Source/Scripts/MMENarrationText.psc').read_text(encoding='utf-8')
        env['StringUtil'].Substring=lambda text,start,n=0:text[start:start+n] if n else text[start:]
        env['CanonicalToken']=str
        exec(translate('Render','value,k1="",v1="",k2="",v2="",k3="",v3="",k4="",v4="",k5="",v5="",k6="",v6=""',renderer),env)
        env['MMENarrationText']=NS(Render=env['Render'])
        env['MMEFlavorText']=NS(Text=lambda key,fallback,wearer,*args:env['Render'](self.config[key][0],*args))
        for name,args in [('Pool','request'),('ShortResult','request'),('Owner','wearer'),('Done','helper,wearer,request'),
                          ('Problem','reason'),('Blocked','reason'),('Dialogue','helper,route,success')]:
            exec(translate(name,args,script),env)

        self.overrides={}
        env.update(MMENarrationOverrides=NS(HasFileOverrides=lambda _:bool(self.overrides),
                   Values=lambda key:self.overrides.get(key.split('.')[-1],[])),
                   MMEVendorServices=NS(InTrade=lambda vendor,faction:faction in self.jobs.get(vendor,[])))
        self.jobs={'Adrianne':[0x5091D],'Arcadia':[0x5091C],'Farengar':[0x5091E],
                   'Mixed':[0x5091D,0x5091C,0x5091E]}
        for name,args in [('Trade','helper'),('RescueLine','pool,shared,fallback,wearer,token,value'),
                          ('VendorRemoved','helper,wearer')]:
            exec(translate(name,args,script),env)

    def test_artisan_rescue_and_legacy_overrides(self):
        for vendor,job in [('Adrianne','smith'),('Arcadia','alchemist'),('Farengar','mage'),('Mixed','smith')]:
            self.env['VendorRemoved'](vendor,'player')
            self.assertEqual(self.lines.pop(),self.config['rescue_'+job+'_player'][0].format(helper=vendor))
        self.overrides['service_remove']=['custom']
        self.env['VendorRemoved']('Arcadia','player')
        self.assertEqual(self.lines.pop(),self.config['service_remove'][0].format(helper='Arcadia',owner='your'))
        self.overrides['rescue_alchemist_player']=['custom']
        self.env['VendorRemoved']('Arcadia','player')
        self.assertIn('remedies',self.lines.pop())
        self.jobs['A'*100]=[0x5091D]
        self.env['VendorRemoved']('A'*100,'player')
        self.assertEqual(self.lines.pop(),self.env['ShortResult']('remove'))

    def test_resisted_removal_never_announces_freedom(self):
        script=(ROOT/'Source/Scripts/MMEArmorNotices.psc').read_text()
        env=self.env
        env.update(MMETimedArmorLock=NS(IsLocked=lambda _:True,GetLockedArmor=lambda _:'cuirass'),
                   StorageUtil=NS(GetFormValue=lambda *a:None))
        exec(translate('OwnsRemoval','who,item',script),env)
        self.assertTrue(env['OwnsRemoval']('player','cuirass'))
        self.assertFalse(env['OwnsRemoval']('player','boots'))
        env['MMETimedArmorLock'].IsLocked=lambda _:False
        self.assertFalse(env['OwnsRemoval']('player','cuirass'))

    def test_rescue_json_keys_keep_exact_case(self):
        for file in ('MMEArmorNotices','MMEFollowerArmorRescue'):
            source=(ROOT/f'Source/Scripts/{file}.psc').read_text()
            self.assertNotIn('"rescue_" + job',source)
        self.assertEqual(len({key for key in self.config if key.startswith('rescue_')}),11)

    def test_service_outcomes_for_player_and_companion(self):
        requests=[action+':'+kind for kind in ('milk','living','parasite','dwemer') for action in ('add','remove')]
        requests+=['refit','unlock','remove','removed_fitted']
        self.assertEqual({self.env['Pool'](r) for r in requests},{k for k in self.config if k.startswith('service_')})
        for who,owner in [('player','your'),('Lydia',"Lydia's")]:
            for request in requests:
                self.env['Done']('Adrianne',who,request)
                self.assertEqual(len(self.lines),1,request)
                line=self.lines.pop()
                self.assertIn(owner,line)
                self.assertIn('Adrianne',line)
                self.assertNotIn('{',line)
                self.assertLessEqual(len(line),90)
                self.assertEqual(self.env['Pool'](request),'service_'+request.replace(':','_'))
        self.env['Done']('Adrianne','player','sell_all')
        self.assertFalse(self.lines)

    def test_long_names_still_explain_the_change(self):
        for action,word in [('add:milk','added'),('remove:milk','detached'),('removed_fitted','fitting and all'),
                            ('remove','armor is off'),('refit','resized'),('unlock','unlocked')]:
            self.env['Done']('A'*90,'Lydia',action)
            line=self.lines.pop()
            self.assertIn(word,line)
            self.assertLessEqual(len(line),90)

    def test_dialogue_only_reports_its_own_jobs_once(self):
        source=(ROOT/'Source/Scripts/MMEBlacksmithDialogue.psc').read_text(encoding='utf-8')
        routes=re.findall(r'CompleteVendorService\(akSpeakerRef, "([^"]+)"',source)
        self.assertEqual(len(routes),12)
        for route in routes:
            self.env['Dialogue']('Adrianne',route,True)
            if route in ('Mage/ApplyReverseLeveling','Blacksmith/RescueFollowerArmor','TrapArmor/Release'):
                self.assertEqual(self.lines,[])
                continue
            self.assertEqual(len(self.lines),1)
            self.assertIn('Adrianne',self.lines.pop())
            self.env['Dialogue']('Adrianne',route,False)
            self.assertEqual(self.lines,[self.env['Problem']('unknown')])
            self.lines.clear()

    def test_conversation_and_player_see_one_matching_result(self):
        source=(ROOT/'Source/Scripts/MMEVendorServices.psc').read_text(encoding='utf-8')
        source=re.sub(r'(?m)^ +MMELog.MasterDiagnostic.*$', '',source.replace('Armor previous =','Actor previous ='))
        class Wearer(str):
            def GetWornForm(self,mask):return 'coat'
            def IsEquipped(self,item):return worn
        who=Wearer('player')
        env=self.env
        shared=[]
        env.update(Game=NS(GetPlayer=lambda:who),Armor=NS(GetMaskForSlot=int),Nearby=lambda _:True,
            MMEAlertsController=NS(IsExtensionsEnabled=lambda:True),
            MMEItemAttachments=NS(GetClassFast=lambda *_:kind,GetClass=lambda *_:kind,Tag=lambda *_:'tag'),
            MMEArmorContext=NS(Fitting=lambda k:'milk' if k else ''),
            MMEExtensionsNative=NS(GetDwemerAttachmentTag=lambda *_:'tag' if kind else '', ArmorServiceAnswer=lambda *_:1),
            MMEArmorConfirmation=NS(Ask=lambda *_:42),
            MMEArmorNotices=NS(Done=env['Done'],Blocked=env['Blocked']),
            MMEAlertsSkyrimNet=NS(ShareService=lambda helper,wearer,result:shared.append(result)),
            MMEArmorRemoval=NS(GetVerificationDelay=lambda:3), Utility=NS(Wait=lambda delay:None),
            MMEOriginalSettings=NS(Failure=lambda *_:None),CheckedRequest=lambda *args:"ready" if args[-1]==0 else reply)
        for name,args in [('Setback','result'),('Speak','vendor,who,request,ally=False')]:
            exec(translate(name,args,source),env)
        success='stage=checked|verified=True'
        for action,kind,worn,reply,outcome in [
            ('add:milk',0,True,success,'add:milk'),('detach',1,True,success,'remove:milk'),
            ('detach',0,True,success,'blocked_whole'),('unlock',1,True,success,'unlock'),
            ('remove',1,False,'stage=queued','removed_fitted'),('remove',0,False,'stage=queued','remove'),
            ('remove',1,True,'stage=queued','still_worn'),('detach',1,True,'stage=checked|verified=False','partial')]:
            with self.subTest(request=action,outcome=outcome):
                locks=iter([True,True,False])
                env['MMETimedArmorLock'].IsLocked=lambda _:next(locks)
                env['Speak']('Adrianne',who,action)
                self.assertEqual(shared,[outcome])
                self.assertEqual(len(self.lines),1)
                if outcome in ('partial','blocked_whole','still_worn'):
                    self.assertEqual(self.lines[0],env['Problem'](outcome))
                else:
                    self.assertEqual(self.lines[0],self.config[env['Pool'](outcome)][0].format(helper='Adrianne',owner='your'))
                self.lines.clear()
                shared.clear()

    def test_rescue_rechecks_outfit_before_releasing(self):
        source=(ROOT/'Source/Scripts/MMEArmorRemoval.psc').read_text()
        source=source.replace('Armor targetArmor =','Actor targetArmor =').replace('+ ownedLock','+ str(ownedLock)')
        calls=[]
        actor=NS(IsEquipped=lambda item:True)
        env=dict(ActorBlock=lambda *a:'',GetRemovableArmor=lambda a:'new',
                 MMETimedArmorLock=NS(IsLocked=lambda a:True,GetLockedArmor=lambda a:'new',
                                     ReleaseQuiet=lambda *a:calls.append('release') or True),
                 QueueVerification=lambda *a:calls.append('queue'))
        exec(translate('RequestActorRemovalExact','target,source,requireSafety,expected',source),env)
        remove=env['RequestActorRemovalExact']
        self.assertFalse(remove(actor,'test',True,'old'))
        self.assertEqual(calls,[])
        self.assertTrue(remove(actor,'test',True,'new'))
        self.assertEqual(calls,['release','queue'])
        calls.clear()
        env['MMETimedArmorLock'].ReleaseQuiet=lambda *a:setattr(actor,'IsEquipped',lambda _:False) or True
        self.assertTrue(remove(actor,'test',True,'new'))
        self.assertEqual(calls,[])

    def test_group_rescue_counts_only_removed_outfits(self):
        service=(ROOT/'Source/Scripts/MMEFollowerArmorRescue.psc').read_text(encoding='utf-8')
        body=service.split('    Int rescued = 0',1)[1].split('EndFunction',1)[0]
        body=re.sub(r'(rescued|accepted) as String',r'str(\1)',body)
        body=body.replace('rescued + " companions','str(rescued) + " companions')
        snippet="Function Report()\nInt rescued = 0\n"+body+"EndFunction"
        env=self.env
        env.update(GetActorName=lambda actor:actor.name,MMEArmorRemoval=NS(GetVerificationDelay=lambda:3),
                   Utility=NS(WaitMenuMode=lambda seconds:waits.append(seconds)),MMEArmorNotices=NS(Blocked=env['Blocked'],RescueLine=env['RescueLine'],ShortResult=env['ShortResult']))
        class Locks(list):
            def Find(self, value):return self.index(value) if value in self else -1
        env['staysOn']=Locks([False,False])
        exec(translate('Report','accepted,companions,outfits,job',snippet),env)
        for states,phrase in [(('off',),'Lydia'),(('late','late'),'2 companions'),(('off','stuck'),'1 of 2'),
                              (('stuck','stuck'),'still on'),((),'Nobody nearby')]:
            for job in ('smith','alchemist','mage',''):
                waits=[]
                friends=[NS(name='Lydia',IsEquipped=lambda item,s=state:s=='stuck' or (s=='late' and not waits)) for state in states]
                env['Report'](len(friends),friends,['coat']*len(friends),job)
                self.assertEqual(len(self.lines),1)
                message=self.lines.pop()
                self.assertIn(phrase,message)
                if states and set(states) <= {'off','late'}:
                    self.assertEqual('smith' in message.lower(),job=='smith')
                    if job:self.assertIn(job,message.lower())
                self.assertEqual(waits,[3] if set(states)-{'off'} else [])

    def test_setback_never_claims_removal(self):
        source=(ROOT/'Source/Scripts/MMEVendorServices.psc').read_text(encoding='utf-8')
        exec(translate('Setback','result',source),self.env)
        for result,expected in [('No separate fitting','blocked_whole'),('Unlock the garment first','blocked_lock'),
                                  ('No timed lock','blocked_unlocked'),('Already fitted','already'),
                                  ('Find someone familiar','unskilled'),('Unexpected','blocked')]:
            self.assertEqual(self.env['Setback']('stage=blocked|reason='+result),expected)
        for reason in ('blocked_whole','blocked_lock','blocked_unlocked','partial','already','still_worn'):
            self.env['Blocked'](reason)
        self.assertEqual(len(set(self.lines)),6)
        self.assertTrue(all(len(line)<=90 for line in self.lines))

class InventoryTests(unittest.TestCase):
    def test_schema_defaults_and_original_bindings(self):
        config=json.loads((ROOT/'SKSE/Plugins/StorageUtilData/MMEAlerts/FlavorNotifications.json').read_text(encoding='utf-8'))
        config={key:value for key,value in config.items() if not key.startswith('_')}
        schema=json.loads((ROOT/'tools/flavor-notification-schema.json').read_text(encoding='utf-8'))
        self.assertEqual(len(config),46)
        self.assertEqual(set(config),set(schema))
        self.assertEqual(len(INVENTORY),26)
        self.assertEqual(sum(e['minor'] for e in INVENTORY),17)
        for e in INVENTORY:
            key=e['key']
            if key in RESCUE_DEFAULTS:
                expected=RESCUE_DEFAULTS[key]
                self.assertEqual(config[key],[expected])
            elif key in ('capacity_half','capacity_full'):
                self.assertEqual(len(config[key]),5)
                self.assertEqual(len(set(config[key])),5)
                for variant in config[key]:
                    self.assertEqual(set(re.findall(r'\{([^{}]+)\}',variant)),{'actor'})
            else:
                self.assertEqual(config[key],[e['template']])
            self.assertEqual(schema[key]['required'],e['requiredTokens'])
            source=(ROOT/e['source']).read_text(encoding='utf-8')
            matching=[line for line in source.splitlines() if 'MMEFlavorText.Text("'+key+'",' in line]
            self.assertEqual(len(matching),1,key)
            original=e['originalExpression'][len('Debug.Notification('):-1]
            if key in RESCUE_DEFAULTS:
                expected=re.sub(r'\{\w+\}', '{}', RESCUE_DEFAULTS[key])
                body=matching[0].split('", ',1)[1].split(', None, ' if key.startswith('rescue_') else ', target, ')[0]
                self.assertEqual(re.sub(r'GetActorName\(target\)|rescuedName|rescued|shownDays','{}',body.replace('"','').replace(' + ','')),expected)
            else:
                self.assertIn(original,matching[0],key+' retains original rendered fallback')
        self.assertNotRegex(SOURCE,r'JsonUtil\.(Save|Set\w+)|RegisterFor|Utility\.Wait|MilkQUEST|SkyrimNetApi')

if __name__=='__main__':unittest.main()
