# Milk leaks and puddles

**Implementation and verification notes**

A strong stagger or knockback can make a Milk Maid leak for **15 seconds**. Every MME leak goes through one check, uses one selected effect and gives one playful notification when the leak actually starts. A puddle can outlast the leak.

## When milk leaks

| Trigger | Expected behavior |
| --- | --- |
| Strong stagger or knockback | Require milk in the breasts. Ignore ordinary hits, flinches and movement. Count one impact once, even if it causes both reactions. |
| Self-milking, assisted milking or breastfeeding | Start immediately after successful completion, once the scene ends. Only the milk provider leaks. A little residual milk can drip even if the breasts are now empty. Skip interrupted scenes. |
| Fullness and lactation | Fullness fires once on crossing from below. Only falling below the threshold rearms it. Loading above it, returning to range, changing effects and staying full are silent. Preserve separate lactation triggers. Use the same equipment and effect checks. |
| API or MCP request | Apply the same protections. Require milk. A manual request cannot claim residual milk from a completed scene. |

**Collection equipment wins every time.** Block MME leaks and new puddles while the wearer has original MME milking gear, living or parasite armor, tentacle or Dwemer gear, devious milking equipment or any milking attachment. Check the actual worn item, including custom fittings. Remember equipment used during milking even if the scene temporarily strips it. Recheck at completion. Ordinary clothes follow **Leak Through Clothing**.

**Impacts.** Use the native plugin to detect the actual reaction. Test light hits, strong staggers and pushes without a fall before picking a force cutoff. Allow leaks to start and continue during combat. Keep eligibility independent of the self-milking spell. Avoid polling actors every frame in Papyrus.

**Cooldown.** Count the 15-second impact cooldown from each Maid’s initial trigger. A distinct knockback may bypass a stagger cooldown, but never stack an active leak, restart its timer or repeat its notification. Ignore duplicate signals from the same hit. A rejected request spends no cooldown.

## Player controls

Keep **Body → Milk Leak Effect** as the only effect selector. Preserve the existing fullness, threshold and clothing settings.

| Movement → Puddles | Default | Tooltip |
| --- | --- | --- |
| Enable Milk Puddles | On | Leave a puddle when a leak starts. Turning this off keeps the leak itself. |
| Leak After Milking | On | Milk Maids drip briefly after milking or breastfeeding without collection gear. |
| Leak on Stagger or Knockback | On | A hard knock can spill a little milk. |
| Impact Leak Cooldown | 15 seconds | How long each Maid gets between spills from staggers. Minimum and step are 5 seconds. |
| Leak Notifications | On | Show one playful message when a leak starts. |
| Leak Duration | 15 seconds | How long MME keeps a leak going. Some effects set their own duration. |
| Puddle Lifetime | 60 seconds | How long an MME puddle stays on the ground. |

Disabling puddles only disables MME floor effects. An independent mod may still create its own. Keep existing saves and provider choices intact. Update MCM translations, notification text, editable text descriptions and the MCP settings catalog. Magelight changes are unnecessary.

## One place decides

Use the existing hidden [MMEMilkLeakAPI.psc](../../Source/Scripts/MMEMilkLeakAPI.psc) for all MME requests, checks, starts and stops. Keep provider-specific playback in its existing helpers. Route original MME calls and all installer variants through this path when Extensions is enabled. Preserve original behavior when disabled. Leave milk loss, collection and progression with original MME. Keep visual leaks free of milk costs.

1. Check the wearer, cause, equipment, selected effect and any active or pending leak. Reserve the actor once. Keep unrelated Maids independent.
2. Ask only the selected provider. **Off** or an unavailable selection skips the request. Never start a second effect to compensate. Respect independently running effects without stopping or claiming them.
3. Confirm the start from the actual spell or equipped visual. A request, timer, full breasts or a puddle alone proves nothing. Only a confirmed MME start gets a notification and, where appropriate, one puddle.
4. Clear active status when the effect ends, including early removal, equipping collection gear, switching providers or reloading. Release failed requests promptly. An old timer must never end a newer leak.

| Effect | Evidence and limits |
| --- | --- |
| Original MME | Check the active leak spell effect. A cast can fail. |
| Oninus Lactis NG | Check the equipped spray. Distinguish our managed effect from an external spray. |
| Milk FX | Check droplets and milk on skin in the verified 1.0.0 desktop build. Skip unverified notices and let Milk FX own its puddles. Other builds still receive requests. |

**Puddle placement.** The temporary surface uses the upper-left shape from Skyrim's DecalPuddles texture and its normal map. A milk tint lightens the water. Place it beside the actor in the visible scene so it stays on the floor when the actor moves. Attaching directly to the cell root could log a placement without showing it. Five floor checks skip sharp slopes and ledges. No physics, saved reference or external dependency. A Maid can leave one puddle at a time. The timer follows game time outside menus.

**Impact detection.** Sample nearby Maids on the existing movement timer, with one callback per reaction. A stagger needs a magnitude of at least 0.5. A knockback can also qualify through the knockdown state. The separate cooldown starts at the first accepted impact.

## Approved leak notifications

Choose one at random per confirmed start. Use the leaking actor’s display name. Keep these player notifications separate from SkyrimNet narration.

- Oh dear, {actor} is leaking milk! Someone fetch a teacup!
- {actor} is leaking milk. Who ordered an extra splash of cream?
- {actor} just sprang a leak. Fresh milk, straight from the source!
- {actor} is dripping milk. There goes the secret family recipe!
- {actor} has sprung a milk leak. How udderly indiscreet!

## SkyrimNet and mod tools

**This pass.** Separate fullness from leaking. Remove the `active_leak` addition from half-full and full narration in both script variants. Check editable templates and language packs for other automatic leak claims. Preserve all four fullness states and existing player flavor unrelated to this feature. Stop sending stale claims going forward. Leave prior conversation history alone.

**Defer live AI wording.** The current actor prompt omits the cached leak text. Keep it that way until an active effect can be verified when SkyrimNet builds the prompt. If added later, use one temporary sentence such as “Hulda’s breasts are leaking milk.” Omit it immediately on stop or unknown status. Never add a lasting history event or force a spoken reaction.

**API and MCP.** Keep `MMEExtensionsAPI.IsMilkLeaking(actor)` true only for confirmed activity. Use the same evidence for actor queries and `mme_leak_status`. Distinguish active, inactive, pending and unknown in detailed results. Preserve existing public signatures and diagnostic source details.

Use the public `RequestMilkLeak(actor)` wrapper and an explicit `mme_start_leak` action through the existing bridge. Report request acceptance separately from confirmed playback. Keep `mme_leak_trigger` for settings. No extra MCP installation.

## Regression checklist

- **First pass.** Extend `tools/test_milk_leaks.py`, `MMEMilkFXTests.psc` and the existing regression runner. Check every trigger, gear family, ordinary clothing, empty breasts, canceled scenes, disabled settings and unavailable providers. Verify one request, notification and puddle per confirmed start.
- **Second pass.** In MO2 Default, test the player and two Maids independently. Compare weak hits, strong staggers, consecutive hits and a separate knockback. Check each provider, direct requests, breastfeeding and delayed scene endings. Original MME can signal completion before OStim finishes.
- **Third pass.** Verify expiry, gear swaps, save/reload, cell changes and cleanup. Inspect SkyrimNet prompts and narration before, during and after each leak. Check a full but dry Maid and an expired leak with a visible puddle. Verify no duplicate scans, lingering effects or recurring idle updates.
- **Diagnostics.** Under master logging, record actor, cause, provider, decision, confirmation, end reason and puddle cleanup. Limit repeated messages. Keep genuine failures visible. Rebuild, check plugin edits and rerun affected tests after fixes.

## Default profile checks

- A light stagger (0.15) stayed dry. A hard stagger (0.9) worked during combat. A repeat during cooldown was blocked. A separate push triggered Oninus on Uthgerd.
- The original MME effect stopped after equipping a milking cuirass and after loading a test save that had an active cast. An expired puddle disappeared, including after a cell change.
- Staying full produced one leak. Turning puddles off kept the visual leak. An empty Maid could drip after milking but could not start a manual leak.
- Hulda's OStim feeding ended before her drip began. The canceled request produced no drip. Milk FX creates its own puddles.
- Other animation backends and every gear variation still need separate live coverage. Milk FX has no public playback callback.

## Milk FX observer

MME only reads the verified desktop DLL. A missing or different DLL leaves the detector off. No Milk FX files, hooks or new player requirements are needed. The detector checks the actor's simulated output, which can be off camera.

- `src/MilkFXObserver.cpp` checks the DLL hash once and samples its report list on the game thread at most ten times per second. `include/MilkFXEvidence.h` describes the 1.0.0 report layout. Verify both against a new release before adding support.
- A request alone is pending. Droplets or milk on skin confirm output. The end of a report clears it. A pause between drops of up to 0.35 seconds avoids flicker.
- Only a matching, freshly requested effect can produce a notice. A shared emitter tracks total output on the actor. Two mods sending the same event cannot always be distinguished.
- Default testing matched six sessions and four rejected requests against Milk FX's own log. Five MME starts produced five confirmations. An independent start and a second request extending an existing effect produced none. The unmodified game integration also passed the original MME leak check with Milk FX absent.
- In the final test, 100 checks each averaged 4.84 microseconds idle and 7.00 microseconds with reports present. These timings cover sampling and exclude scheduling, rendering and notification delivery.
