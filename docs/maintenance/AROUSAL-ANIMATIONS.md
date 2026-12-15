# Arousal Animations

MME Extensions ships five standalone humanoid animation clips for its three
arousal-reaction tiers. Female actors have a distinct clip at every tier. Male
tier 3 intentionally reuses the male tier-2 clip.

The behavior generator must register the events in
`FNIS_MMEExtensionsArousal_List.txt`. The clips require no OAR or ESP records.
Check that the behavior graph contains the events when debugging playback.

Accepted reactions hold the actor in place for three seconds and
never begin during combat, milking, a SexLab/OStim scene, mounted or seated
states, or another MME Extensions animation.
