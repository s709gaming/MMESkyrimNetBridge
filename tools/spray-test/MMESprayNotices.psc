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
    Return 0
EndFunction

Float Function Show(Actor caster, Actor recipient, Int resultCode, Bool lance, Int cooldown, Bool logging) Global
    Float now = Utility.GetCurrentRealTime()
    Float ready = StorageUtil.GetFloatValue(None,"MME.Spray.NextNotice")
    If now < ready || !caster || !recipient
        Return ready
    EndIf
    Int group = Pool(resultCode,lance)
    If !group
        Return ready
    EndIf
    ; Simultaneous hits compete for one message. Never queue a late one.
    Int session = MMEExtensionsNative.GetMovementSlapSession()
    If StorageUtil.IntListAdd(None,"MME.Spray.NoticeClaim",session,false) < 0
        Return now + 0.5
    EndIf
    ready = StorageUtil.GetFloatValue(None,"MME.Spray.NextNotice")
    If now >= ready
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
            If logging
                Debug.Trace("[Milk Magic] HUD pool=" + group + " line=" + pick + " caster=" + caster + " target=" + recipient + " next=" + ready)
            EndIf
        EndIf
    EndIf
    StorageUtil.IntListRemove(None,"MME.Spray.NoticeClaim",session)
    Return ready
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
