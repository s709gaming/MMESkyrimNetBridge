# Breastfeeding scene checks

MME keeps its existing milk source, drinker, timing, stripping protection and completion hooks. The two additional scenes have female source and male drinker definitions. Existing same-sex scenes remain available.

- Classic SexLab players register **MME Feeding** in SexLab Animation Loader. Either new scene can be disabled independently. Without registration MME keeps its original choice.
- SexLab P+ reads the compiled registry at startup. The existing default is retained, and the two extra candidates are checked against the actual participants. Both group and individual requests receive the chosen scene.
- OStim checks the scene registration and drinker/source roles before selecting from the three choices. It sends animation event suffix 0 to the drinker and 1 to the source. SexLab supplies those actors in the opposite order.
- All three use the shared MMEFeeding behavior. Run the usual compatible behavior generator after installing. The Shadowman shout, quest, ESP and player-control scripts are not included.

## Player setting and SkyLink pilot

Open **Milk Drinking → Breastfeeding → Breastfeeding Animation**. Random is the default. It draws from the available Original, ACE and Shadowman animations for the pair. A fixed selection requires that animation to be available and compatible. If it is unavailable, the backend declines the scene. The choice applies to subsequent scene requests. Reopen the page to refresh a value changed externally.

SkyLink can call the global Papyrus functions `MMEFeedingChoice.GetMode()` and `MMEFeedingChoice.SetMode(mode)`. Acceptable values are `Random`, `Original`, `ACE` and `Shadowman`. Treat replies case-insensitively. An invalid input returns `invalid` and a settings write failure returns `save_failed`. Both leave the previous selection in effect. The MCM uses the same functions. Players do not need SkyLink. This setting adds no quest, actor script, periodic update or external service.

## Rebuild and verify

The P+ project lives in the P+ choice under SKSE/SexLab/Registry/Source. SexLab Scene Builder CLI revision fc71df7 built the registry, FNIS event list and SSE behavior from that source. Run its build command into an empty output directory. Copy the registry to the P+ choice and the generated meshes tree into the common breastfeeding-scenes choice, retaining its clips. The registered event prefix is mfbx. Both the SLAL definitions and OStim scene files reference the same generated events.

Run tools/test_feeding_pilot.py, tools/test_feeding_choices.py and tools/Test-SexLabPPlusCompatibilityContracts.ps1. The in-game regression runner checks deterministic selection without starting a thread. For a runtime check, look for the selected registrar under [MME Feeding], the scene ID in the P+ backend request, or the existing OStim scene-selected message. Enable master Papyrus tracing and the appropriate diagnostic setting. Confirm the milk source and drinker visually and verify a single milk transfer and normal exit for each scene before publishing.
