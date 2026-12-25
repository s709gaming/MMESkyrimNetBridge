# Milk Maid Dashboard

The optional installer choice adds `MME Extensions - Maid Roster.esp`, its scripts and the local Magelight page. The core MCM checks for the plugin and Magelight, then sends ModEvents. The optional [roster controller](../../fomod/choices/maid-roster-ui/Source/Scripts/MMEMaidRosterUI.psc) owns the view, hotkey, focus and callbacks.

## Opening and refreshing

- **MCM → General → Open Milk Maid Dashboard** opens the view after the menu closes. The player can assign a hotkey. Magelight reserves PageUp.
- Loading a save clears transient locks. The controller finds the view by name because a saved native handle can be stale.
- Opening or refreshing requests a snapshot. The market preview can arrive before the roster. Group collection becomes available when the controller finds its first eligible row.
- The roster reads registered Milk Maids once per snapshot and skips duplicates. Unloaded actors show their last stored values. A missing maximum displays as unavailable. Refresh reads `MME.MilkMaid.MilkMaximum` directly to avoid initializing capacity just by opening the dashboard.
- The Lactacid meter uses each actor’s current amount and maximum from MME. Only the bar is capped at 100%. The label preserves amounts above capacity.

## Dispatching an action

The controller checks the view session, snapshot revision and row index before resolving a target. Refreshing or closing the view invalidates stale callbacks. A stored order stamp guards [follower commands](../developer/Milk-Maid-Followers.md) against roster changes.

Auto and Manual switch in place. Other roster actions close the view and run on the next scheduled update. The dashboard’s magnet teleports the Maid and requests Follow. A plain API teleport leaves the order unchanged. Collect Gold and Collect All Milk use separate actions.

The [Narration & Lore editor](../developer/Narration-Editor.md) handles text changes independently. Use Papyrus logging to compare the market preview, collection readiness and full roster timings under `[MME Maid Roster UI]`.
