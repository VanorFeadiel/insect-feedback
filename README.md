# Knox Country Annoying Insects

Mods for Project Zomboid Build 42, single player: biting insects, ticks and chiggers for Knox Country, where and when Kentucky has them.
**In testing:** checked in the game's own engine, not in play yet. English and French.

| Mod | Version | ID | Turn it on |
|---|---|---|---|
| Knox Country Annoying Insects | 0.3 | `KnoxInsects` | always |
| Knox Country Annoying Insects - Acadian Odyssey addon | 0.7 | `InsectFeedback` | also, for Isolated Isle, Restless Waters and Lost Province. It works by itself when one of these maps is on and does nothing on others |
| Knox Country Annoying Insects: Cleanup | 1.2 | `KnoxInsectsCleanup` | instead of the others, once, to take them out of a save |

The add-on was a mod of its own up to version 0.6, "Insect Bites: Messages and Repellent". Its repellent, herbs and messages are now in the main mod, which it needs.

## Install
Needs Build 42.22 or later. Choose Code > Download ZIP on GitHub, copy the folders inside `mods` into `%USERPROFILE%\Zomboid\mods`, and turn the mods on for your save.
If you have version 0.6 or older of `InsectFeedback`, delete that folder first.

## Who bites
| | Season | Where | |
|---|---|---|---|
| Ticks | March to September | walking in forest, brush, farmland | silent: right-click the ground at your feet, or tweezers, to check yourself |
| Chiggers | April to October, most in May and August | the same | itchy welts 6 to 18 hours later, for three days |
| Mosquitoes | April to October | anywhere outdoors, most near water, at dusk and dawn | |
| Deer and horse flies | May to August (horse flies into September) | woods and fields, by day | painful |
| Black flies | April and May | near water only | |
| Yellowjackets | June to October | anywhere outdoors | rare, painful |

Flying insects stay away in rain, near a fire, indoors and below 10 °C. On Isolated Isle, Restless Waters and Lost Province the maps' own flying insects take their place, and only ticks and chiggers are added.

- **Clothes** count exactly where they cover you (a T-shirt leaves the forearms bare), by warmth and scratch defense, except where they have an open hole. Ticks and chiggers climb on at
  the shoes and lower legs, so trousers and boots stop most of them.
- **Tick fever:** no risk if the tick is out within 12 hours, 5 % then, rising to 35 % after three days; fingers add 3 %. It starts 3 to 6 days after the bite and lasts a week, or about
  two and a half days with one antibiotic a day. It uses the game's own fever value, which the base game leaves unused: sickness up to level 2 of 4 (slower healing, carrying a little less, much worse foraging)
  and a body temperature about 1.2 °C higher. No health loss of its own, never the zombie infection. Food or corpse sickness does not add up with it.
- **Sandbox settings:** how often they bite (0 to 300 %), tick fever on or off.

## Against them
- **Insect Repellent**, the game's own item, now works: right-click it. Each dose keeps insects away for 6 hours; a full can holds 20.
- **Herbs:** crush one fresh herb in any mortar (Medical recipes) and rub the pulp on your skin. Some also work as they are.
  Crushing takes knowledge: the Herbalist or Bushcrafter trait, being a park ranger, or the magazine Wilderness Survival. Rubbing on does not.

| Herb | Pulp | Straight from the plant |
|---|---|---|
| Thyme, oregano | 3 hours | - |
| Lemongrass, basil | 2 hours | 1 hour |
| Rosemary | 2 hours | - |
| Mint | 1 hour | 30 minutes |
| Lavender | 30 minutes | 30 minutes |

Doses do not add up: a new one only replaces what is left. Pulp does not spoil, like the game's poultices. Rotten and dried herbs do not work.

## Measured
An average day, 8:00 to 18:00 outdoors in the forest, half of it walking, no repellent, in T-shirt, trousers and boots: about 7 bites in May, 17 in July, 5 in September, and a tick every
second day in summer. Without any healing that costs 5 health out of 100 in July; with normal healing under 1.

Overheating with a fever at its peak, rested, fed and not thirsty (`test\run.ps1 -Parts heat`): resting or walking never passes 39 °C (level 2: slower walking and fighting), even
at 37 °C in a jacket. Heavy work does, in a T-shirt, trousers and boots only in air of 37 °C (after 21 minutes instead of 79), in a shirt and jacket from 27 °C (24 instead of 113).

## The Acadian Odyssey add-on
For the maps **Isolated Isle** (Workshop 3683274299), **Restless Waters** (3807554391) and **Lost Province** (3815128534) by Oppolla, whose insects bite and sting without saying so.
It is not made by the author of the maps, contains none of their files and changes none of them. On other maps it does nothing.

On these maps their own insects take the place of the main mod's flying insects; the main mod still adds ticks and chiggers. This add-on makes the maps' insects:
- **say so:** which insect got you and where ("Mosquito bite: Left Forearm");
- **bite where they should:** black flies and midges on the head and neck, deer flies, horse flies and yellowjackets on the arms and torso, stable flies on the legs and feet, mosquitoes anywhere,
  most of all behind the ears;
- **stopped by clothes** at the strength the maps intended, which had stopped working in the current game version. A garment with a **hole** where the insect bites is no help there; a **patch** closes it.

Without the add-on the maps' insects still bite, silently, and repellent and herbs still work against them.

### Known limits
- A garment protects its whole area (head, upper body or legs) as in the maps: a T-shirt also counts for bare forearms. Holes are checked at the exact spot.
- Some clothes are missing from the maps' protection list and block nothing: dresses, suit jackets, skinny trousers, dungarees, bulletproof vests,
  a padded jacket with the hood up. A poncho or hoodie with the hood up and the hazmat suit protect the head only.
- Repellent does not stop stable flies inside barns, sheds and fishing storage.

### What bites cost there
Ten hours (8:00 to 18:00) standing outdoors in the deepest woods without repellent, average of 60 simulated days, days of 90 minutes. Bites on the head and neck count
for more health than the hand and arm bites of version 0.5.

| Clothes | Month | Bites | Health lost if nothing heals (0.5 before) |
|---|---|---|---|
| T-shirt, trousers, boots | May | 94 | 44 (10) |
| T-shirt, trousers, boots | July | 57 | 23 (8) |
| Cap, shirt, jacket, trousers, boots | May | 50 | 25 (4) |
| Cap, shirt, jacket, trousers, boots | July | 25 | 12 (2) |

A fed and rested character heals as fast as that: health stayed above 99 out of 100. It matters when healing is slowed or stopped, such as by hunger or sickness.

### How it works
All three maps ship the same `Insects/BitingInsectsSystem.lua`. Its functions are wrapped when the game starts and keep doing the work.

- Their script looks worn items up by the old text name of the slot, while the game now returns `ItemBodyLocation` objects.
  `InsectFeedback_Clothes.lua` hands their function the names it expects, so their own numbers are used.
- Their script numbers body parts differently from the game (its 0 is the head, the game's 0 is the left hand). `InsectFeedback_Bites.lua` picks the spot
  from their part names and weights before the clothes are checked, and the mosquito's from the main mod's list.

## Taking the mod out
The game saves the fever value with the character and never lowers it by itself. The mod clears it when you quit from the pause menu, but not when the game closes in another way during a fever
(the window's X, a crash). **Knox Country Annoying Insects: Cleanup** (`KnoxInsectsCleanup`), a separate mod, takes care of it:
1. Turn Knox Country Annoying Insects and its Acadian Odyssey addon off and the Cleanup on. The mod list does not allow both.
2. Load the save and wait for the message, a few seconds. It ends the fever and removes all that the mod stored with the character, and nothing else.
3. Quit and turn the Cleanup off.

## Building
`tools\pack.py` builds the folder `mods` from `source`. `test\run.ps1` (about a minute) builds and tests everything in the game's engine, without graphics or saves. It runs only on the
author's PC: it uses fixed paths and borrows its harness from two other projects that are not in this repository. Files and items called InsectFeedback in the main mod come from when that was a mod
of its own; the names stay so that saves keep their items.

All numbers are in `source/KnoxInsects/lua/shared/KnoxInsects/KnoxInsects_Core.lua`, those of repellent and herbs in `InsectFeedback_Core.lua`. Seasons of ticks and habits of chiggers: University of Kentucky Entomology, ENTFACT-618 and 630; the other seasons are estimates.

## License
MIT, see `LICENSE`.
