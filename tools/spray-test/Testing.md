# Milk Spray local prototype

Use a disposable test save. This is a separate MO2 mod, excluded from the release.
Build with Build.ps1 using the local Martial Milk texture fix and XPMSSE 5.06 archive.
Only install the output folder under build/spray. Do not distribute borrowed assets.

Requires MME Extensions, XPMSSE female skeleton, RaceMenu, Papyrus Extender and OAR.
Use third person. Find the ability with `help "Milk Spray Training" 4` and use
`player.addspell <training ID>`. Equip Milk Spray once. It should occupy both hands.
Use `player.removespell <training ID>` to remove it. Do not save the QA session.

## Live checks

Call MMESprayTests.Check through SkyLink. Mode 0 reads state, 1 grants training,
2 equips, 3 unequips, 4 removes training and 5 sets test milk to 0.35.
Pose reports the casting node, both chest anchors and hand relative to the player.
Compare normal Flames before and after. A blank destination alone does not prove cleanup.

Use Target only in a disposable test cell. Mode 1 spawns a restrained test copy of
Lydia, 0 samples health, 2 marks her as a teammate, 3 requests combat and 4 deletes
the copy. Verify actual hostility and relationship before measuring. Compare against
the idle recovery rate over the same interval. Never save changes to relationships.
