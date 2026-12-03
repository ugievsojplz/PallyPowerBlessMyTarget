# PallyPower Bless My Target

A small companion to [PallyPower](https://www.curseforge.com/wow/addons/pally-power) for paladins. Press one key and it casts the blessing PallyPower assigns **you** for that player's class, on the player you're pointing at.

**Download:** [PallyPower Bless My Target on CurseForge](https://www.curseforge.com/wow/addons/pallypower-bless-my-target). Bugs and ideas: [GitHub issues](https://github.com/ugievsojplz/PallyPowerBlessMyTarget/issues).

PallyPower's own buttons bless a class or a person you pick from its window, and its Auto Buff key works through the whole group. Neither follows your target. This one does: re-bless the warrior who just died, or buff the mage who walked in late, without opening anything.

## Who gets the blessing

First match wins:

1. **Mouseover:** the friendly player under your mouse, in the world or on a unit frame (party/raid frames included).
2. **Target:** your target, if it's a friendly player.
3. **Target's target:** if your target is an enemy, the friendly player it's attacking.

Each step after the target can be turned off. The blessing is the one PallyPower assigns you for that player's class, or that player's own override if one is set. Below level 60 it casts the highest rank the player's level allows, the same way PallyPower does.

## Setup

1. Install it next to PallyPower.
2. **Options › Keybindings › AddOns › Bless my target (PallyPower assignment)**: pick a key.
   Or make a macro: `/click PallyPowerBlessMyTargetButton`.
3. Set up your assignments in PallyPower as usual.

## Settings

**Options › AddOns › PallyPower Bless My Target**, or `/bmt` (also `/ppbmt`).

| Command | Does |
|---|---|
| `/bmt` | Opens the settings page |
| `/bmt check` | Says what it would cast, and on whom |
| `/bmt mouseover on` / `off` | Mouseover first |
| `/bmt tot on` / `off` | Target's target when your target is hostile |

## In combat

The game doesn't let add-ons change what a button casts during combat. The button keeps its last choice (made when your target, mouseover or target's target last changed out of combat). If you press it in combat and a fresh choice would be different, chat tells you what it cast and what it would have picked.

## Requirements

PallyPower. Built for World of Warcraft Forever (interface 16001).

## License

MIT. See `LICENSE`.
