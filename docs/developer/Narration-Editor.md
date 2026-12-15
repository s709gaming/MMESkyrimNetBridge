# Narration editor source files

See [Milk Maid world knowledge](Milk-Maid-Knowledge-Pack.md) for the separate lore pack.

Base text lives in `SKSE/Plugins/StorageUtilData/MMEAlerts/Narration/`.
Start with `EditingGuide.txt` and `RouteReference.txt`. Personal edits take
priority over base text. Export them before troubleshooting.

Edit the source JSON and regenerate the defaults with
`tools/generate_narration_defaults.py`. Missing entries use built-in defaults.
Turn on Papyrus logging to trace a reload. Invalid files can still report errors
with routine logging off.
