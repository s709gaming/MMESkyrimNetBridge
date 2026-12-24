# Random Patron Dialogue Lines

**Implemented · December 24, 2026**
Related mechanic — [Patron Encounters](Patron-Encounters.md)

## Direction

A cheeky tavern wench with the business sense of a Khajiit merchant. Keep the lines short, playful and suggestive. The goal is to make the player chuckle.

Keep opening A recognizable under **Hey there!** for manual player dialogue, including its existing paid version. NPCs and automatic solicitation can draw from A–E. Once a service is chosen, draw each remaining turn independently within that service. Matching letters are not required.

Each encounter has five turns. The service takes place after the Maid's response and before the patron's closing remark. The five choices per turn allow 3,125 possible combinations per service with a randomized opener, or 9,375 across all three services.

## 🥛 Opening solicitation

- **A** Are you thirsty? How about a sip from my juicy melons?
- **B** Fancy a milkshake, darling? I ran all the way over here!
- **C** My eyes are up here, darling. Fortunately, the refreshments are down there!
- **D** You've been staring at the menu long enough, darling. Care to order?
- **E** Thirsty, love? I've got two very good reasons to skip the tavern!

## 🍼 Breastfeeding

### Patron — Acceptance

- **A** I'm positively parched! I could drink every drop of your sweet nectar!
- **B** Absolutely! I've always preferred my milk in its original packaging.
- **C** By the Nine! I've been weaned for far too long!
- **D** Gladly! I've been looking for a good pair of drinking companions!
- **E** Aye! And here I thought the best pair of jugs in Skyrim belonged to the innkeeper!

### Milk Maid — Response

- **A** Then drink deep, darling! These girls have plenty to share!
- **B** Help yourself, darling. Just remember to come up for air!
- **C** Mind the teeth, darling. These are returnable containers!
- **D** Take your pick, love. Or try both! I've never been able to tell which one's sweeter.
- **E** Come closer, darling. I haven't mastered delivery at a distance yet!

### Patron — Afterward

- **A** Now that is what I call a refreshing milk break!
- **B** I haven't been this happy with a mouthful since the Sweetroll Festival!
- **C** By the Nine! I nearly drowned a very happy death!
- **D** That's the closest I've ever come to joining the Greybeards. Look at this mustache!
- **E** I believe I've just developed a drinking problem.

### Milk Maid — Closing

- **A** Another satisfied customer. Mind you leave some room for next time!
- **B** Come back soon, darling. These girls refill themselves!
- **C** A pleasure doing business with you. Both of us agree!
- **D** Do tell your friends! Word of mouth is terribly important in my profession.
- **E** Off you go, darling. And wipe your chin before someone gets jealous!

## 🎭 Milk Show

### Patron — Request

- **A** Actually, could I watch you milk those beauties instead? I do love a good show!
- **B** Could you demonstrate your milking technique? Purely for research, of course!
- **C** I'd rather watch those lovely hands of yours earn their keep!
- **D** How about a little milking performance? I'm a great admirer of the fine arts!
- **E** I'd love to see how the milk is made. I'm something of a dairy enthusiast!

### Milk Maid — Response

- **A** Keep your hands on your purse, darling. I'll handle the girls!
- **B** Certainly! Although I must warn you, the front row gets wet!
- **C** Watch closely, darling. It's all in the wrist!
- **D** Of course! The girls have been rehearsing their little number all morning!
- **E** Find yourself a good spot, darling. I'll give you something to clap about!

### Patron — Afterward

- **A** Bravo! Do the girls take tips?
- **B** Magnificent! Where do I leave a little something for the performers?
- **C** That deserves a standing ovation! And perhaps a little extra coin?
- **D** I'd like to make a small contribution to the arts. Where shall I put it?
- **E** Spectacular! Is there a collection box for these two talented ladies?

### Milk Maid — Closing

- **A** Slip it right between them, darling. A lady's got to keep her coin somewhere!
- **B** Right down the middle, darling. The girls split everything equally!
- **C** Between the girls, darling. That's my personal savings account!
- **D** Just tuck it into the valley, love. Mind you don't go exploring!
- **E** Right between them, darling. Safest vault in Skyrim, and considerably softer!

## 🍽️ Sex

### Patron — Request

- **A** Tempting, but how about a full-course meal? You look absolutely delicious!
- **B** Actually, I'm rather more interested in the Milk Maid than the milk!
- **C** Could I have a little something more intimate? Preferably with considerably less clothing!
- **D** I'm afraid it's more than my thirst that needs satisfying!
- **E** How about a little roll in the hay? I've been told I need more exercise!

### Milk Maid — Response

- **A** For a few septims, my whole body's on the menu, darling! These girls are just the appetizers!
- **B** Certainly, darling! It'll cost you a few septims and whatever remains of your stamina!
- **C** For a few septims, I'm all yours! I hope you've been putting points into endurance!
- **D** A few septims and you've got yourself a deal! I'll even throw in the heavy breathing for free!
- **E** For a few septims, gladly! Let's give Dibella something to smile about!

### Patron — Afterward

- **A** I've never been so full and still wanted seconds!
- **B** By Dibella! I think I've just discovered an entirely new school of magic!
- **C** I think I saw Sovngarde! Twice!
- **D** I may never walk quite the same again. Worth every moment!
- **E** Eight Divines! That was absolutely magnificent!

### Milk Maid — Closing

- **A** Careful, darling! Seconds cost extra!
- **B** Catch your breath, darling. I charge by the visit, not by the gasp!
- **C** Take your time getting up, love. The floor and I have both seen worse!
- **D** If you leave here limping, darling, blame an arrow to the knee!
- **E** Do come again, darling. In every sense of the word!

## Sample draws

Read each row from left to right. The service occurs between the third and fourth lines.

| Service | Opening | Patron | Maid | Patron afterward | Maid closing |
|---|---|---|---|---|---|
| Breastfeeding | C | B | C | E | D |
| Milk Show | D | B | B | D | D |
| Sex | B | D | B | C | E |

## In game

The manual offer under **Hey there!** keeps opening A and promises breastfeeding. Find Patron and Work Here can choose other services for NPCs. The automatic player route varies the opening and keeps the breastfeeding service.

[PatronLines.cs](../../tools/patron-encounter-builder/PatronLines.cs) contains the final pools, including paid openings, the paid breastfeeding farewell and complimentary alternatives. The prices and service are chosen before Skyrim draws a line. An invitation that already mentioned payment uses the unpriced opening.

Run `python tools/test_patron_lines.py` to check the built plugins. Each scene reply passes its own line to the player subtitle and voice fallback.

## Unused paired joke

This exchange depends on a specific question, so it stays outside the independent draws.

**Patron** — Did I really call out all Nine Divines?

**Milk Maid** — Only eight, darling. We'd better go again for Talos!
