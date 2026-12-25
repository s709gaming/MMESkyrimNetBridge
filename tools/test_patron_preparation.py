"""Execute the production preparation watchdog branch, with engine boundaries stubbed."""
from pathlib import Path
from types import SimpleNamespace as NS
import unittest,re
from test_tentacle_tiers import translate
SOURCE=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronEncounterController.psc').read_text()
def travel(maid, patron, customer_only=False):
 if maid.GetParentCell()!=patron.GetParentCell():return []
 d=maid.GetDistance(patron)
 return [d, d<=200 and (patron.HasLOS(maid) or (not customer_only and maid.HasLOS(patron)))]
class Actor:
 def HasLOS(self,other):return False
 sit=0
 def GetParentCell(self):return 1
 def GetCurrentScene(self):return None
 def IsInDialogueWithPlayer(self):return False
 def GetSitState(self):return self.sit
 def IsHostileToActor(self, other): return False
class PatronVisit(unittest.TestCase):
 def plan(self,prefer,pose,match,thread=7):
  calls=[]
  def record(name,result):
   def run(pair,*args):
    self.assertEqual(pair,['maid','customer'])
    calls.append((name,*args))
    return result
   return run
  ns=dict(Maid='maid',Patron='customer',Current='4',VisitPose='previous',
          MMEOStimIntegration=NS(PatronScene=record('lookup',pose),StartPatronScene=record('OStim',thread)),
          MMESexLabBreastfeedingBackend=NS(HasPatronScene=lambda _,p:record('check',match)(p),
             StartPatron=lambda _,p,h:record('SexLab',thread)(p,h)),
          MMEState=NS(Milk=lambda:None),MMEExtensionsAPI=NS(IsOStimBreastfeedingAvailable=lambda:prefer),
          Utility=NS(GetCurrentRealTime=lambda:1),RegisterForModEvent=lambda *args:None)
  for name,args in [('PlanVisit','source, customer, preferOStim'),('BeginVisit','')]:
   code=translate(name,args,SOURCE.replace('new Actor[2]','[None,None]'))
   exec(code.replace('):\n','):\n    global VisitPose\n',1),ns)
  planned=ns['PlanVisit']('maid','customer',prefer)
  started=planned and ns['BeginVisit']()
  return started,calls
 def test_pplus_excludes_feeding_even_when_tags_are_missing(self):
  path=Path(__file__).resolve().parents[1]/'fomod/choices/sexlab-pplus/Source/Scripts/MMESexLabBreastfeedingBackend.psc'
  ns=dict(GetStraightScene=lambda:'straight',GetLesbianScene=lambda:'lesbian',
          PapyrusUtil=NS(RemoveString=lambda xs,x:[s for s in xs if s!=x]),
          SexLabRegistry=NS(LookupScenes=lambda pair,tags,*_:pair if tags=="-Aggressive,-Forced" else [],
                            ValidateScenes=lambda ids,pair,tags,_:[i for i in ids if i!="tagged" or tags!="-Breastfeeding"]))
  exec(translate('PatronScenes','pair',path.read_text()),ns)
  feeds=['straight','lesbian','mfbshd01']
  self.assertEqual(ns['PatronScenes'](feeds),[])
  self.assertEqual(ns['PatronScenes'](feeds+['other','tagged']),['other'])
  start=path.read_text().split('Function StartPatron(',1)[1].split('EndFunction',1)[0]
  self.assertIn('Actor[] noVictims = new Actor[1]',start)
  self.assertNotIn('noVictims[',start)
  self.assertIn('StartSceneExA(pair, choices, noVictims, "-Aggressive,-Forced", None, 1, hookName)',start)
  for name,call in [('OwnsPatron','GetPositions'),('IsBreastfeedingThread','GetActiveScene'),('EndOwnedScene','StopAnimation')]:
   body=path.read_text().split('Function '+name+'(',1)[1].split('EndFunction',1)[0]
   guard='thread.GetStatus() > 1' if name=='EndOwnedScene' else 'thread.GetStatus() <= 1'
   self.assertLess(body.index(guard),body.index('thread.'+call+'('))

 def test_classic_skips_registered_feeds(self):
  path=Path(__file__).resolve().parents[1]/'Source/Scripts/MMESexLabBreastfeedingBackend.psc'
  ns=dict(Utility=NS(RandomInt=lambda *_:0))
  api=NS(AnimSlots=NS(GetbyRegistrar=lambda name:name),PickAnimationsByActors=lambda pair,*_:list(pair))
  exec(translate('PatronChoice','api, ordered',path.read_text().replace('sslBaseAnimation','Actor')),ns)
  feeds=['zjBreastFeeding','zjBreastFeedingVar','MMEFeedingShadowman']
  self.assertIsNone(ns['PatronChoice'](api,feeds))
  self.assertEqual(ns['PatronChoice'](api,feeds+['other']),'other')

 def test_redraw_excludes_missing_and_disabled_services(self):
  options=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronOptions.psc').read_text()
  weights=dict(patronFeed=0,patronShow=0,patronSex=100)
  ns=dict(JsonUtil=NS(GetIntValue=lambda _,key,default:weights[key]),Ready=lambda *_:True,CanShow=lambda _:True,
          MMEExtensionsNative=NS(DrawPatronService=lambda f,s,x,mask:mask))
  exec(translate('DrawService','maid, working, backend, allowSex',options),ns)
  for feed,show,expected in [(0,0,''),(10,0,'feed'),(0,10,'show')]:
   weights.update(patronFeed=feed,patronShow=show)
   self.assertEqual(ns['DrawService']('maid',True,'OStim',False),expected)

 def test_no_ostim_match_uses_sexlab(self):
  self.assertEqual(self.plan(True,'',True),(True,[('lookup',),('check',),('SexLab','MMEPatron4')]))
 def test_decline_never_starts_a_second_thread(self):
  self.assertEqual(self.plan(True,'pose',True,-1),(False,[('lookup',),('OStim','MMEPatron4','pose')]))
 def test_unavailable_pair_and_disabled_ostim(self):
  self.assertEqual(self.plan(True,'',False),(False,[('lookup',),('check',)]))
  self.assertEqual(self.plan(False,'pose',True),(True,[('check',),('SexLab','MMEPatron4')]))

class PatronPayment(unittest.TestCase):
 def test_payment_belongs_to_one_completed_pair(self):
  paid=[]
  def worker(maid,token,price):
   ns=dict(Settled=False,WorkVisit=maid=='work',MMEPatronOptions=NS(PayNow=lambda fee,work:fee>0 and not work),Maid=maid,Current=token,AgreedPay=price,AgreedBonus=token*5,Record=lambda msg:None,
           MMEPatronService=NS(Pay=lambda *args:paid.append(args)))
   code=translate('CompleteService','',SOURCE.replace('Trace(', 'Record('))
   exec(code.replace('def CompleteService():','def CompleteService():\n    global Settled, ExpectedTurn, ActiveTurn'),ns)
   return ns
  first,second,free=worker('one',4,50),worker('two',5,100),worker('three',6,0)
  for pair in (first,second,first,free,second,free,worker('work',7,50)):
   pair['CompleteService']()
   self.assertTrue(pair['Settled'])
   self.assertEqual(pair['ExpectedTurn'],3)
  self.assertEqual(paid,[('one',50,4,20),('two',100,5,25)])

class PatronPreview(unittest.TestCase):
 def setUp(self):
  source=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronDialogue.psc').read_text()
  source=re.sub(r'\b(?:Cell|GlobalVariable|Quest|Form|ReferenceAlias|MMEPatronEncounterController) (\w+) =',r'Actor \1 =',source)
  source=re.sub(r' as (GlobalVariable|Quest|ReferenceAlias|MMEPatronEncounterController)\b','',source)
  source=re.sub(r'(?m)^ +encounter.Trace\(.*\)$','',source)
  self.flags={};self.slots={};self.checked=[];self.roles=[]
  self.patron=NS(GetParentCell=lambda:1)
  self.roster=[]
  def alias(slot):
   return NS(Clear=lambda:self.slots.pop(slot,None),ForceRefTo=lambda who:self.slots.update({slot:who}))
  def form(key,plugin):
   if key==0x800:return NS(GetAliasById=alias)
   return NS(SetValue=lambda value:self.flags.update({key:value}),SetName=lambda caption:None)
  controller=NS(Enabled=lambda:True,Safe=lambda a:self.checked.append(a) or True,
   GetElsiePatronExclusions=lambda:self.roles.append(1),MilkRoleForOffer=lambda *args:False)
  self.ns=dict(MMEPatronService=NS(Ready=lambda a,m:bool(a),Minimum=lambda:50,PlayerCanBuy=lambda cost:True,AllowMaidCustomers=lambda:True,BasePay=lambda player:0),
   MMELocalization=NS(Text=lambda s:s),MMEAlertsSkyrimNet=NS(RenderMessage=lambda msg,actor:msg.replace('{actor}',actor)),Self=controller,MenuGeneration=0,SlotsInitialized=False,VisibleSlots=0,
   Game=NS(GetDialogueTarget=lambda:self.patron,GetFormFromFile=form,GetPlayer=lambda:None),
   Quest=NS(GetQuest=lambda name:NS(MilkMaid=self.roster)),Utility=NS(GetCurrentRealTime=lambda:0),
   MMEPatronEncounterCoordinator=NS(Available=lambda:NS(CanQueueDialogue=lambda:True),Reserved=lambda a:False),
   MMEState=NS(Amount=lambda a:1),MMEActorPreparation=NS(SocialBlockReason=lambda a:''))
  code=translate('RefreshCandidates','',source.replace("((npcPay > 0) as Int)", "(npcPay > 0)").replace("((playerPay > 0) as Int)", "(playerPay > 0)"))
  exec(code.replace('def RefreshCandidates():','def RefreshCandidates():\n    global MenuGeneration, SlotsInitialized, VisibleSlots'),self.ns)
  self.refresh=self.ns['RefreshCandidates']
 def maid(self,distance):
  return NS(Is3DLoaded=lambda:True,GetParentCell=lambda:1,GetDistance=lambda a:distance,
   IsHostileToActor=lambda a:False,GetDisplayName=lambda:'Maid')
 def test_empty_or_distant_roster_skips_faction_and_actor_work(self):
  self.roster.extend([None,self.maid(1501)])
  self.refresh()
  self.assertEqual(self.checked,[self.patron])
  self.assertEqual([],self.roles)
  self.assertEqual(1,self.flags[0xFD7])
  self.flags.clear()
  self.refresh()
  self.assertEqual({0xFD7:1,0xFD8:0},self.flags)
 def test_four_slots_shrink_and_disabled_menu_clears_remaining_choice(self):
  self.roster.extend(self.maid(40) for _ in range(6))
  self.refresh()
  self.assertEqual(4,len(self.slots))
  self.assertEqual([1],self.roles)
  self.roster[:]=[self.maid(70)]
  self.refresh()
  self.assertEqual({100:self.roster[0]},self.slots)
  self.assertEqual([1,0,0,0],[self.flags[i] for i in range(0xBA0,0xBA4)])
  self.ns['Self'].Enabled=lambda:False
  self.refresh()
  self.assertEqual({},self.slots)
  self.assertEqual(0,self.flags[0xBA0])
  self.assertEqual(0,self.flags[0xFD7])
 def test_closed_menu_cannot_publish_late_candidate(self):
  self.roster.append(self.maid(40))
  self.ns['MMEActorPreparation'].SocialBlockReason=lambda a:self.ns.update(MenuGeneration=2) or ''
  self.refresh()
  self.assertEqual({},self.slots)
  self.assertEqual(0,self.flags[0xBA0])

class PatronPreparation(unittest.TestCase):
 def setUp(self):
  self.result=[];self.ready=[0,0];self.reason=['',''];self.now=0
  maid,patron=Actor(),Actor()
  def index(a):return 0 if a is maid else 1
  def finish(success,reason):self.result.append(('finish',success,reason));self.ns['Phase']='cancelled'
  def approach():self.result.append(('approach',));self.ns['Phase']='approaching';self.ns['Deadline']=35
  self.ns=dict(WorkVisit=False,WorkWave=0,ServiceKind='feed',Observing=False,TraceBlockedPair=lambda feed:None,StillEligible=lambda:True,CompleteService=lambda:None,UpdatingEncounter=False,LastLineAt=-1,AutoEpisode=0,AutoEpoch=0,AutoFeedingObserved=False,ObserveStanding=lambda:None,TravelRunner=None,SampleTravel=lambda *args:None,EndTravelTiming=lambda reason:None,Phase='preparing',Maid=maid,Patron=patron,Owner='test',Epoch=1,Deadline=10,MaidPreparation=1,PatronPreparation=2,
   PlayerSource=False,PlayerReceives=False,DirectDialogue=False,Busy=lambda:self.ns['Phase']!='cancelled',Enabled=lambda:True,Safe=lambda a:True,CancelRequested=False,
   MMEExtensionsNative=NS(GetMovementSlapSession=lambda:1),
   MMEActorPreparation=NS(CheckReadiness=lambda a,o,n,social:-2 if self.reason[index(a)] else self.ready[index(a)],GetReadiness=lambda a,o,n:self.ready[index(a)]),
   Finish=finish,BeginApproach=approach,FeedingService=lambda:None,QueueApproachRetry=lambda *args:False,GetTravelScene=lambda:None,GetReplyScene=lambda:None,
   Utility=NS(GetCurrentRealTime=lambda:self.now),Alarm=lambda reason:self.result.append(('alarm',reason)),
   TraceHandoffWait=lambda detail:None,RegisterForSingleUpdate=lambda seconds:self.result.append(('tick',seconds)))
  def facts(a,b):
   if not self.ns['Safe'](a):return 2
   if not self.ns['Safe'](b):return 4
   return (1 | (8 if a.IsHostileToActor(b) or b.IsHostileToActor(a) else 0)
     | (16 if a.GetSitState() else 0) | (32 if b.GetSitState() else 0)
     | (64 if a.GetCurrentScene() or b.GetCurrentScene() else 0)
     | (128 if a.GetParentCell()!=b.GetParentCell() else 0))
  self.ns.update(PairTicket=12,Math=NS(LogicalAnd=int.__and__))
  self.ns['MMEExtensionsNative'].PatronPairFacts=facts
  self.ns['MMEExtensionsNative'].PatronTravelFacts=travel
  source=SOURCE.replace('Trace("completion confirmed before cancellation")','RecordLateCancel()').replace('Scene sourceScene','Actor sourceScene').replace('Scene customerScene','Actor customerScene').replace('Scene maidScene','Actor maidScene').replace('Scene patronScene','Actor patronScene').replace('Event OnUpdate()','Function OnUpdate()').replace('EndEvent','EndFunction').replace('MMEDebug feed','Actor feed').replace('Scene travel','Actor travel').replace('Scene reply','Actor reply').replace('Package hold','Actor hold').replace('If Phase == "settling_offer"'+chr(10)+'                Trace("timing | standing hold confirmed | seconds=" + (Utility.GetCurrentRealTime() - (Deadline - 5.0)))'+chr(10)+'            EndIf'+chr(10)+'            If PlayerSource','If PlayerSource')
  exec(translate('Busy','',source),self.ns)
  exec(translate('ScheduleEncounterUpdate','',source),self.ns)
  for name,fields in [('OnUpdate','UpdatingEncounter'),('AdvanceEncounter','Phase, Deadline, FeedRequest, WorkWave')]:
   code=translate(name,'',re.sub(r'(?m)^ +TraceHandoffWait\(.*\)\r?$','',source))
   exec(code.replace(f'def {name}():',f'def {name}():\n    global {fields}'),self.ns)
 def test_stalled_closing_does_not_hold_a_paid_pair(self):
  self.ns.update(Phase='aftermath',AfterScene=NS(IsPlaying=lambda:True),ExpectedTurn=3,ActiveTurn=-1,Deadline=8)
  self.now=9
  self.ns['AdvanceEncounter']()
  self.assertIn(('finish',True,'closing line skipped'),self.result)
 def test_empty_search_skips_both_gender_pools_and_logs_once(self):
  native=self.ns['MMEExtensionsNative']
  native.GetPatronCandidates=lambda *_:[]
  native.PatronPool=lambda *_:self.fail('Empty search should skip filtering')
  self.ns.update(PreferredSex=1,StrictSex=False,MMEPatronService=NS(AllowMaidCustomers=lambda:False),
                 SearchResult=lambda *args:self.result.append(args))
  code=SOURCE.replace('Faction excludedMaids','Actor excludedMaids')
  exec(translate('SearchPatrons','source,excluded,milk,elsieRoles',code),self.ns)
  self.assertIsNone(self.ns['SearchPatrons'](Actor(),None,None,[]))
  self.assertEqual([(None,self.now,0,0)],self.result)
 def test_closing_subtitle_and_voice_work_without_diagnostic_hud_reads(self):
  # Keep the HUD read inside the trace argument, omitting Papyrus string conversions.
  source=re.sub(r'(?m)^( +)Trace\(.*(UI\.GetString\(.*?\)).*$',r'\1\2',SOURCE)
  source=re.sub(r'(?m)^( +)Trace\(.*$',r'\1pass',source)
  code=translate('LineBegin','turn,speaker,spokenLine',source)
  exec(code.replace('):\n','):\n    global ActiveTurn, ClosingSubtitle, Deadline\n',1),self.ns)
  self.ns['Maid'].GetDisplayName=lambda:'Maid'
  self.ns.update(Phase='clicked_closing',ExpectedTurn=2,PlayerSource=True,PoseHeld=False,
                 MMELocalization=NS(Text=lambda text:text),PlayOfferPose=lambda turn:None,
                 UI=NS(InvokeString=lambda *args:self.result.append(args[-1]),GetString=lambda *_:self.result.append('probe')),
                 MMEAlertsSkyrimNet=NS(VoicePatronClosingLine=self.result.append))
  for logging in (False,True):
   self.result.clear()
   self.ns.update(ActiveTurn=-1,MMELog=NS(IsDiagnosticEnabled=lambda:logging))
   self.ns['LineBegin'](2,self.ns['Maid'],'line')
   self.assertEqual(['Maid: line','line']+(['probe'] if logging else []),self.result)
 def test_search_reuses_roles_and_prefers_ready_pair(self):
  nearby=[Actor(),Actor(),Actor()]
  for a,d in zip(nearby,[60,125,70]):
   a.distance=d
   a.HasLOS=lambda other:True
  nearby[0].sit=3
  source=NS(GetDistance=lambda who:who.distance)
  roles=object();checked=[]
  def check(who,other,distance,milk,exclusions,allow):
   self.assertIs(exclusions,roles)
   checked.append(who)
   return True
  self.ns.update(Game=NS(GetPlayer=lambda:None),CandidateInSearchForOffer=check,SearchResult=lambda chosen,*args:chosen,MMEPatronService=NS(AllowMaidCustomers=lambda:False))
  self.ns['MMEExtensionsNative'].GetPatronCandidates=lambda maid,excluded,excludedMaids:nearby
  code=SOURCE.replace('Faction excludedMaids', 'Actor excludedMaids').replace('    Actor chosen\n','    Actor chosen = None\n')
  self.ns.update(PreferredSex=-1,StrictSex=False)
  exec(translate('BestPatron','nearby,source,excluded,milk,elsieRoles,allowMaids,lookupAt',code),self.ns)
  exec(translate('SearchPatrons','source,excluded,milk,elsieRoles',code),self.ns)
  self.assertIs(nearby[1],self.ns['SearchPatrons'](source,nearby[2],None,roles))
  self.assertEqual(nearby[:2],checked)
  # The preferred group gets first pick, preserving distance order and all existing checks.
  self.ns['MMEExtensionsNative'].PatronPool=lambda pool,sex:nearby[:1] if sex==1 else nearby[1:]
  self.ns.update(PreferredSex=1,StrictSex=True)
  self.assertIs(nearby[0],self.ns['SearchPatrons'](source,nearby[2],None,roles))
  self.assertIsNone(self.ns['SearchPatrons'](source,nearby[0],None,roles))
  self.ns['StrictSex']=False
  self.assertIs(nearby[1],self.ns['SearchPatrons'](source,nearby[0],None,roles))
  self.ns.update(PreferredSex=0,StrictSex=True)
  self.assertIs(nearby[1],self.ns['SearchPatrons'](source,nearby[2],None,roles))
 def test_search_winner_is_rechecked_before_reservation(self):
  taken=set()
  target=Actor()
  target.GetCurrentScene=lambda:None
  target.IsInDialogueWithPlayer=lambda:False
  self.ns.update(MilkRoleForOffer=lambda *a:False)
  self.ns["MMEExtensionsNative"].PatronReserved=lambda actor,own:actor in taken
  exec(translate('PatronAvailable','target,source,distance,milk,elsieRoles,allowInvitedMaid',SOURCE),self.ns)
  available=lambda d:self.ns['PatronAvailable'](target,Actor(),d,None,[],False)
  self.assertTrue(available(100))
  self.assertFalse(available(1501))
  taken.add(target)
  self.assertFalse(available(100))
 def test_installed_menu_signatures(self):
  for name,count in [('MilkRole',3),('Candidate',2),('CandidateInSearch',5)]:
   params=re.search(r'Bool Function '+name+r'\(([^)]*)\)', SOURCE).group(1)
   self.assertEqual(len(params.split(',')),count,name)
 def test_invited_maid_allowed_but_search_and_slave_exclusions_still_apply(self):
  roles=[]
  milk=NS(MilkSlave=NS(Find=lambda actor:-1),MilkMaid=NS(Find=lambda actor:0),MilkMaidFaction=None,MilkSlaveFaction=None)
  ns=dict(StorageUtil=NS(GetIntValue=lambda *args:0,HasFloatValue=lambda *args:True))
  source=SOURCE.replace('Faction role = elsieRoles[i] as Faction','Actor role = elsieRoles[i]')
  exec(translate('MilkRoleForOffer','target,milk,elsieRoles,allowInvitedMaid=False',source),ns)
  blocked=ns['MilkRoleForOffer']
  self.assertTrue(blocked(Actor(),milk,roles))
  self.assertFalse(blocked(Actor(),milk,roles,True))
  milk.MilkSlave.Find=lambda actor:0
  self.assertTrue(blocked(Actor(),milk,roles,True))
  self.assertIn('invitedMaidAllowed = MMEPatronService.AllowMaidCustomers()', SOURCE)
 def test_reply_wait_cleans_up_or_passes_to_preparation(self):
  calls=[]
  who=NS(GetCurrentScene=lambda:None,GetSitState=lambda:0,IsInDialogueWithPlayer=lambda:False,
         EvaluatePackage=lambda:calls.append("resume"))
  flags=dict(owner="",target=who)
  ns=dict(WaitingListener=None,ClickListener=who,Safe=lambda actor:True,
   Game=NS(GetPlayer=lambda:"player",GetDialogueTarget=lambda:flags["target"]),
   MMEAnimationSafety=NS(GetOwner=lambda actor:""),
   MMEActorPreparation=NS(HoldPackage=lambda:"hold",OwnerKey=lambda:"owner"),
   MMEExtensionsNative=NS(GetMovementSlapSession=lambda:1),
   StorageUtil=NS(GetStringValue=lambda *args:flags["owner"]),
   ActorUtil=NS(AddPackageOverride=lambda *args:calls.append("queue"),
                RemovePackageOverride=lambda *args:calls.append("remove") or True))
  for name,args in [("BeginReplyWait","listener,clickEpoch"),("EndReplyWait","")]:
   code=translate(name,args,SOURCE.replace("Package hold =","hold ="))
   exec(code.replace("):\n","):\n    global WaitingListener\n",1),ns)
  begin,end=ns["BeginReplyWait"],ns["EndReplyWait"]
  begin(who,0)
  flags["target"]="different"
  begin(who,1)
  flags["target"]=who
  flags["owner"]="someone else"
  begin(who,1)
  self.assertEqual(calls,[])
  flags["owner"]=""
  begin(who,1)
  begin(who,1)
  end()
  end()
  self.assertEqual(calls,["queue","remove","resume"])
  calls.clear()
  begin(who,1)
  flags["owner"]="PatronEncounter.4"
  end()
  self.assertEqual(calls,["queue"])
  self.assertIsNone(ns["WaitingListener"])
  self.assertIn("Function Recover()\n    EndReplyWait()",SOURCE)
  self.assertLess(SOURCE.index("BeginReplyWait(explicitPatron"),SOURCE.index("Float untilClose"))
 def test_clicked_offer_release_reasons(self):
  class Distance(float):
   def __radd__(self,prefix):return prefix+str(self)
  flags=dict(session=7,menu=False,enabled=True,movement=True,sit=0,safe=True,maid=True,cell=1,distance=180,reserved=False)
  player=NS(GetSitState=lambda:flags["sit"],GetParentCell=lambda:1,GetDistance=lambda actor:Distance(flags["distance"]))
  npc=NS(GetParentCell=lambda:flags["cell"])
  ns=dict(MMEExtensionsNative=NS(GetMovementSlapSession=lambda:flags["session"]),
   UI=NS(IsMenuOpen=lambda name:flags["menu"]),Enabled=lambda:flags["enabled"],
   Game=NS(IsMovementControlsEnabled=lambda:flags["movement"]),Safe=lambda who:flags["safe"],
   MMEExtensionsAPI=NS(IsMilkMaid=lambda who:flags["maid"]),
   PairTicket=22)
  ns["MMEExtensionsNative"].PatronReserved=lambda who,ticket:flags["reserved"]
  exec(translate("DialogueRange","",SOURCE),ns)
  ns["DialogueRange"]=lambda limit=ns["DialogueRange"]():Distance(limit)
  exec(translate("ClickReleaseBlock","source,receiver,clickEpoch",SOURCE),ns)
  check=ns["ClickReleaseBlock"]
  self.assertEqual(check(player,npc,7),"")
  self.assertEqual(check(player,None,7),"actor missing")
  for key,bad,expected in [
   ("session",8,"save changed"),("menu",True,"dialogue still open"),("enabled",False,"encounters disabled"),
   ("movement",False,"movement controls disabled"),("sit",3,"player not standing"),("safe",False,"player unavailable"),
   ("maid",False,"player no longer a Milk Maid"),("cell",2,"different cells"),
   ("distance",181,"out of range | distance=181.0 | limit=180.0"),("reserved",True,"player already reserved")]:
   with self.subTest(key=key):
    original=flags[key]
    flags[key]=bad
    self.assertEqual(check(player,npc,7),expected)
    flags[key]=original
  self.assertIn("ClickReleaseBlock(source, explicitPatron, clickEpoch)",SOURCE)
 def setup_closing(self):
  def request(a,b,caller):
   self.result.append(('request',caller))
   return 101
  self.ns.update(StopOfferPose=lambda:True,StopPatronGesture=lambda:True,
   ReleasePose=lambda:None,ReleasePreparation=lambda:None,ReleasePlayerMovement=lambda:None,
   FeedingService=lambda:NS(RequestBreastfeeding=request,GetBreastfeedingRequestState=lambda token:'accepted'))
  maid,patron=self.ns['Maid'],self.ns['Patron']
  maid.GetCurrentScene=patron.GetCurrentScene=lambda:None
  maid.IsInDialogueWithPlayer=patron.IsInDialogueWithPlayer=lambda:False
  patron.GetCurrentPackage=lambda:'hold'
  self.ns['MMEActorPreparation'].HoldPackage=lambda:'hold'
  self.ns.update(Phase='clicked_closing',ExpectedTurn=3,ActiveTurn=-1,
   GetReplyScene=lambda:NS(IsPlaying=lambda:False),DialoguePairInRange=lambda a,b:True,
   MMEAnimationSafety=NS(Owns=lambda a,o:True),Trace=lambda msg:None)
  self.ns.update(PlayerSource=True,DirectDialogue=True)
 def test_clicked_line_finishes_while_patron_stands(self):
  self.setup_closing()
  self.ready[:]=[1,0]
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'clicked_closing')
  self.ready[1]=1
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'starting')
  self.assertEqual(self.ns['FeedRequest'],101)
  self.ns['OnUpdate']()
  self.assertEqual(self.result.count(('request','PatronEncounter')),1)
 def test_reentry_during_handoff_is_ignored(self):
  self.setup_closing()
  self.ready[:]=[1,1]
  self.ns['ReleasePose']=self.ns['OnUpdate']
  self.ns['OnUpdate']()
  self.assertEqual(self.result.count(('request','PatronEncounter')),1)
  self.assertFalse(self.ns['UpdatingEncounter'])
 def test_held_or_interrupted_pair_cannot_start(self):
  self.setup_closing()
  self.ready[:]=[1,1]
  self.ns['Patron'].GetCurrentPackage=lambda:'unrelated'
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'clicked_closing')
  self.ns['Patron'].GetCurrentScene=lambda:'new scene'
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'cancelled')
  self.assertFalse(any(item[0]=='request' for item in self.result))
 def test_last_line_wakes_watchdog_once_and_waits_for_scene(self):
  self.setup_closing()
  self.ns.update(Phase='offering',PlayerReceives=True,PlayerSource=False,ExpectedTurn=0,ActiveTurn=0,
   UnregisterForUpdate=lambda:None,GetReplyScene=lambda:NS(IsPlaying=lambda:True))
  code=translate('LineDone','turn,speaker',SOURCE)
  exec(code.replace('def LineDone(turn,speaker):','def LineDone(turn,speaker):\n    global LastLineAt, ExpectedTurn, ActiveTurn'),self.ns)
  self.ns['LineDone'](0,self.ns['Patron'])
  self.assertEqual([],self.result)
  self.ns['LineDone'](0,self.ns['Maid'])
  self.ns['LineDone'](0,self.ns['Maid'])
  self.assertEqual([('tick',0.05)],self.result)
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'offering')
  self.ns['GetReplyScene']=lambda:NS(IsPlaying=lambda:False)
  self.ns['OnUpdate']()
  self.assertEqual(self.result.count(('request','PatronEncounter')),1)
 def test_scene_must_release_actors_after_playback(self):
  self.setup_closing()
  reply=NS(IsPlaying=lambda:False)
  self.ns.update(Phase='offering',LastLineAt=0,GetReplyScene=lambda:reply)
  self.ns['Maid'].GetCurrentScene=lambda:reply
  self.ns['OnUpdate']()
  self.assertEqual([('tick',0.25)],self.result)
  self.ns['Maid'].GetCurrentScene=lambda:None
  self.ns['OnUpdate']()
  self.assertEqual(self.result.count(('request','PatronEncounter')),1)
 def test_expired_closing_does_not_start_feeding(self):
  self.setup_closing()
  self.ready[:]=[1,1]
  self.now=11
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'cancelled')
  self.assertFalse(any(item[0]=='request' for item in self.result))
 def test_new_dialogue_during_release_blocks_handoff(self):
  self.setup_closing()
  self.ready[:]=[1,1]
  self.ns['ReleasePreparation']=lambda:setattr(self.ns['Maid'],'IsInDialogueWithPlayer',lambda:True)
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'cancelled')
  self.assertFalse(any(item[0]=='request' for item in self.result))
 def test_cancel_during_cleanup_does_not_start_feeding(self):
  self.setup_closing()
  self.ready[:]=[1,1]
  self.ns['StopOfferPose']=lambda:self.ns.update(CancelRequested=True) or True
  self.ns['OnUpdate']()
  self.assertEqual(self.ns['Phase'],'cancelled')
  self.assertFalse(any(item[0]=='request' for item in self.result))

 def test_clicked_offer_cues_pose_once_and_keeps_final_turn(self):
  clicked=SOURCE.split("Int Function RequestClickedOffer(")[1].split("EndFunction")[0]
  self.assertLess(clicked.index("If earlyPose"),clicked.index("ElseIf customOpening"))
  self.assertEqual(clicked.count("SendAnimationEvent(source, ClickEvent)"),1)
  self.assertIn("ExpectedTurn = 2",SOURCE)
  early=(Path(__file__).resolve().parents[1]/"Source/Scripts/MMEDrinkTracker.psc").read_text().split("Event OnPatronSpeechStarted(")[1].split("EndEvent")[0]
  self.assertLess(early.index("IsMilkMaid(player)"),early.index("SendAnimationEvent"))
  self.assertNotIn("Utility.Wait",early)
  self.assertLess(early.index("FeedingHasPairMember"),early.index("SendAnimationEvent"))
  self.assertLess(clicked.index("FeedingHasPairMember"),clicked.index("SendAnimationEvent"))
  cleanup=clicked.split("CloseClickObservers()",1)[1]
  self.assertLess(cleanup.index("FeedingHasPairMember"),cleanup.index("IdleForceDefaultState"))
  self.assertLess(cleanup.index("ExternalResetBlockReason"),cleanup.index("IdleForceDefaultState"))
 def test_queued_feeding_and_external_scenes_block_either_participant(self):
  api=(Path(__file__).resolve().parents[1]/"Source/Scripts/MMEPatronEncounterAPI.psc").read_text()
  api=api.replace('MMEDebug service =','Actor service =').replace(' as MMEDebug','')
  owned=set()
  ostim=set()
  sexlab=set()
  ns=dict(Game=NS(GetFormFromFile=lambda *_:NS(OwnsParticipant=owned.__contains__)),
          MMEOStimIntegration=NS(IsActorInScene=ostim.__contains__,IsActorInSexLab=sexlab.__contains__))
  exec(translate('FeedingHasPairMember','source,receiver',api),ns)
  blocked=ns['FeedingHasPairMember']
  for system in (owned,ostim,sexlab):
   system.add('someone else')
   self.assertFalse(blocked('player','Jenassa'))
   for actor in ('player','Jenassa'):
    system.add(actor)
    self.assertTrue(blocked('player','Jenassa'))
    system.remove(actor)
 def test_offer_holds_the_pair_before_dialogue(self):
  hold=object()
  def request_hold(actor,owner):
   self.result.append(('hold',actor))
   return True
  self.ns.update(Phase='ready_offer',PlayerSource=True,Trace=lambda msg:None,
   MMEAnimationSafety=NS(Owns=lambda *args:True),
   MMEPatronPoses=NS(Face=lambda actor,target:self.result.append(('face',actor,target))),
   PlayOfferPose=lambda turn:self.result.append(('pose',turn)),ObservePatronGesture=lambda:None,
   GetReplyScene=lambda:NS(Start=lambda:self.result.append(('reply',))))
  prep=self.ns['MMEActorPreparation']
  prep.HoldForSocialPresentation=request_hold
  prep.HoldPackage=lambda:hold
  for actor in (self.ns['Maid'],self.ns['Patron']):
   actor.GetCurrentScene=lambda:None
   actor.GetCurrentPackage=lambda:hold
  for expected in ('settling_offer','offering'):
   self.ns['OnUpdate']()
   self.assertEqual(expected,self.ns['Phase'])
   self.assertTrue(self.ns['Busy']())
  self.assertEqual([('face',self.ns['Patron'],self.ns['Maid']),('reply',)],
   [result for result in self.result if result[0]!='tick'])
 def test_waits_for_both_without_starting_or_holding_movement(self):
  self.ready=[1,0];self.ns['OnUpdate']();self.assertEqual([('tick',0.25)],self.result)
 def test_standing_pair_reuses_hold_until_travel_changes_it(self):
  prep=self.ns['MMEActorPreparation']
  prep.HoldForSocialPresentation=lambda *args:self.result.append(('refresh',)) or True
  self.ready=[1,1]
  exec(translate('EnsurePresentationHold','target, preparation',SOURCE),self.ns)
  self.assertTrue(self.ns['EnsurePresentationHold'](self.ns['Maid'],2147483647))
  self.assertEqual([],self.result)
  self.ns['Phase']='approaching'
  self.assertTrue(self.ns['EnsurePresentationHold'](self.ns['Maid'],2147483647))
  self.assertEqual([('refresh',)],self.result)
 def test_both_ready_handoff(self):
  self.ready=[1,1];self.ns['OnUpdate']();self.assertEqual([('approach',),('tick',1.0)],self.result)
 def test_dismissal_during_customer_selection_prevents_commit(self):
  request=SOURCE.split('Int Function RequestInternal(',1)[1].split('EndFunction',1)[0]
  selected=request.index('If mode == 3 && (!host || !host.OnDuty(source))')
  self.assertLess(request.rindex('ClaimCustomer('),selected)
  self.assertLess(request.index('!PlanVisit('),selected)
  self.assertLess(selected,request.index('SlotIndex = SlotNumber()'))
  guard=request[selected:].split('EndIf',1)[0]+'EndIf'
  source='Function Guard()\n'+guard+'\nReturn 1\nEndFunction'
  exec(translate('Guard','mode,host,source',source),self.ns)
  maid=self.ns['Maid']
  check=self.ns['Guard']
  self.assertEqual(0,check(3,None,maid))
  self.assertEqual(0,check(3,NS(OnDuty=lambda actor:False),maid))
  self.assertEqual(1,check(3,NS(OnDuty=lambda actor:actor is maid),maid))
  self.assertEqual(1,check(4,None,maid))
 def test_dismissal_during_second_reservation_stops_preparation(self):
  source=re.sub(r'(?m)^( +)Trace\(.*$',r'\1pass',SOURCE)
  code=translate('PreparePair','chosen,clicked=False',source)
  exec(code.replace('):\n','):\n    global Phase, Patron, Deadline\n',1),self.ns)
  employer=NS(OnDuty=lambda actor:True)
  def reserve(actor,*args):
   if actor is self.ns['Patron']:employer.OnDuty=lambda actor:False
   return 1
  alias=NS(ForceRefTo=lambda actor:None)
  self.ns.update(WorkVisit=True,Employer=employer,RegisterPairVoices=lambda *_:None,MaidAlias=alias,PatronAlias=alias,
                 MMEFullnessState=NS(Block=lambda *_:None),MMELog=NS(IsDiagnosticEnabled=lambda:False))
  self.ns['MMEActorPreparation'].BeginSocial=reserve
  self.assertFalse(self.ns['PreparePair'](self.ns['Patron']))
  self.assertEqual([('finish',False,'work order ended')],self.result)
 def test_work_ending_before_service_cancels_without_an_approach_or_offer(self):
  self.ready[:]=[1,1]
  self.ns.update(WorkVisit=True,FeedingService=lambda:self.fail('backend read after dismissal'))
  for phase in ('preparing','retrying','approaching','ready_offer','settling_offer','offering'):
   for employer in (None,NS(OnDuty=lambda actor:False)):
    with self.subTest(phase=phase,employer=employer):
     self.result.clear()
     self.ns.update(Phase=phase,Employer=employer)
     self.ns['OnUpdate']()
     self.assertEqual([('finish',False,'work order ended')],self.result)
 def test_work_ending_during_release_blocks_backend_dispatch(self):
  self.setup_closing()
  employer=NS(OnDuty=lambda actor:True)
  self.ns.update(Phase='offering',WorkVisit=True,Employer=employer,PlayerSource=False,DirectDialogue=False,
                 ReleasePreparation=lambda:setattr(employer,'OnDuty',lambda actor:False))
  self.ns['OnUpdate']()
  self.assertEqual('cancelled',self.ns['Phase'])
  self.assertFalse(any(entry[0]=='request' for entry in self.result))
 def test_dismissal_leaves_started_service_and_goodbye_intact(self):
  state=['started']
  employer=NS(OnDuty=lambda actor:self.fail('duty check after dispatch'),ConfirmWork=lambda wave:self.result.append(('wave',wave)))
  self.ns.update(Phase='starting',WorkVisit=True,Employer=employer,WorkWave=6,FeedRequest=301,
   FeedingService=lambda:NS(GetBreastfeedingRequestState=lambda token:state[0]),
   CompleteService=lambda:self.result.append(('complete',)),
   AfterScene=NS(Start=lambda:self.result.append(('goodbye',)),IsPlaying=lambda:False))
  self.ns['OnUpdate']()
  self.assertEqual('feeding',self.ns['Phase'])
  state[0]='completed'
  self.ns['OnUpdate']()
  self.assertEqual('aftermath',self.ns['Phase'])
  self.ns['OnUpdate']()
  self.assertEqual([('wave',6),('complete',),('goodbye',),('finish',True,'aftermath ended')],
                   [entry for entry in self.result if entry[0]!='tick'])
 def test_failed_preparation_cleans_without_rescheduling(self):
  self.ready=[1,-2];self.ns['OnUpdate']();self.assertEqual([('finish',False,'preparation interrupted')],self.result)
 def test_new_foreign_scene_blocks(self):
  self.reason[1]='dialogue or scene active';self.ns['OnUpdate']();self.assertEqual('finish',self.result[0][0]);self.assertEqual(1,len(self.result))
 def test_normal_standing_timeout_is_not_an_alarm(self):
  self.now=11;self.ns['OnUpdate']();self.assertEqual([('finish',False,'phase timeout')],self.result)
 def test_disabled_encounter_cleans_before_preparation(self):
  self.ns['Enabled']=lambda:False;self.ns['OnUpdate']();self.assertEqual([('finish',False,'patron offers disabled')],self.result)
 def test_completed_fee_survives_late_cancel_and_only_one_backend_read(self):
  reads=[]
  self.ns.update(Phase='feeding',FeedRequest=401,CancelRequested=True,RecordLateCancel=lambda:None,
   FeedingService=lambda:NS(GetBreastfeedingRequestState=lambda t:reads.append(t) or 'completed'),
   CompleteService=lambda:self.result.append(('pay',)))
  self.ns['OnUpdate']()
  self.assertEqual([401],reads)
  self.assertEqual([('pay',),('finish',False,'cancelled by caller')],self.result)
 def test_interrupted_service_does_not_pay(self):
  self.ns.update(Phase='starting',FeedRequest=301,CancelRequested=True,
   FeedingService=lambda:NS(GetBreastfeedingRequestState=lambda t:'started'),
   CompleteService=lambda:self.fail('paid before completion'))
  self.ns['OnUpdate']()
  self.assertEqual([('finish',False,'cancelled by caller')],self.result)
 def test_claim_requires_current_owner_and_last_moment_availability(self):
  calls=[]
  maid=self.ns['Maid']
  maid.GetDistance=lambda a:50
  patron=self.ns['Patron']
  self.ns.update(PatronAvailable=lambda *args:True)
  self.ns['MMEExtensionsNative'].SelectPatron=lambda *a:calls.append(a) or len(calls)>1
  exec(translate('ClaimCustomer','ticket,session,chosen,source,milk,roles,allowMaids',SOURCE),self.ns)
  claim=lambda t,a:self.ns['ClaimCustomer'](t,1,a,maid,None,[],False)
  self.assertFalse(claim(12,None))
  self.assertFalse(claim(11,patron))
  self.assertFalse(claim(12,patron))
  replacement=Actor()
  self.assertTrue(claim(12,replacement))
  self.assertEqual([(12,maid,patron,1),(12,maid,replacement,1)],calls)
 def test_queued_cancellation_cleans_before_preparation(self):
  self.ns['CancelRequested']=True
  self.ns['OnUpdate']()
  self.assertEqual([('finish',False,'cancelled by caller')],self.result)
 def test_return_to_furniture_cancels_before_any_offer_pose(self):
  self.ns['Maid'].sit=3
  exec(translate('BeginOffer','',SOURCE.replace('Scene travel','Actor travel').replace('Scene clickedReply','Actor clickedReply')),self.ns)
  self.ns['BeginOffer']()
  self.assertEqual([('finish',False,'actor returned to furniture before offer')],self.result)
 def test_return_to_furniture_queues_retry_without_starting_offer(self):
  self.ns['Patron'].sit=3
  def queue(stand,reason):
   self.result.append(('retry',stand,reason))
   self.ns.update(Phase='retrying',Deadline=self.now+10)
   return True
  self.ns['QueueApproachRetry']=queue
  exec(translate('BeginOffer','',SOURCE.replace('Scene travel','Actor travel').replace('Scene clickedReply','Actor clickedReply')),self.ns)
  self.ns['BeginOffer']()
  self.assertEqual([('retry',True,'actor returned to furniture')],self.result)
 def test_obstructed_arrival_waits_and_checks_sight_again(self):
  maid,patron=self.ns['Maid'],self.ns['Patron']
  maid.GetDistance=lambda other:150
  maid.HasLOS=patron.HasLOS=lambda other:False
  self.ns.update(Phase='approaching',BeginOffer=lambda:self.ns.update(Phase='ready_offer'))
  self.ns['OnUpdate']()
  self.assertEqual('approaching',self.ns['Phase'])
  patron.HasLOS=lambda other:True
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual('ready_offer',self.ns['Phase'])
 def test_approach_does_not_take_over_other_scenes(self):
  maid=self.ns['Maid']
  maid.GetDistance=lambda other:225
  maid.GetCurrentScene=lambda:'tavern scene'
  self.ns.update(Phase='approaching',GetTravelScene=lambda:'patron scene')
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual([('finish',False,'approach destination unavailable')],self.result)
 def test_approach_cannot_teleport_between_cells(self):
  maid=self.ns['Maid']
  maid.GetDistance=lambda other:225
  maid.GetParentCell=lambda:2
  self.ns['Phase']='approaching'
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual([('finish',False,'approach destination unavailable')],self.result)
 def test_approach_timeout_preserves_player_and_requires_owned_destination(self):
  self.ns['Phase']='approaching'
  maid=self.ns['Maid']
  maid.GetDistance=lambda other:240
  self.ns['Game']=NS(GetPlayer=lambda:maid)
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual([('finish',False,'approach destination unavailable')],self.result)
 def test_approach_cannot_expire_between_two_clock_reads(self):
  self.ns['Maid'].GetDistance=lambda other:260
  self.ns.update(Phase='approaching',Deadline=5.0)
  times=iter([4.99,5.01])
  self.ns['Utility'].GetCurrentRealTime=lambda:next(times)
  self.ns['OnUpdate']()
  self.assertEqual('approaching',self.ns['Phase'])
  self.assertEqual('tick',self.result[-1][0])
  self.assertAlmostEqual(0.01,self.result[-1][1])
 def test_arrival_during_safety_checks_skips_teleport(self):
  maid=self.ns['Maid']
  distances=iter([240,119])
  maid.GetDistance=lambda other:next(distances)
  maid.HasLOS=lambda other:True
  self.ns.update(Phase='approaching',Game=NS(GetPlayer=lambda:None),MMEAnimationSafety=NS(Owns=lambda a,o:True),
   BeginOffer=lambda:self.ns.update(Phase='ready_offer'))
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual('ready_offer',self.ns['Phase'])
  self.assertIn(('tick',0.25),self.result)
 def test_timed_out_npc_moves_once_to_owned_partner(self):
  import math
  maid=self.ns['Maid']
  patron=self.ns['Patron']
  maid.GetDistance=lambda other:240
  maid.GetParentCell=patron.GetParentCell=lambda:'inn'
  patron.GetAngleZ=lambda:0
  maid.MoveTo=lambda *args:self.result.append(('move',args))
  self.ns.update(Phase='approaching',Game=NS(GetPlayer=lambda:None),MMEAnimationSafety=NS(Owns=lambda a,o:True),
   Math=NS(Sin=math.sin,Cos=math.cos,LogicalAnd=int.__and__),DialoguePairInRange=lambda a,b:True,
   Trace=lambda text:None,BeginOffer=lambda:self.ns.update(Phase='ready_offer',Deadline=15))
  self.now=10
  self.ns['OnUpdate']()
  self.assertEqual([('move',(patron,0.0,70.0,0.0,False))],[r for r in self.result if r[0]=='move'])
 def test_clicked_listener_only_held_after_standing_reservation(self):
  clicked=SOURCE.split('Scene closing = GetReplyScene()',1)[1].split('closing.Start()',1)[0]
  self.assertIn('PatronPreparation == 2147483647 && Patron.GetSitState() == 0 && MMEAnimationSafety.Owns(Patron, Owner)',clicked)
  self.assertIn('HoldStandingPatron()',clicked)
  release=SOURCE.split('Function ReleasePose()',1)[1].split('EndFunction',1)[0]
  self.assertIn('MMEMinorAnimations.ReleaseMovement(Patron, Owner)',release)
 def test_holds_are_not_applied_until_preparation_ready(self):
  request=SOURCE.split('Function RequestInternal(',1)[1].split('Function BeginApproach()',1)[0]
  self.assertNotIn('SetDontMove(',request);self.assertNotIn('ApproachScene.Start()',request)
  handoff=SOURCE.split('    If handoff\n',1)[1].split('EndFunction',1)[0]
  self.assertLess(handoff.index('ReleasePlayerMovement()'),handoff.index('Phase = "starting"'))
  self.assertLess(handoff.index('Phase = "starting"'),handoff.index('feed.RequestBreastfeeding('))
  self.assertIn('ReleasePlayerMovement()\n    If MaidAlias',SOURCE)
 def test_nearby_visible_pair_skips_the_travel_scene(self):
  self.check_close_range_route(148,True,True)
 def test_farther_or_obstructed_pairs_keep_the_travel_scene(self):
  self.check_close_range_route(200,True,True)
  self.check_close_range_route(201,True,False)
  self.check_close_range_route(148,False,False)
 def test_player_movement_release_is_owned_and_only_changes_movement(self):
  calls=[]
  ns=dict(PlayerMovementHeld=False,Game=NS(EnablePlayerControls=lambda *flags:calls.append(flags),
   IsMovementControlsEnabled=lambda:True),Trace=lambda msg:None,Alarm=lambda msg:self.fail(msg))
  code=translate('ReleasePlayerMovement','',SOURCE)
  code=code.replace('def ReleasePlayerMovement():','def ReleasePlayerMovement():\n    global PlayerMovementHeld')
  exec(code,ns)
  ns['ReleasePlayerMovement']()
  self.assertEqual([],calls)
  ns['PlayerMovementHeld']=True
  ns['ReleasePlayerMovement']()
  ns['ReleasePlayerMovement']()
  self.assertEqual([(True,False,False,False,False,False,False,False)],calls)
 def test_patron_moves_for_player_and_maid_moves_for_customer(self):
  self.check_close_range_route(310,False,False,player=True)
  self.check_close_range_route(310,False,False)
 def check_close_range_route(self,distance,visible,skip,player=False):
  calls=[]
  runners=[]
  maid=NS(GetParentCell=lambda:1,GetDistance=lambda a:distance,HasLOS=lambda a:visible,GetCurrentScene=lambda:None,IsInDialogueWithPlayer=lambda:False)
  patron=NS(GetParentCell=lambda:1,HasLOS=lambda a:visible,GetCurrentScene=lambda:None,IsInDialogueWithPlayer=lambda:False,SetDontMove=lambda hold:None,EvaluatePackage=lambda:None)
  ns=dict(MMEExtensionsNative=NS(PatronTravelFacts=travel),StartTravelTiming=lambda actor,package:runners.append(actor),Maid=maid,Patron=patron,Owner='test',NPCTravel=None,PlayerTravel=None,RequestedAt=0,PlayerSource=player,PlayerReceives=False,DirectDialogue=False,
   Game=NS(GetFormFromFile=lambda *a:'run'),MMEActorPreparation=NS(ReleaseFrameworkHold=lambda *a:True,BeginPatronTravel=lambda *a:calls.append("run") or True),MMEAnimationSafety=NS(Owns=lambda *a:True),
   StorageUtil=NS(SetStringValue=lambda *a:None),Utility=NS(GetCurrentRealTime=lambda:0),Trace=lambda *a:None,
   BeginOffer=lambda:calls.append('offer'),ApproachGate=NS(SetValue=lambda x:None),ApproachScene=NS(Start=lambda:calls.append('travel')))
  exec(translate('HoldStandingPatron','',SOURCE),ns)
  exec(translate('BeginApproach','',SOURCE.replace(' as Package','').replace('Package route =','route =')),ns)
  ns['BeginApproach']()
  self.assertEqual(['offer' if skip else 'run' if player else 'travel'],calls)
  self.assertEqual([] if skip else [patron if player else maid],runners)
if __name__=='__main__':unittest.main()
