# Insect Bites: Messages and Repellent

Add-on for Project Zomboid Build 42, single player. For the map mods **Isolated Isle** (Workshop 3683274299), **Restless Waters** (3807554391)
and **Lost Province** (3815128534) by Oppolla, whose insects bite and sting without saying so. Version 0.5, **in testing**: checked in the game's own
engine, not much in play yet. English and French.

It is not made by the author of the maps, contains none of their files and changes none of them. Without one of the maps the insects,
and so the messages and the right-click options, are not there.

## Install
Needs Build 42.22 or later. Choose Code > Download ZIP on GitHub, copy the folder `InsectFeedback` into `%USERPROFILE%\Zomboid\mods`,
and enable the mod for your save.

## What it does
- **Messages:** which insect got you and where ("Mosquito bite: Left Forearm"), when protection starts and when it wears off.
- **Insect Repellent**, the game's own item, now works: right-click it. Each dose keeps insects away for 6 hours; a full can holds 20.
- **Herbs:** crush one fresh herb in any mortar (Medical recipes) and rub the pulp on your skin. Some also work as they are.
  Crushing takes knowledge: the Herbalist or Bushcrafter trait, being a park ranger, or the magazine Wilderness Survival. Rubbing on does not.
- **Clothes** block bites at the strength the maps intended. In the current game version they had stopped doing so.

| Herb | Pulp | Straight from the plant |
|---|---|---|
| Thyme, oregano | 3 hours | - |
| Lemongrass, basil | 2 hours | 1 hour |
| Rosemary | 2 hours | - |
| Mint | 1 hour | 30 minutes |
| Lavender | 30 minutes | 30 minutes |

Doses do not add up: a new one only replaces what is left. Pulp does not spoil, like the game's poultices. Rotten and dried herbs do not work.

## Known limits
- The spot named is the one the game really injures. The maps number body parts differently from the game, so it can look odd: their "head" is the left hand.
- Some clothes are missing from the maps' protection list and block nothing: dresses, suit jackets, skinny trousers, dungarees, bulletproof vests,
  a padded jacket with the hood up. A poncho or hoodie with the hood up and the hazmat suit protect the head only.
- Repellent does not stop stable flies inside barns, sheds and fishing storage.

## How it works
All three maps ship the same `Insects/BitingInsectsSystem.lua`. Its functions are wrapped when the game starts and keep doing the work.

- Protection is `modData.insectRepellentTime`, in world age hours. The maps' script already checked it, but nothing ever set it.
- Their script looks worn items up by the old text name of the slot, while the game now returns `ItemBodyLocation` objects.
  `InsectFeedback_Clothes.lua` hands their function the names it expects, so their own numbers are used.
- The pulp recipes have the game's `Herbalist` recipe as `MetaRecipe`, so the game itself decides who knows them.
- All durations are in `source/lua/shared/InsectFeedback/InsectFeedback_Core.lua`.

## Building
- `tools\pack.py` builds `InsectFeedback` from `source` and checks that every text exists in both languages.
- Test (about 20 s, all three maps at once, no graphics, no saves): `test\run.ps1`. It runs only on the author's PC: it uses fixed paths and
  borrows its harness from two other projects that are not in this repository.

## License
MIT, see `LICENSE`.
