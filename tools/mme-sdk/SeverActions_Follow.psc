; Compile only. The optional SeverActions follower controller owns these calls.
Scriptname SeverActions_Follow extends Quest
Bool Function IsInFollowerSlot(Actor akActor) native
Bool Function IsSandboxing(Actor akActor) native
Function SetSandboxFlag(Actor akActor, Bool active) native
Function SetActivelyFollowing(Actor akActor, Bool active) native
Bool Function YieldSafeInteriorToWait(Actor akActor, Package akWaitPackage) native
Function SandboxHeld(Actor akActor, Int aiHeld, Bool abStateEvent) native
Function RemoveWaitSandboxPackages(Actor akActor) native
Function StopSandbox(Actor akActor) native
