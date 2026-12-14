# Narration & Lore

Open **Narration & Lore** in the optional Milk Maid Roster. Search for a line,
edit it and choose **Save Changes**. Keep the required placeholders shown on
each card. Changing the wording leaves gameplay rules alone.

- Filters and tabs keep your drafts. Save before closing or reloading the page.
- Resetting an entry takes effect when you save.
- Export saves your personal edits as a preset. Use a new filename.
- Preview an import before applying it. Merge keeps existing personal entries.
  Replace backs them up and replaces the full set.
- After a timeout, reload the saved text before trying again.

For general lore, edit **Skyrim Milk Maid Lore** in Skyrim.Net’s World Knowledge
dashboard. See [Milk Maid world knowledge](Milk-Maid-Knowledge-Pack.md).

## For modders

Base text lives in `SKSE/Plugins/StorageUtilData/MMEAlerts/Narration/`.
Start with `EditingGuide.txt` and `RouteReference.txt`. Personal edits take
priority over base text. Export them before troubleshooting.

Edit the source JSON and regenerate the defaults with
`tools/generate_narration_defaults.py`. Missing entries use built-in defaults.
Turn on Papyrus logging to trace a reload. Invalid files can still report errors
with routine logging off.
