# 🥛 MME Extensions v2.1.0 Beta

[Published installer](https://github.com/s709gaming/MMESkyrimNetBridge/releases/tag/v2.1.0-beta) · [Source matching the beta gameplay files](https://github.com/s709gaming/MMESkyrimNetBridge/tree/3d80ae084d9af5cac1a290e8b1659b5daa490e50)

The installer calls this build **Beta 1**. The original GitHub tag points to older source. For modding this beta, use the source link above or the files in the installer ZIP.

## 📝 Summary

This beta introduces Milk Maid followers, prostitution, and new ways to manage your growing dairy empire through Magelight. With so many new features and a dedicated QA department consisting entirely of me, a few bugs may have slipped through the cracks! Every feature has received a basic playtest, but those pesky little bugs are surprisingly good at hiding. Bug reports and Papyrus logs are always appreciated! After all, I'd rather be chasing Milk Maids than bugs!

## 🌟 Major Features

- 🐄 **Milk Maid Followers:** A simple new follower system lets up to 10 Milk Maids join you on your adventures, even if they aren’t normally followers. Why buy the milk when the whole dairy can come along?
  - 🛋️ **Wait Here:** Ask your Milk Maids to stay nearby and make themselves comfortable until you return. Even those melons deserve a little downtime!
  - 👗 **Trading:** Exchange items and manage your Milk Maids' wardrobes, including their default clothing. Apparently, the Emperor isn't the only one getting a new outfit!
  - 🛡️ **Essential Followers:** Milk Maid followers can be made essential while accompanying you. Enabled by default. Precious cargo should be handled with care!
  - ⚔️ **Combat Behavior:** Milk Maids stay out of combat and cower during battle. With OAR and Milk Fullness Idles enabled, they'll clutch their precious assets instead. You watch their backs. They've got the front covered!
  - 👣 **Follow Distance:** Choose how closely your Milk Maids follow you. They'll even catch up if they fall too far behind. Nobody likes crying over lost milk!
  - 🤝 **Follower Framework Compatibility:** Milk Maids respect movement orders from Nether's Follower Framework and SeverActions. Too many hands on the udders can get confusing!

- 💋 **Milk Maid Prostitution:** Put those lovely assets to work! Milk Maids can now offer their services to paying customers throughout Skyrim. It's time those girls started earning their keep!
  - 🛎️ **Patron Services:** Customize the chances of each service in the MCM. Set any service to 0% to disable it. There's something on the menu for everyone!
    - 🥛 **Breastfeeding:** Serve your patrons fresh milk straight from the source. No bottles, no middleman, no complaints!
    - 👀 **Milk Show:** Give your patrons a private demonstration of the milking process. Look, but don't touch!
    - ❤️ **Sex:** For patrons who prefer a little more than a drink. Why settle for refreshments when you can have the full course meal?
  - 🔍 **Find a Patron:** Send a Milk Maid to find a nearby paying customer through the Magelight UI. A little door-to-door salesmanship never hurt anyone!
  - 📍 **Work Here:** Assign a Milk Maid to work at her current location through dialogue or the Magelight UI. She'll stay nearby and occasionally approach patrons. Friendly service is now just around the corner. Which corner? That's up to you!
  - 🤝 **Follower Compatibility:** Milk Maids respect orders from Nether's Follower Framework and SeverActions, resuming their duties when released. Different managers, same pair of assets!
  - 💰 **Service Fees:** Set separate rates for yourself and your Milk Maids, with an adjustable bonus for each Milk Maid level. Experience pays, especially in this profession!
  - 🎯 **Patron Preferences:** Adjust the chances of finding male or female patrons and whether other Milk Maids can become customers. Everyone has their type!
  - ⏳ **Patron Encounters:** Customize how often encounters occur and how many Milk Maids can entertain patrons at once. Let's keep the rush hour manageable!
  - 🪙 **Daily Earnings:** On-duty Milk Maids automatically earn one customer's pay at midnight, even without an encounter. Some of their best work happens off-screen!
  - 📈 **Milk Market Bonuses:** High demand increases local earnings for all Milk Maids, while a Milk Craze rewards the favored milk type. Both bonuses are configurable and stack. Every town has its tastes, and yesterday it was Breton or bust!

- 🧙 **Magelight UI Management:** Manage your growing dairy empire from the convenience of your Magelight UI. Who needs a steward when you've got a little magic?
  - 📋 **Milk Maid Roster:** View your Milk Maids alphabetically, along with their current assignments, market regions and applicable earnings bonuses. Finally, a little order in the milk business!
  - 🧲 **Follower Commands:** Ask your Milk Maids to follow, wait, work or teleport to you. That's what we call animal magnetism!
  - 🪙 **Collect Gold:** Collect all carried gold from an individual Milk Maid or everyone at once, including their personal savings. What's yours is mine, and what's mine is also mine!
  - 📖 **Magelight UI Ledger:** Track local demand, active Milk Crazes, remaining days, and working Milk Maids across Skyrim. Keeping the books is easy. Getting the girls to declare their tips is another matter!

- ⚒️ **Armor Fittings for Followers:** Ask a blacksmith, alchemist, or court mage to add or remove fittings on a nearby Milk Maid’s armor. Gentlemen, now you can gift your ladies a little something to keep their cups overflowing!

## 🔧 Minor Features

- 🥛 **Milk FX Compatibility:** Milk spurts and leaks now come in glorious 3D! Enable Milk FX in the installer, then select it under Body → Milk Leak Effect. If you’re in the front row, bring a towel!
  - [Milk FX on Nexus Mods](https://www.nexusmods.com/skyrimspecialedition/mods/202130)

- 💧 **Milk Leak Effect:** The new dropdown under MCM → Body lets you pick one leak effect at a time so they don’t overlap. One set of leaks is plenty!

- 🧠 **SkyrimNet Integration:** Milk Maids can now agree to follow you, wait, work, find a patron or hand over their earnings through conversation. Finally, employees who understand verbal instructions!

- 💃 **Seductive Poses:** Milk Maids now strike a variety of sexy poses to catch a patron's attention. Good advertising is half the bottle!

## ✨ Improvements

- 📑 **MCM Organization:** Reorganized settings and improved descriptions throughout the MCM. Finding the right button should be easier than finding a willing patron!
- 🧙 **Magelight UI:** Shortened descriptions and simplified wording throughout the dashboard. Less reading, more milking!
- ⛓️ **Devious Armor Bonuses:** Devious armor now has its own MCM controls for milk production and arousal bonuses, separate from drinking milk. Some perks deserve a category of their own!
- 🌶️ **Spicier Dialogue:** Gave some of the original Milk Maid dialogue a little extra flavor. Whoever said milk had to be vanilla?
- 🔐 **SkyrimNet Armor Confirmation:** SkyrimNet now asks before adding or removing fittings on your armor or an ally’s. Now maybe the alchemist won’t slip tentacles under your armor without your consent!
- 💬 **Faster Conversations:** Vendors and patrons respond quicker with fewer unnecessary checks, less Papyrus and more native code. Honestly, how much thought does an offer of fresh milk really require?
- ⚡ **Improved Chest Trap Logic:** Chests now decide what to do with you much faster. “90% faster, we swear!” said the same chest that promised it was safe to open.
- 👀 **Armor and Arousal Checks:** In our test with seven people at the Bannered Mare, armor checks took 12% less time and arousal checks took 23% less. We swear we were there for research!
- 🔊 **Movement Sounds:** MME skips unnecessary sound checks for bystanders. No bounce, no audition!
- 💤 **Background Scripts:** MME does less work between milkings and skips unnecessary exhaustion checks. Even our scripts needed a lie-down!
- 🧠 **SkyrimNet:** MME skips extra checks when no group feeding is underway. Even the rumor mill gets a breather!
- 📝 **Miscellaneous Improvements:** Polished various instructions, descriptions and notifications for better clarity. Some things are better spelled out than milked for interpretation!

## 🐛 Bug Fixes

- 🪱 **Mimics and Worms:** Fixed a bug that reset your Lactacid to 10 after a mimic or worm milked you. They now add 10 to what you already have. A proper top-off for a change!
- 🙌 **Milk Fullness Idles (OAR):** Fixed a bug that could grey out the toggle under MCM → Body and leave you unable to turn off the idles. Your Milk Maids can finally stop using their hands as nursing pads!
- 🎮 **Gamepad Movement Sounds:** Fixed a bug that caused breast slaps to play at running speed while walking with a controller. Just because you're taking it slow doesn't mean the girls got the memo!
- ⏰ **Milk Craze Duration:** Fixed a bug that could make several days of a Milk Craze pass in a single morning or end prematurely when changing difficulty. Apparently, Akatosh was a little too eager for his next glass of milk!
- 💬 **SkyrimNet Breastfeeding Consent:** Restored the confirmation prompt before SkyrimNet initiates breastfeeding involving the player. Just because the dairy is open doesn't mean it's self-service!
