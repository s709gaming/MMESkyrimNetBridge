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
class PatronShows(unittest.TestCase):
 def test_paid_show_route_and_refusal_for_both_performers(self):
  options=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronOptions.psc').read_text()
  for player in (False,True):
   for chance,roll,installed,cast,expected in (
     (0,1,True,True,['ordinary']), (100,1,False,True,['ordinary']),
     (50,51,True,True,['ordinary']), (50,50,True,False,['spray','ordinary']),
     (100,100,True,True,['spray']), (100,1,True,False,['spray'])):
    with self.subTest(player=player,chance=chance,roll=roll,installed=installed,cast=cast):
     actions=[]
     controls=[]
     ns=dict(Maid='maid',Patron='customer',Current=3,Owner='patron',Settings='settings',
      PlayerSource=player,PlayerMovementHeld=False,ShowFightingHeld=False,
      CancelRequested=False,Epoch=1,Enabled=lambda:True,
      MMEExtensionsNative=NS(GetMovementSlapSession=lambda:1),
      JsonUtil=NS(GetIntValue=lambda *_:chance),Utility=NS(RandomInt=lambda *_:roll),
      Game=NS(GetModByName=lambda _:1 if installed else 255,IsFightingControlsEnabled=lambda:True,
              IsMovementControlsEnabled=lambda:True, DisablePlayerControls=lambda *flags:controls.append(flags)),
      MMEActorPreparation=NS(Handoff=lambda *_:actions.append('handoff')),
      BeginSelfShow=lambda:actions.append('ordinary') or True)
     exec(translate('SelectSplash','available,chance,roll',options),ns)
     ns['MMEPatronOptions']=NS(CanShow=lambda _:True,SelectSplash=ns['SelectSplash'],
        StartSplash=lambda *_:actions.append('spray') or cast)
     exec(translate('BeginShow','',SOURCE).replace('def BeginShow():','def BeginShow():\n    global PlayerMovementHeld,ShowFightingHeld'),ns)
     self.assertEqual(ns['BeginShow'](),cast or 'ordinary' in expected)
     self.assertEqual(actions,['handoff']+expected)
     hold = player and 'spray' in expected
     self.assertEqual(controls,[(True,True,False,False,False,False,False,False)] if hold else [])
     self.assertEqual((ns['PlayerMovementHeld'],ns['ShowFightingHeld']),(hold,hold))
     if hold:
      for movement,combat in ((False,True),(True,False)):
       ns.update(PlayerMovementHeld=False,ShowFightingHeld=False)
       ns['Game'].IsMovementControlsEnabled=lambda:movement
       ns['Game'].IsFightingControlsEnabled=lambda:combat
       actions.clear()
       controls.clear()
       self.assertFalse(ns['BeginShow']())
       self.assertEqual(actions,['handoff'])
       self.assertEqual(controls,[])
       self.assertFalse(ns['PlayerMovementHeld'] or ns['ShowFightingHeld'])
 def test_incomplete_spray_never_starts_a_second_show(self):
  for state in (-1,-2,0,1):
   ns=dict(Splash=True,Maid='maid',Patron='customer',Current=3,MMEPatronOptions=NS(SplashState=lambda *_:state))
   exec(translate('ShowState','',SOURCE.replace('GlobalVariable line','line').replace(' as GlobalVariable','')),ns)
   self.assertEqual(ns['ShowState'](),{-1:'aborted',-2:'aborted',0:'starting',1:'started'}[state])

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
 def test_elsie_forms_reused_until_load_and_never_cached_across_load(self):
  session=[1]
  calls=[]
  def resolve():
   calls.append(session[0])
   return [session[0]]
  env=dict(ElsieSession=0,ElsieExclusions=None,ResolveElsieExclusions=resolve,
           MMEExtensionsNative=NS(GetMovementSlapSession=lambda:session[0]))
  code=translate('GetElsiePatronExclusions','',SOURCE.replace('Form[] exclusions =','Actor[] exclusions ='))
  exec(code.replace('():\n','():\n    global ElsieSession, ElsieExclusions\n',1),env)
  read=env['GetElsiePatronExclusions']
  self.assertEqual([1],read())
  self.assertEqual([1],read())
  session[0]=2
  self.assertEqual([2],read())
  self.assertEqual([1,2],calls)
  def interrupted():
   session[0]=4
   return [3]
  session[0]=3
  env['ResolveElsieExclusions']=interrupted
  read()
  self.assertEqual(2,env['ElsieSession'])
  env['ResolveElsieExclusions']=resolve
  self.assertEqual([4],read())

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

class PatronInvitation(unittest.TestCase):
 def setUp(self):
  self.calls=[];self.settings={'playerPatrons':1};self.roll=50
  self.menu=False;self.town=True;self.talking=False;self.now=0
  self.player=Actor();self.customer=Actor();self.listener=self.customer
  self.customer.IsInDialogueWithPlayer=lambda:self.talking
  self.player.GetDistance=lambda _:100
  for check in ('IsInCombat','IsSneaking','IsWeaponDrawn','IsOnMount','IsSwimming'):
   setattr(self.player,check,lambda:False)
  def finish(ok,reason):
   self.calls.append(('finish',ok,reason))
   self.ns['Phase']='cancelled'
  self.ns=dict(Maid=self.player,Patron=self.customer,Phase='idle',VisitorOffer=True,ServiceKind='show',InvitationLimit=1500,
   Epoch=1,Current=7,Settings='settings',CancelRequested=False,RequestBusy=False,Cleaning=False,PairTicket=0,
   Enabled=lambda:True,SlotNumber=lambda:0,Safe=lambda who:True,Finish=finish,
   UI=NS(IsMenuOpen=lambda menu:self.menu),
   Utility=NS(GetCurrentRealTime=lambda:self.now,IsInMenuMode=lambda:False,RandomInt=lambda low,high:self.roll),
   Game=NS(GetPlayer=lambda:self.player,GetDialogueTarget=lambda:self.listener,
           IsMovementControlsEnabled=lambda:True,IsFightingControlsEnabled=lambda:True),
   JsonUtil=NS(GetIntValue=lambda path,key,default:self.settings.get(key,default)),
   MMEExtensionsNative=NS(GetMovementSlapSession=lambda:1,MilkLeakTime=lambda:self.now,PatronPairFacts=lambda *_:1,PatronVisitorFacts=lambda visitor,radius:1 if self.player.GetDistance(visitor)<=radius else 4,PatronTown=lambda who:self.town,FollowerFacts=lambda *_:0),
   MMEExtensionsAPI=NS(IsMilkMaid=lambda who:getattr(who,'maid',False)),
   StorageUtil=NS(GetIntValue=lambda who,key:getattr(who,'slot',0)),
   MMEFollowerCompatibility=NS(Owner=lambda who,facts:getattr(who,'owner','mme')),
   ActorUtil=NS(RemovePackageOverride=lambda *args:self.calls.append(('detach',*args))),
   RegisterPairVoices=lambda *args:None,MaidAlias=NS(ForceRefTo=lambda who:self.assertIs(who,self.player)),
   PatronAlias=NS(ForceRefTo=lambda who:self.assertIs(who,self.customer)),
   ScheduleEncounterUpdate=lambda:None,ClickReleaseBlock=lambda *_:'',
   BeginReplyWait=lambda *args:('wait',*args) in self.calls or self.calls.append(('wait',*args)),
   EndReplyWait=lambda:self.calls.append(('handoff',)),
   PreparePair=lambda *args:self.calls.append(('pair',*args)) or True,
   Request=lambda *args:self.calls.append(('request',*args)) or 7)
  scripts=Path(__file__).resolve().parents[1]/'Source/Scripts'
  visitor=(scripts/'MMEPatronInvitation.psc').read_text()
  helper=self.ns.copy()
  helper['MMEAlertsController']=NS(IsExtensionsEnabled=lambda:self.settings.get("enableMMEExtensions",1))
  for name,args in [('CheckedRange','units'),('ApproachRange',''),('Enabled',''),('SafePlayer','player'),('Available','player'),('Visitor','who')]:
   exec(translate(name,args,visitor),helper)
  self.ns['MMEPatronInvitation']=NS(**{key:helper[key] for key in ('ApproachRange','Enabled','Available','Visitor')},
    Prepare=lambda who:self.calls.append(('greet',who)) or 'package',
    Release=lambda *args:self.calls.append(('release',*args)))
  for name,args,fields in [
    ('Busy','',''),('CanQueueDialogue','',''),('TryVisitor','',''),
    ('BeginInvitation','customer','Patron, DirectDialogue, Phase, Decision, ActiveTurn, FeedRequest, Deadline, Greet, InvitationLimit'),
    ('PlayerChoice','speaker,choice','Decision, Deadline'),
    ('CheckInvitation','','Greet, ExpectedTurn, LastLineAt, Phase')]:
   code=translate(name,args,SOURCE)
   if fields:code=code.replace('):\n','):\n    global '+fields+'\n',1)
   exec(code,self.ns)
 def load_clock(self):
  alias=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronEncounterPlayerAlias.psc').read_text()
  alias=alias.replace('Event On','Function On').replace('EndEvent','EndFunction')
  alias=alias.replace('MMEPatronEncounterController service =','Actor service =').replace(' as MMEPatronEncounterController','')
  self.ns.update(UnregisterForUpdate=lambda:self.calls.append('reset'),RegisterForSingleUpdate=self.calls.append,
                 buyer=None,searching=False,CheckBottles=lambda entering:False,
                 wake=0,nextRoll=0,RegisterForModEvent=lambda *_:None,Visit=lambda room:self.calls.append('shop check'),
                 GetOwningQuest=lambda:NS(SlotNumber=lambda:0,Recover=lambda:None,TryVisitor=self.ns['TryVisitor']))
  for name in ('Schedule','OnUpdate','Listen','OnPlayerLoadGame'):
   code=translate(name,'',alias).replace('):\n','):\n    global wake, searching, nextRoll\n',1)
   exec(code,self.ns)
 def test_clock_replaces_one_real_time_timer_and_never_backfills(self):
  self.load_clock()
  self.ns['OnUpdate']()
  self.assertEqual(['reset',300,('request',self.player,None,6)],self.calls)
  self.calls.clear()
  self.ns['CheckBottles']=lambda entering:True
  self.ns['OnUpdate']()
  self.assertEqual(['reset',300],self.calls)
  self.ns['CheckBottles']=lambda entering:False
  for minutes,seconds in [(1,60),(15,900),(0,300),(16,300)]:
   self.calls.clear();self.settings['playerPatronMinutes']=minutes
   self.ns['Schedule']()
   self.assertEqual(['reset',seconds],self.calls)
  for master in ('enableMMEExtensions','enablePatronEncounters','playerPatrons'):
   self.calls.clear();self.settings[master]=0
   self.ns['Schedule']();self.ns['OnUpdate']()
   self.assertEqual(['reset'],self.calls)
   self.settings[master]=1
  self.calls.clear();self.settings.clear()
  self.ns['Schedule']();self.ns['OnUpdate']()
  self.assertEqual(['reset',300,'reset',300,('request',self.player,None,6)],self.calls)
 def test_saved_off_suppresses_entry_and_timed_offers_after_load(self):
  self.load_clock()
  self.settings.clear()
  self.ns['CheckBottles']=lambda entering:self.calls.append('buyer check') or False
  for value in (None,0,1):
   self.calls.clear()
   if value is not None:self.settings['playerPatrons']=value
   self.ns['OnPlayerLoadGame']()
   self.ns['OnUpdate']()
   self.assertEqual(['reset'] if value==0 else ['reset',300,'shop check','reset',300,'buyer check',('request',self.player,None,6)],self.calls)
 def test_automatic_walk_uses_bottle_cancellation_interval(self):
  self.ns.update(Phase='inviting',LastLineAt=-1,RegisterForSingleUpdate=self.calls.append)
  exec(translate('ScheduleEncounterUpdate','',SOURCE),self.ns)
  for visitor,choice in ((True,-1),(False,-1),(True,0),(True,1)):
   self.ns.update(VisitorOffer=visitor,Decision=choice)
   self.ns['ScheduleEncounterUpdate']()
  self.assertEqual([0.4,1,1,0.25],self.calls)
 def test_draw_or_sneak_cancels_only_an_automatic_walk(self):
  for action in ('IsWeaponDrawn','IsSneaking'):
   with self.subTest(action=action):
    self.calls.clear()
    self.ns.update(Phase='idle',VisitorOffer=True)
    self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
    self.ns['Game'].IsMovementControlsEnabled=lambda:False
    self.ns['CheckInvitation']()
    self.assertEqual('inviting',self.ns['Phase'])
    setattr(self.player,action,lambda:True)
    self.menu=True
    self.ns['CheckInvitation']()
    self.menu=False;self.talking=True
    self.ns['CheckInvitation']()
    self.assertEqual('inviting',self.ns['Phase'])
    self.talking=False
    self.ns['CheckInvitation']()
    self.assertEqual('cancelled',self.ns['Phase'])
    self.assertFalse(any(event[0]=='pair' for event in self.calls))
    self.ns['Game'].IsMovementControlsEnabled=lambda:True
    self.assertEqual(0,self.ns['TryVisitor']())
    self.ns.update(Phase='idle',VisitorOffer=False)
    self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
    self.ns['CheckInvitation']()
    self.assertEqual('inviting',self.ns['Phase'])
    setattr(self.player,action,lambda:False)
 def test_range_zero_suspends_timer_and_long_range_visitors_have_time_to_reach_player(self):
  limit=self.ns['MMEPatronInvitation'].ApproachRange
  self.assertEqual(2000,limit())
  self.settings['playerPatronRange']=0
  self.assertFalse(self.ns['MMEPatronInvitation'].Enabled())
  self.assertEqual(0,self.ns['TryVisitor']())
  self.settings['playerPatronRange']=5000
  self.player.GetDistance=lambda _:4900
  self.ns['MMEExtensionsNative'].PatronPairFacts=lambda *_:4
  self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
  self.assertGreater(self.ns['Deadline'],25)
  self.ns['CheckInvitation']()
  self.assertEqual('inviting',self.ns['Phase'])
  self.player.GetDistance=lambda _:5001
  self.ns['CheckInvitation']()
  self.assertEqual('cancelled',self.ns['Phase'])
 def test_visitor_roll_town_and_player_gates(self):
  visit=self.ns['TryVisitor']
  self.roll=51
  self.assertEqual(0,visit())
  self.roll=50;self.town=False
  self.assertEqual(0,visit())
  self.settings['playerPatronTowns']=0
  self.menu=True
  self.assertEqual(0,visit())
  self.menu=False;self.player.IsInCombat=lambda:True
  self.assertEqual(0,visit())
  self.player.IsInCombat=lambda:False
  self.ns['Phase']='inviting'
  self.assertEqual(0,visit())
  self.ns.update(Phase='idle',SlotNumber=lambda:1)
  self.assertEqual(0,visit())
  self.ns['SlotNumber']=lambda:0
  self.assertEqual(7,visit())
  self.assertEqual([('request',self.player,None,6)],self.calls)
 def test_visitor_search_skips_maids_and_followers_then_rechecks_before_greeting(self):
  maid,follower,other=Actor(),Actor(),Actor()
  maid.maid=True;follower.slot=1;other.owner='nff'
  def candidates(player,excluded,faction,prefer_named,limit):
   self.assertEqual(5000,limit)
   self.assertEqual((self.player,None,'maid faction',self.roll<=75),(player,excluded,faction,prefer_named))
   return [maid,follower,other,self.customer]
  self.ns['MMEExtensionsNative'].PlayerPatronsInRange=candidates
  self.ns.update(PreferredSex=-1,SearchResult=lambda chosen,*_:chosen,
                 CandidateInSearchForOffer=lambda *args:not args[-2] and args[-1]==5000,
                 MMEPatronService=NS(AllowMaidCustomers=lambda:True))
  source=SOURCE.replace('Faction excludedMaids','Actor excludedMaids').replace('    Actor chosen\n','    Actor chosen = None\n')
  exec(translate('BestPatron','nearby,source,excluded,milk,elsieRoles,allowMaids,lookupAt,visitor=False,limit=1500',source),self.ns)
  exec(translate('SearchPatrons','source,excluded,milk,elsieRoles,visitor=False,limit=1500',source.replace('Actor[] nearby','Actor nearby = None')),self.ns)
  for self.roll in (75,76):
   result=self.ns['SearchPatrons'](self.player,None,NS(MilkMaidFaction='maid faction'),[],True,5000)
   self.assertIs(self.customer,result)
  self.customer.maid=True
  self.assertEqual(0,self.ns['BeginInvitation'](self.customer))
  self.assertEqual([('finish',False,'player unavailable before greeting')],self.calls)
 def test_package_requires_both_prompts_then_resets_them_on_release(self):
  script=(Path(__file__).resolve().parents[1]/'Source/Scripts/MMEPatronInvitation.psc').read_text()
  script=re.sub(r' (?:as )?(?:Package|GlobalVariable) ', ' ',script)
  script=script.replace(' as Package','').replace(' as GlobalVariable','')
  variants={};forms={0xE00:'package'}
  def variant(key):
   return NS(SetValueInt=lambda value:variants.update({key:value}))
  def attach(who,package,priority,flags):
   self.assertEqual({0xE01:2,0xE02:5},variants)
   self.calls.append(('attach',who,package))
  rolls=iter([2,5])
  self.ns['Game'].GetFormFromFile=lambda key,plugin:forms.get(key)
  self.ns['ActorUtil'].AddPackageOverride=attach
  self.ns['Utility'].RandomInt=lambda low,high:next(rolls)
  self.customer.EvaluatePackage=lambda:None
  for name,args in [('Prepare','customer'),('Release','customer,greet')]:
   exec(translate(name,args,script),self.ns)
  forms[0xE01]=variant(0xE01)
  self.assertIsNone(self.ns['Prepare'](self.customer))
  self.assertEqual(({},[]),(variants,self.calls))
  forms[0xE02]=variant(0xE02)
  package=self.ns['Prepare'](self.customer)
  self.ns['Release'](self.customer,package)
  self.assertEqual({0xE01:0,0xE02:0},variants)
  self.assertEqual([('attach',self.customer,'package'),('detach',self.customer,'package')],self.calls)
 def test_decision_requires_current_session_patron_and_only_detaches_once(self):
  choose=self.ns['PlayerChoice']
  self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
  choose(Actor(),1);choose(None,1);choose(self.customer,-2);choose(self.customer,3)
  self.ns['Epoch']=0;choose(self.customer,1)
  self.ns.update(Epoch=1,Phase='idle');choose(self.customer,1)
  self.assertEqual(-1,self.ns['Decision'])
  self.ns['Phase']='inviting';choose(self.customer,0)
  self.now=10;choose(self.customer,0)
  self.assertEqual(45,self.ns['Deadline'])
  choose(self.customer,2);choose(self.customer,1);choose(self.customer,0)
  self.assertEqual(2,self.ns['Decision'])
  self.assertEqual([('greet',self.customer),('wait',self.customer,1),('detach',self.customer,'package')],self.calls)
 def test_accept_waits_for_menu_and_speaker_release_then_prepares_once(self):
  self.settings.clear();self.ns['VisitorOffer']=False
  self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
  self.menu=True;self.talking=True
  for decision in (0,1,2):
   self.ns['PlayerChoice'](self.customer,decision)
   self.ns['CheckInvitation']()
  self.listener=None;self.talking=False
  self.ns['CheckInvitation']()
  self.menu=False;self.talking=True
  self.ns['CheckInvitation']()
  self.assertEqual('inviting',self.ns['Phase'])
  self.assertEqual([('greet',self.customer),('wait',self.customer,1),('detach',self.customer,'package')],self.calls)
  self.talking=False
  self.ns['CheckInvitation']()
  self.assertEqual([('pair',self.customer,True),('handoff',),('release',self.customer,'package')],self.calls[3:])
  self.assertEqual(('clicked_closing',3,None),(self.ns['Phase'],self.ns['ExpectedTurn'],self.ns['Greet']))
 def test_decline_walkaway_timeout_or_interruption_never_prepare_a_pair(self):
  for decision,reason in [(2,'offer declined'),(0,'offer declined'),(-1,'greeting expired'),
                          (1,'another conversation started'),(1,'invitation interrupted'),(1,'pair changed after acceptance')]:
   with self.subTest(reason=reason,choice=decision):
    self.calls.clear();self.now=0
    self.ns.update(CancelRequested=False,Phase='idle',Greet=None)
    self.assertEqual(7,self.ns['BeginInvitation'](self.customer))
    self.ns['PlayerChoice'](self.customer,decision)
    if decision==-1:self.now=50
    self.menu=reason=='another conversation started'
    self.listener=Actor()
    self.ns['CancelRequested']=reason=='invitation interrupted'
    self.ns['ClickReleaseBlock']=lambda *_:'busy' if reason=='pair changed after acceptance' else ''
    self.ns['CheckInvitation']()
    self.assertEqual(('finish',False,reason),self.calls[-1])
    self.assertFalse(any(event[0]=='pair' for event in self.calls))
    self.menu=False

class PatronPreparation(unittest.TestCase):
 def setUp(self):
  self.result=[];self.ready=[0,0];self.reason=['',''];self.now=0
  maid,patron=Actor(),Actor()
  def index(a):return 0 if a is maid else 1
  def finish(success,reason):self.result.append(('finish',success,reason));self.ns['Phase']='cancelled'
  def approach():self.result.append(('approach',));self.ns['Phase']='approaching';self.ns['Deadline']=35
  self.ns=dict(WorkVisit=False,WorkWave=0,ServiceKind='feed',Observing=False,TraceBlockedPair=lambda feed:None,StillEligible=lambda:True,CompleteService=lambda:None,UpdatingEncounter=False,LastLineAt=-1,AutoEpisode=0,AutoEpoch=0,AutoFeedingObserved=False,ObserveStanding=lambda:None,TravelRunner=None,SampleTravel=lambda *args:None,EndTravelTiming=lambda reason:None,Phase='preparing',Maid=maid,Patron=patron,Owner='test',Epoch=1,Deadline=10,MaidPreparation=1,PatronPreparation=2,
   PatronFirst=False,Decision=-1,PlayerSource=False,PlayerReceives=False,DirectDialogue=False,Busy=lambda:self.ns['Phase']!='cancelled',Enabled=lambda:True,Safe=lambda a:True,CancelRequested=False,
   MMEExtensionsNative=NS(GetMovementSlapSession=lambda:1,MilkLeakTime=lambda:self.now),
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
  source=SOURCE.replace('Trace("completion confirmed before cancellation")','RecordLateCancel()').replace('Scene sourceScene','Actor sourceScene').replace('Scene customerScene','Actor customerScene').replace('Scene maidScene','Actor maidScene').replace('Scene patronScene','Actor patronScene').replace('Event OnUpdate()','Function OnUpdate()').replace('EndEvent','EndFunction').replace('MMEDebug feed','Actor feed').replace('Scene travel','Actor travel').replace('Scene reply','Actor reply').replace('Package hold','Actor hold').replace('If Phase == "settling_offer"'+chr(10)+'                Trace("timing | standing hold confirmed | seconds=" + (MMEExtensionsNative.MilkLeakTime() - (Deadline - 5.0)))'+chr(10)+'            EndIf'+chr(10)+'            If PlayerSource','If PlayerSource')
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
  exec(translate('SearchPatrons','source,excluded,milk,elsieRoles,visitor=False,limit=1500',code.replace('Actor[] nearby','Actor nearby = None')),self.ns)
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
  def check(who,other,distance,milk,exclusions,allow,limit):
   self.assertEqual(1500,limit)
   self.assertIs(exclusions,roles)
   checked.append(who)
   return True
  self.ns.update(Game=NS(GetPlayer=lambda:None),CandidateInSearchForOffer=check,SearchResult=lambda chosen,*args:chosen,MMEPatronService=NS(AllowMaidCustomers=lambda:False))
  self.ns['MMEExtensionsNative'].GetPatronCandidates=lambda maid,excluded,excludedMaids:nearby
  code=SOURCE.replace('Faction excludedMaids', 'Actor excludedMaids').replace('    Actor chosen\n','    Actor chosen = None\n')
  self.ns.update(PreferredSex=-1,StrictSex=False)
  exec(translate('BestPatron','nearby,source,excluded,milk,elsieRoles,allowMaids,lookupAt,visitor=False,limit=1500',code),self.ns)
  exec(translate('SearchPatrons','source,excluded,milk,elsieRoles,visitor=False,limit=1500',code.replace('Actor[] nearby','Actor nearby = None')),self.ns)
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
  exec(translate('PatronAvailable','target,source,distance,milk,elsieRoles,allowInvitedMaid,limit=1500',SOURCE),self.ns)
  available=lambda d:self.ns['PatronAvailable'](target,Actor(),d,None,[],False)
  self.assertTrue(available(100))
  self.assertFalse(available(1501))
  player=Actor()
  self.ns['Game']=NS(GetPlayer=lambda:player)
  self.ns['Safe']=lambda who:distance <= 2000
  self.ns['MMEExtensionsNative'].PatronVisitorFacts=lambda visitor,radius:1 if distance<=radius else 4
  for distance,limit,expected in [(0,0,False),(200,200,True),(201,200,False),(2000,2000,True),(2001,2200,True),(5000,5000,True),(5001,5000,False)]:
   self.assertEqual(expected,self.ns['PatronAvailable'](target,player,distance,None,[],False,limit))
  distance=4000
  for facts in (0,1,2,4,9,17,33,65,129):
   self.ns['MMEExtensionsNative'].PatronVisitorFacts=lambda visitor,radius:facts
   self.assertEqual(facts in (1,33),self.ns['PatronAvailable'](target,player,distance,None,[],False,5000))
   self.assertFalse(self.ns['PatronAvailable'](target,Actor(),distance,None,[],False,5000))
  distance=100
  taken.add(target)
  self.assertFalse(available(100))
 def test_only_visitor_checks_extend_native_player_radius(self):
  root=Path(__file__).resolve().parents[1]
  native=(root/'src/PatronEncounters.cpp').read_text()
  self.assertIn('float radius = 2000.f',native)
  self.assertIn('float secondRadius = 2000.f',native)
  self.assertIn('SqrLength() <= radius * radius',native)
  self.assertIn('!available(second, player, false, secondRadius)',native)
  self.assertIn('pairFacts(RE::PlayerCharacter::GetSingleton(), visitor, false, static_cast<float>(radius))',native)
  self.assertIn('!visitor || radius <= 0 || radius > 5000',native)
  self.assertIn('pairFacts(first, second, false)',native)
  self.assertIn('!available(actor, player) || actor == player',native)
  self.assertIn('RegisterFunction("PatronVisitorFacts", "MMEExtensionsNative", VisitorFacts)',native)
  self.assertIn('Int Function PatronVisitorFacts(Actor visitor, Int radius) Global Native',(root/'Source/Scripts/MMEExtensionsNative.psc').read_text())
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
  self.assertIn('invitedMaidAllowed = mode != 6 && MMEPatronService.AllowMaidCustomers()', SOURCE)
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
  calls.clear()
  flags["owner"]=""
  ns.update(ClickListener=None,Patron=who,Phase='inviting',Cleaning=False,Decision=-1)
  begin(who,1)
  self.assertEqual(calls,[])
  ns['Decision']=0
  begin(who,1)
  self.assertEqual(calls,['queue'])
  ns['Decision']=1
  begin(who,1)
  self.assertEqual(calls,['queue'])
  end()
  self.assertEqual(calls,['queue','remove','resume'])
  self.assertIn('If WaitingListener\n        EndReplyWait()',SOURCE.split('Function Finish(',1)[1].split('EndFunction',1)[0])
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
 def test_paused_final_line_keeps_its_active_time_budget(self):
  self.ns.update(Phase='aftermath',AfterScene=NS(IsPlaying=lambda:True),
                 ExpectedTurn=4,ActiveTurn=4,Deadline=40)
  self.now=75
  native=self.ns['MMEExtensionsNative']
  native.MilkLeakTime=lambda:12
  self.ns['OnUpdate']()
  self.assertEqual('aftermath',self.ns['Phase'])
  self.assertFalse(any(entry[0] in ('finish','alarm') for entry in self.result))
  native.MilkLeakTime=lambda:41
  self.ns['OnUpdate']()
  self.assertIn(('finish',False,'phase timeout'),self.result)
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
  exec(translate('ClaimCustomer','ticket,session,chosen,source,milk,roles,allowMaids,limit=1500',SOURCE),self.ns)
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
  self.ns['MMEExtensionsNative'].MilkLeakTime=lambda:next(times)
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
  ns=dict(PlayerMovementHeld=False,ShowFightingHeld=False,Game=NS(EnablePlayerControls=lambda *flags:calls.append(flags),
   IsMovementControlsEnabled=lambda:True),Trace=lambda msg:None,Alarm=lambda msg:self.fail(msg))
  code=translate('ReleasePlayerMovement','',SOURCE)
  code=code.replace('def ReleasePlayerMovement():','def ReleasePlayerMovement():\n    global PlayerMovementHeld,ShowFightingHeld')
  exec(code,ns)
  ns['ReleasePlayerMovement']()
  self.assertEqual([],calls)
  ns['PlayerMovementHeld']=True
  ns['ReleasePlayerMovement']()
  ns['ReleasePlayerMovement']()
  self.assertEqual([(True,False,False,False,False,False,False,False)],calls)
  calls.clear()
  ns.update(PlayerMovementHeld=True,ShowFightingHeld=True)
  ns['ReleasePlayerMovement']()
  ns['ReleasePlayerMovement']()
  self.assertEqual([(False,True,False,False,False,False,False,False),(True,False,False,False,False,False,False,False)],calls)
 def test_patron_moves_for_player_and_maid_moves_for_customer(self):
  self.check_close_range_route(310,False,False,player=True)
  self.check_close_range_route(310,False,False)
 def test_patron_first_reverses_the_runner_and_both_scene_bindings_in_each_slot(self):
  for slot in range(4):
   self.check_close_range_route(310,False,False,reverse=True,slot=slot)
   self.check_close_range_route(160,True,True,reverse=True,slot=slot)
 def check_close_range_route(self,distance,visible,skip,player=False,reverse=False,slot=0):
  calls=[]
  runners=[]
  released=[]
  def form(key,plugin):
   self.assertEqual('MME Extensions - Patron Encounters.esp',plugin)
   if key==0xE20+slot:return NS(Start=lambda:calls.append('reverse'))
   return key
  maid=NS(GetParentCell=lambda:1,GetDistance=lambda a:distance,HasLOS=lambda a:visible,GetCurrentScene=lambda:None,IsInDialogueWithPlayer=lambda:False)
  patron=NS(GetParentCell=lambda:1,HasLOS=lambda a:visible,GetCurrentScene=lambda:None,IsInDialogueWithPlayer=lambda:False,SetDontMove=lambda hold:None,EvaluatePackage=lambda:None)
  ns=dict(MMEExtensionsNative=NS(PatronTravelFacts=travel,MilkLeakTime=lambda:0),StartTravelTiming=lambda actor,package:runners.append((actor,package)),Maid=maid,Patron=patron,Owner='test',NPCTravel=None,PlayerTravel=None,RequestedAt=0,PlayerSource=player,PatronFirst=reverse,SlotIndex=slot,PlayerReceives=False,DirectDialogue=False,
   Game=NS(GetFormFromFile=form),MMEActorPreparation=NS(ReleaseFrameworkHold=lambda actor,owner:released.append(actor) or True,BeginPatronTravel=lambda *a:calls.append("run") or True),MMEAnimationSafety=NS(Owns=lambda *a:True),
   StorageUtil=NS(SetStringValue=lambda *a:None),Utility=NS(GetCurrentRealTime=lambda:0),Trace=lambda *a:None,
   BeginOffer=lambda:calls.append('offer'),ApproachGate=NS(SetValue=lambda x:None),ApproachScene=NS(Start=lambda:calls.append('travel')))
  for name in ('GetTravelScene','GetReplyScene'):
   exec(translate(name,'',SOURCE.replace(' as Scene','')),ns)
  exec(translate('HoldStandingPatron','',SOURCE),ns)
  exec(translate('BeginApproach','',SOURCE.replace(' as Package','').replace('Package route =','route =').replace('Package path =','path =').replace('Scene approach =','approach =')),ns)
  ns['BeginApproach']()
  if reverse:self.assertEqual(0xE10+slot,ns['GetReplyScene']())
  self.assertEqual(['offer' if skip else 'reverse' if reverse else 'run' if player else 'travel'],calls)
  runner=patron if player or reverse else maid
  self.assertEqual([] if skip else [(runner,0xE24+slot if reverse else 0x811 if player else None)],runners)
  self.assertEqual([] if skip or player else [runner],released)
 def test_reversing_the_offer_preserves_aftermath_and_rejects_wrong_end_callbacks(self):
  source=re.sub(r'(?m)^( +)Trace\(.*$',r'\1pass',SOURCE)
  for name,args,fields in [('LineBegin','turn,speaker,spokenLine','ActiveTurn, Deadline'),
                           ('LineDone','turn,speaker','ActiveTurn, ExpectedTurn, LastLineAt')]:
   exec(translate(name,args,source).replace('):\n','):\n    global '+fields+'\n',1),self.ns)
  maid,patron=self.ns['Maid'],self.ns['Patron']
  poses=[]
  self.ns.update(MMELog=NS(IsDiagnosticEnabled=lambda:False),ClearClosingSubtitle=lambda:None,
                 PoseHeld=False,PlayOfferPose=poses.append,StopOfferPose=lambda:poses.append('stop') or True,
                 UnregisterForUpdate=lambda:None)
  for reverse in (False,True):
   self.ns.update(PatronFirst=reverse,Phase='offering',ExpectedTurn=0,ActiveTurn=-1)
   actors=[patron,maid,patron] if reverse else [maid,patron,maid]
   for turn,speaker in enumerate(actors+[patron,maid]):
    if turn==3:self.ns['Phase']='aftermath'
    self.ns['LineBegin'](turn,speaker,'line')
    self.assertEqual(turn,self.ns['ActiveTurn'])
    self.ns['LineDone'](turn,maid if speaker is patron else patron)
    self.assertEqual(turn,self.ns['ExpectedTurn'])
    self.ns['LineDone'](turn,speaker)
    self.assertEqual((turn+1,-1),(self.ns['ExpectedTurn'],self.ns['ActiveTurn']))
  self.assertEqual([0,'stop'],poses)
  self.ns.update(Phase='offering',ExpectedTurn=0)
  self.ns['LineBegin'](0,maid,'line')
  self.assertEqual(('finish',False,'dialogue binding mismatch'),self.result[-1])
if __name__=='__main__':unittest.main()
