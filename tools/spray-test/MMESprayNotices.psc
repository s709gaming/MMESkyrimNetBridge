Scriptname MMESprayNotices Hidden
{Spell hits share one HUD cooldown. Each spent reserve bottle gets its own message.}

; Called once after a successful withdrawal. Group 8 never competes with a hit.
Function Reserve(Actor who) Global
    If !who || who == Game.GetPlayer() || !MMESpraySettings.Read(12)
        Return
    EndIf
    ; Step to a different line in one operation, even when several maids drink together.
    Int pick = StorageUtil.AdjustIntValue(None,"MME.Spray.ReserveNotice",Utility.RandomInt(1,4)) % 5
    Debug.Notification(Line(8,pick,who.GetDisplayName(),""))
    MMELog.MasterDiagnostic("[Milk Magic] reserve HUD line=" + pick + " actor=" + who)
EndFunction

; Keep these result codes in step with SprayOutcome. Only the HUD splits out Lance.
Int Function Pool(Int resultCode, Bool lance) Global
    If resultCode == 2 || resultCode == 4
        If lance
            Return 6
        EndIf
        Return 2
    ElseIf resultCode == 3 && lance
        Return 7
    ElseIf resultCode == 1 || resultCode == 3 || resultCode == 5
        Return resultCode
    EndIf
    If resultCode == 6 || resultCode == 7
        Return resultCode + 3
    ElseIf resultCode == 8 || resultCode == 9
        Return resultCode + 4
    EndIf
    Return 0
EndFunction

Function Empty() Global
    Int pick = StorageUtil.AdjustIntValue(None,"MME.Spray.EmptyNotice",Utility.RandomInt(1,4)) % 5
    Debug.Notification(Template(11,pick))
    MMELog.MasterDiagnostic("[Milk Magic] player empty HUD line=" + pick)
EndFunction

; Return only a displayed reaction so a suppressed notice never colors dialogue.
String Function Show(Actor caster, Actor recipient, Int resultCode, Bool lance, Int cooldown, Bool logging, Int matchChance) Global
    Float now = Utility.GetCurrentRealTime()
    Float ready = StorageUtil.GetFloatValue(None,"MME.Spray.NextNotice")
    ; Fear, Slip and High Pressure can each replace a normal hit notice.
    If (now < ready && resultCode < 7) || !caster || !recipient
        Return ""
    EndIf
    Int group = Pool(resultCode,lance)
    If !group
        Return ""
    EndIf
    ; Simultaneous hits compete for one message. Never queue a late one.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.IntListAdd(None,"MME.Spray.NoticeClaim",session,false) < 0
        Return ""
    EndIf
    ready = StorageUtil.GetFloatValue(None,"MME.Spray.NextNotice")
    String reaction
    If now >= ready || resultCode >= 7
        Int pick = Utility.RandomInt(0,4)
        If StorageUtil.GetIntValue(None,"MME.Spray.LastNotice",-1) == group * 5 + pick
            pick = (pick + Utility.RandomInt(1,4)) % 5
        EndIf
        Actor player = Game.GetPlayer()
        String notice = Line(group,pick,caster.GetDisplayName(),recipient.GetDisplayName(),caster == player,recipient == player)
        If notice != "" && session == MMEExtensionsNative.GetMovementSlapSession()
            ready = Utility.GetCurrentRealTime() + cooldown
            StorageUtil.SetFloatValue(None,"MME.Spray.NextNotice",ready)
            StorageUtil.SetIntValue(None,"MME.Spray.LastNotice",group * 5 + pick)
            Debug.Notification(notice)
            If (group == 1 || group == 9 || group == 10) && matchChance > 0 && Utility.RandomInt(1,100) <= matchChance
                reaction = Line(group,pick,caster.GetDisplayName(),recipient.GetDisplayName())
            EndIf
            If logging
                MMELog.Diagnostic("[Milk Magic] HUD pool=" + group + " line=" + pick + " caster=" + caster + " target=" + recipient + " next=" + ready)
            EndIf
        EndIf
    EndIf
    StorageUtil.IntListRemove(None,"MME.Spray.NoticeClaim",session)
    Return reaction
EndFunction

String Function Line(Int group, Int variant, String actorName, String otherName, Bool playerCaster = false, Bool playerRecipient = false) Global
    String pattern = Template(group,variant)
    If playerCaster
        actorName = MMELocalization.Text("You")
    EndIf
    If playerRecipient
        otherName = MMELocalization.Text("you")
    EndIf
    If actorName != "" && (group == 8 || otherName != "") && pattern != ""
        String notice = MMENarrationText.Render(pattern,"caster",actorName,"target",otherName)
        If notice != "" && StringUtil.GetLength(notice) < 89
            Return notice
        EndIf
    EndIf
    ; A long custom name should never cut off the result.
    If group == 8
        Return MMELocalization.Text("One bottle down. Both barrels reloaded!")
    ElseIf group == 9
        Return MMELocalization.Text("Milk Show in the splash zone!")
    ElseIf group == 10
        Return MMELocalization.Text("Fleeing in fear of milk!")
    ElseIf group == 12
        Return MMELocalization.Text("Slipped on the milk! Who forgot the wet floor sign?")
    ElseIf group == 13
        Return MMELocalization.Text("Milk Jet sent an enemy flying!")
    ElseIf group == 5
        Return MMELocalization.Text("Milk Aid saved a life! What a pair of heroes!")
    ElseIf group == 2 || group == 6
        Return MMELocalization.Text("Wounds healed. Excellent nursing!")
    ElseIf group == 3 || group == 7
        Return MMELocalization.Text("A direct hit! That milk has a kick!")
    EndIf
    Return MMELocalization.Text("Complimentary refreshments!")
EndFunction

String Function Template(Int group, Int variant) Global
    If group == 1
        If variant == 0
            Return MMELocalization.Text("{target} giggled at the unexpected dairy shower!")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} opened wide. Waste not, want not!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} loved the complimentary refreshments!")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} licked their lips. One serving wasn't enough!")
        EndIf
        Return MMELocalization.Text("{target} soaked up the attention. And the milk!")
    ElseIf group == 2
        If variant == 0
            Return MMELocalization.Text("{caster} nursed {target} back to health. Emphasis on the nursing!")
        ElseIf variant == 1
            Return MMELocalization.Text("{caster} delivered a generous dose of bedside medicine to {target}!")
        ElseIf variant == 2
            Return MMELocalization.Text("{caster} patched {target} up with two outstanding qualifications!")
        ElseIf variant == 3
            Return MMELocalization.Text("{caster} gave {target} first aid. Suddenly, getting hurt seems worthwhile!")
        EndIf
        Return MMELocalization.Text("{caster} put those ample medical supplies to good use on {target}!")
    ElseIf group == 3
        If variant == 0
            Return MMELocalization.Text("{target} got an eyeful! And the view was so lovely a moment ago!")
        ElseIf variant == 1
            Return MMELocalization.Text("{caster} dazzled {target} with sheer generosity. Both barrels of it!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} learned the hard way that staring has consequences!")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} wanted a closer look. Naturally, {caster} obliged!")
        EndIf
        Return MMELocalization.Text("{caster} gave {target} a warm, creamy reminder to keep those eyes up here!")
    ElseIf group == 5
        If variant == 0
            Return MMELocalization.Text("{caster} gave {target} two very compelling reasons to keep living!")
        ElseIf variant == 1
            Return MMELocalization.Text("{caster} saved {target} from death's cold embrace with a much softer one!")
        ElseIf variant == 2
            Return MMELocalization.Text("{caster} brought {target} back from Sovngarde. The view is better down here!")
        ElseIf variant == 3
            Return MMELocalization.Text("{caster} granted {target} one last taste. Apparently, it wasn't the last!")
        EndIf
        Return MMELocalization.Text("{caster} revived {target}! First words? 'The other one, please.'")
    ElseIf group == 6
        If variant == 0
            Return MMELocalization.Text("You delivered first aid to {target} from across the battlefield. Remarkable aim!")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} received a long-distance delivery from your personal dairy!")
        ElseIf variant == 2
            Return MMELocalization.Text("You gave {target} a generous shot of the good stuff!")
        ElseIf variant == 3
            Return MMELocalization.Text("You proved that distance is no obstacle to excellent nursing!")
        EndIf
        Return MMELocalization.Text("{target} received a concentrated dose of your finest medicine!")
    ElseIf group == 7
        If variant == 0
            Return MMELocalization.Text("{target} got an eyeful. So much for keeping a safe distance!")
        ElseIf variant == 1
            Return MMELocalization.Text("{caster} gave {target} a penetrating lesson in dairy warfare!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} discovered that those magnificent things are also weapons!")
        ElseIf variant == 3
            Return MMELocalization.Text("{caster} scored a direct hit! The Greybeards would be speechless.")
        EndIf
        Return MMELocalization.Text("{target} underestimated the range. And the cup size!")
    ElseIf group == 9
        If variant == 0
            Return MMELocalization.Text("{target} got a very wet welcome to the Milk Show!")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} found out why the front row comes with a towel!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} applauded the Milk Show with two very wet hands!")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} asked for a show and got the splash seats!")
        EndIf
        Return MMELocalization.Text("{target} ordered a Milk Show and got the opening splash!")
    ElseIf group == 10
        If variant == 0
            Return MMELocalization.Text("{target} fled in terror at the sight of those fearsome breasts!")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} fled in terror! Those breasts are armed and lactating!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} fled in terror! Those jugs mean business!")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} has seen what those breasts can do and wants no part of it!")
        EndIf
        Return MMELocalization.Text("{target} discovered a crippling fear of dairy products!")
    ElseIf group == 11
        If variant == 0
            Return MMELocalization.Text("The girls are officially out of milk!")
        ElseIf variant == 1
            Return MMELocalization.Text("All squeeze and no milk!")
        ElseIf variant == 2
            Return MMELocalization.Text("Your milk supply has officially dried up!")
        ElseIf variant == 3
            Return MMELocalization.Text("The twins have fired their last drop of milk!")
        EndIf
        Return MMELocalization.Text("Out of milk! Please reload both jugs.")
    ElseIf group == 12
        If variant == 0
            Return MMELocalization.Text("{target} slipped on spilled milk! Somewhere, a Khajiit weeps.")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} slipped on the milk and fell head over heels for those curves!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} slipped on the milk! Who forgot the wet floor sign?")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} slipped on fresh milk! Today's special is a bruised bottom.")
        EndIf
        Return MMELocalization.Text("{target} slipped on the milk! Those jugs are a workplace hazard!")
    ElseIf group == 13
        If variant == 0
            Return MMELocalization.Text("{target} just received a complimentary flight from Whiterun Dairy Airlines!")
        ElseIf variant == 1
            Return MMELocalization.Text("{target} underestimated just how much pressure those puppies were under!")
        ElseIf variant == 2
            Return MMELocalization.Text("{target} has been forcibly introduced to the concept of airborne dairy!")
        ElseIf variant == 3
            Return MMELocalization.Text("{target} always dreamed of being swept off their feet. Close enough!")
        EndIf
        Return MMELocalization.Text("{target} just discovered the Fourth Word of Unrelenting Force. MILK!")
    ElseIf group == 8
        If variant == 0
            Return MMELocalization.Text("{caster} downs a bottle. Both barrels are back in business!")
        ElseIf variant == 1
            Return MMELocalization.Text("{caster} drinks the cheap stuff. The next round's on her!")
        ElseIf variant == 2
            Return MMELocalization.Text("{caster} empties a bottle. Her enemies are about to get the refill!")
        ElseIf variant == 3
            Return MMELocalization.Text("{caster} takes a generous swig. The twins have found their second wind!")
        EndIf
        Return MMELocalization.Text("{caster} replenishes her reserves. Apparently, milk makes more milk!")
    EndIf
    Return ""
EndFunction
