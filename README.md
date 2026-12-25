# Mistria Extra Bag

A second bag with 28 slots for Fields of Mistria. When your own slots are full, new items go into it instead of staying on the ground.

Made for game version **1.0.9**. This is an early version: tested outside the game, not yet played through.

Open it with the pouch button to the left of the hotbar, or press **B**. The small number shows how many slots are in use.

## How it works

- Your own slots always fill first. The extra bag only catches what doesn't fit.
- Crafting, quests and requests count what's in the extra bag too, and use your own items first.
- To hold, gift, plant or eat something, or put it in a chest or donation box, move it to your own slots first. Drag it, or hold SHIFT and click.
- The game's own bag upgrades work as usual.
- While you're in a chest or on the inventory page, nothing goes into the extra bag by itself.

## Your items and your saves

- The mod never changes your save. The bag is kept in `mod_data\extrabag\saves`, next to your saves folder, with one file for each save. Loading an older save brings back the bag as it was then.
- **Before you remove the mod, empty the extra bag.** Items left inside can't be reached without it.
- If you copy a save to another computer, copy the `mod_data` folder too. Steam Cloud may not include it.

## Install

You need MOMI, the [Mods of Mistria Installer](https://github.com/Garethp/Mods-of-Mistria-Installer/releases), 0.19.0 Beta 1 or newer. Close the game, copy the `extrabag` folder into the `mods` folder in the game's folder, and run MOMI. Keep the name `extrabag`.

The key is in `mod_data\extrabag\extrabag.json`. Change it with the game closed.
