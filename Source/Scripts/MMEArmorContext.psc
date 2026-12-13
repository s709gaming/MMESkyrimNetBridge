Scriptname MMEArmorContext Hidden
{Describe what is worn and which part can come off.}

; Only a fitting on this particular garment can be detached.
String Function Fitting(Int kind) Global
    If kind == 1
        Return "milk"
    ElseIf kind == 2
        Return "living"
    ElseIf kind == 3
        Return "parasite"
    ElseIf kind == 4
        Return "dwemer"
    EndIf
    Return ""
EndFunction

String Function Style(Int kind, String label, Bool suit) Global
    If kind == 1
        Return "milk"
    ElseIf kind == 2
        If label == "C5Kev's Herme Mora Cuirass Bikini"
            Return "bikini"
        ElseIf label == "C5Kev's Herme Mora Cuirass 1-Pc"
            Return "onepiece"
        ElseIf StringUtil.Find(label, "C5Kev's Living Armor Cuirass ") == 0
            Return "claws"
        EndIf
        Return "living"
    ElseIf kind == 3
        If StringUtil.Find(label, "C5Kev's Tentacle Parasite Cuirass ") == 0
            Return "coils"
        EndIf
        Return "parasite"
    ElseIf kind == 4
        If suit
            Return "suit"
        EndIf
        Return "dwemer"
    EndIf
    Return ""
EndFunction

String Function Color(String label) Global
    If StringUtil.Find(label, "Green Slime") >= 0
        Return " Its surface gleams emerald green."
    ElseIf StringUtil.Find(label, "Mashed Meat") >= 0
        Return " Its surface glistens crimson."
    ElseIf StringUtil.Find(label, "Magma Misery") >= 0
        Return " Its surface is dark with a burnt orange sheen."
    EndIf
    Return ""
EndFunction

String Function GarmentName(Actor target, Armor worn) Global
    String label = WornObject.GetDisplayName(target, 0, Armor.GetMaskForSlot(32))
    If label == ""
        label = worn.GetName()
    EndIf
    If label == "" || StringUtil.GetLength(label) > 72 || StringUtil.Find(label, "\n") >= 0 || StringUtil.Find(label, StringUtil.AsChar(13)) >= 0
        Return "clothing"
    EndIf
    Return label
EndFunction

; Keep impossible choices out of the conversation. The helper still checks the item again.
Function Choices(Actor player, Bool canFit, Bool canDetach, Bool special, Bool resize) Global
    StorageUtil.SetIntValue(player, "MME.Prompt.CanFit", canFit as Int)
    StorageUtil.SetIntValue(player, "MME.Prompt.CanDetach", canDetach as Int)
    StorageUtil.SetIntValue(player, "MME.Prompt.Special", special as Int)
    StorageUtil.SetIntValue(player, "MME.Prompt.CanRefit", resize as Int)
EndFunction

; Reading a description must never rename the gear or start a fitting job.
Bool Function Tight(Actor target, Armor worn, Int added) Global
    If !MMEMilkingEquipmentRefit.IsFeatureEnabled()
        Return False
    ElseIf added == 0
        Return StorageUtil.GetIntValue(target, MMEMilkingEquipmentRefit.NeedsRefitKey(), 0) == 1
    EndIf
    Int fitted = MMEExtensionsNative.GetDwemerRefitLevel(target, worn)
    Return fitted >= 0 && MME_Storage.getMaidLevel(target) > fitted
EndFunction

; Describe the outfit only. The wearer still needs to agree to the work.
String Function AllyOutfit(Actor target, MilkQUEST milk, String name, Armor worn) Global
    If !MMEFollowerArmorRescue.IsKnownAlly(target) || !MMEVendorServices.CanUseFittings(target, milk) || !MMEVendorServices.Nearby(target)
        Return ""
    EndIf
    If !worn
        Return name + " needs clothes or body armor before a fitting."
    EndIf
    If MMETimedArmorLock.IsLocked(target) || target.GetWornForm(Armor.GetMaskForSlot(32)) != worn
        Return ""
    EndIf
    Return name + " wears an ordinary outfit. Ask before adding a fitting."
EndFunction

; Read the worn copy, even when two pieces share a name.
String Function Describe(Actor target, MilkQUEST milk, String name, Bool maid) Global
    Armor worn = target.GetWornForm(Armor.GetMaskForSlot(32)) as Armor
    Bool player = target == Game.GetPlayer()
    If !worn
        If player
            Choices(target, False, False, False, False)
        Else
            Return AllyOutfit(target, milk, name, None)
        EndIf
        Return ""
    EndIf
    Int added = MMEItemAttachments.GetClassFast(target, worn)
    Int kind = added
    If added == 0
        kind = MMEArmorScript.ClassifyOriginalArmorInternal(milk, worn, "actor prompt", target, True)
        If kind == 0
            kind = MMECustomArmorRegistry.ClassifyCustomArmor(worn)
        EndIf
        ; The first lookup may have requested a fresh view of the worn copy.
        added = MMEItemAttachments.GetClassFast(target, worn)
        If added > 0
            kind = added
        ElseIf kind == 0
            If player
                Bool available = MMEVendorServices.CanUseFittings(target, milk) && !MMETimedArmorLock.IsLocked(target)
                Choices(target, available && target.GetWornForm(Armor.GetMaskForSlot(32)) == worn, False, False, False)
            Else
                Return AllyOutfit(target, milk, name, worn)
            EndIf
            Return ""
        EndIf
    EndIf
    Bool locked = MMETimedArmorLock.IsLocked(target) && MMETimedArmorLock.GetLockedArmor(target) == worn
    Bool canService = MMEVendorServices.CanUseFittings(target, milk)
    String styleKey
    String detail
    If added > 0
        styleKey = "added_" + Fitting(added)
        detail = MMENarrationText.Text("ActorStatus", "armor_" + styleKey, "actor", name, "garment", GarmentName(target, worn))
        If locked
            detail += " The fitting is locked. Removing it includes releasing its lock. Unlocking alone leaves it attached."
        Else
            detail += " The fitting is unlocked. Detaching it restores the clothing and leaves it on."
        EndIf
        If !canService
            detail += " Fitting service is unavailable for this wearer."
        ElseIf added == 2 || added == 3
            detail += " An alchemist or mage can help."
        Else
            detail += " A skilled artisan can help."
        EndIf
    Else
        String label = worn.GetName()
        styleKey = Style(kind, label, kind == 4 && MMECustomArmorRegistry.GetDwemerPresentationProfile(worn) == "deviousSuit")
        If styleKey == ""
            Return ""
        EndIf
        detail = MMENarrationText.Text("ActorStatus", "armor_" + styleKey, "actor", name)
        If styleKey == "claws" || styleKey == "coils"
            detail += Color(label)
        EndIf
        detail += " The whole outfit comes off together. There is no separate fitting."
        If locked
            detail += " A timed lock holds it on. Releasing it can take the outfit off."
        EndIf
    EndIf
    Bool resize = player && maid && (kind == 1 || kind == 4) && MMEVendorServices.FreeMaid(target, milk) && Tight(target, worn, added)
    If resize
        detail += " It has become too tight and needs resizing."
    EndIf
    If target.GetWornForm(Armor.GetMaskForSlot(32)) != worn || MMEItemAttachments.GetClassFast(target, worn) != added
        If player
            Choices(target, False, False, False, False)
        EndIf
        Return ""
    EndIf
    If player
        Bool detachable = canService && added > 0
        If detachable && MMETimedArmorLock.IsLocked(target)
            String tag = MMEExtensionsNative.GetDwemerAttachmentTag(target, worn)
            detachable = locked && tag != "" && StorageUtil.GetStringValue(target, "MMEExtensions.TimedArmor.ItemTag", "") == tag
        EndIf
        Choices(target, False, detachable, True, resize)
    EndIf
    Return detail
EndFunction

; Changes to fittings and locks can leave the same item equipped.
Function Changed(Actor target) Global
    If target && StorageUtil.GetIntValue(None, "MME.Prompt.Enabled", 0) == 1 && !target.IsDead() && !target.IsDisabled()
        MMEActorPromptState.Invalidate(target, "equipment changed")
        MMEActorPromptState.QueueRefreshRetry(target)
    EndIf
EndFunction
