========================================
ForeverPrep v2.5.8 — WoW: Forever Addon
========================================

INSTALL / UPGRADE
1. Replace your `World of Warcraft\_forever_\Interface\AddOns\ForeverPrep`
   folder with the `ForeverPrep` folder inside this ZIP.
2. Confirm `ForeverPrep.toc` is directly inside `AddOns\ForeverPrep\`.
3. Launch or /reload WoW: Forever. Your saved presets & profiles live in
   SavedVariables and are NEVER overwritten by addon updates!

WHAT'S NEW IN v2.5.8
- Added 28 lower ranks, including 3 and 6 MP5 Mageblood elixirs.

WHAT'S NEW IN v2.5.7
- Set a pull cap and click Calculate to optimize food and elixirs only.

WHAT'S NEW IN v2.5.6
- Compare weighted plan scores and inspect slider contributions.

WHAT'S NEW IN v2.5.5
- Stats now adds compatible bonuses and prices combinations.
- Hover a slider to see required sources and the next threshold.

WHAT'S NEW IN v2.5.4
- Use the mouse wheel or drag the sliders in Buff Coverage > Stats.
- Minimum shows the cost for one set of buffs. Clear resets the targets.
- Hover over Apply kit to preview. Click it to update Consumables. Undo restores the previous kit.
- Compare names, effects and unit prices. The check and cross use actual bag counts.

WHAT'S NEW IN v2.5.3
- Stats compares the best selected item with the best available single item.
- Hover over a stat to see sources. Unsupported stats stay in Weights only.

WHAT'S NEW IN v2.5.2
- Compare kit totals in Plans. Click a combination to preview its exact items.
- Use Scan all, run Full Catalog in Auctionator Shopping and refresh prices.
- Shift-click Scan all + mats for the preset-only price check.

WHAT'S NEW IN v2.5.1
- Open /prep > Buff Coverage to compare the current kit and priced plans.
- Use Settings to set the raid, off-hand and encounter conditions.
- See README.md and CALCULATIONS.md for the model and in-game checklist.

WHAT'S NEW IN v2.4.0
- CUSTOM IN-GAME LOGO & BRANDING:
  * Added custom transparent Alchemist's Crest addon icon (`Media\ForeverPrep_64.tga`
    & `ForeverPrep_128.tga`) for the AddOn List, Blizzard Addon Compartment,
    minimap/floating button, HUD drag handles, and `/prep` window header.
- COLLECTABLE MINIMAP BUTTON & FREE-FLOATING PLACEMENT:
  * Bundled standalone `LibDataBroker-1.1` + `LibDBIcon-1.0` so minimap icon
    collectors (OneForAll, HidingBar, MinimapButtonButton, ElvUI) automatically
    detect and collect the ForeverPrep icon.
  * In `/prep` -> `HUD Layout` -> `Addon Icon Button`, choose between:
      - `Minimap` (collectable standard minimap button)
      - `Free-Floating` (drag the crest button anywhere on screen, with
        optional position lock, size stepper, and missing-count corner badge)
      - `Hidden` (use `/prep` or the Blizzard Addon Compartment)
  * Left-Click opens `/prep`, Right-Click toggles HUD Show/Hide, Shift-Click
    syncs your Auctionator shopping list.
- HUD SHOW / HIDE COMMANDS & QUICK TOGGLE:
  * Added `/prep show` and `/prep hide` slash commands (combat-safe).
  * Added a `HUD: On / Off` button right in the `/prep` footer and on
    Right-Click of the ForeverPrep icon.
- "ALCHEMIST'S CREST" VISUAL POLISH PASS:
  * Re-themed `/prep`, Icon Picker, and AH Export popups to match the crest's
    obsidian stone, carved slate cards, antique gold borders, glowing emerald
    ready states, and warm parchment text.
  * Added a branded header with live `Buffs` & `Stock` status pills, zebra-
    striped hover rows, gold-framed zoomed item/buff icons, inline bag stock
    progress bars, and 4 HUD icon border styles (`Gold Crest`, `Clean 1px`,
    `Bold 2px`, `Minimal`) inside `HUD Layout`.

SLASH COMMANDS
  /prep                  Open/close ForeverPrep
  /prep show             Show the out-of-combat HUD
  /prep hide             Hide the out-of-combat HUD
  /prep save             Save current amounts/tweaks to active preset or profile
  /prep preset reset     Revert active preset back to stock defaults
  /prep profile <name>   Load a custom named profile (macro-friendly!)
  /prep profiles         List your custom saved profiles
  /prep check            Push Price Check AH list (full catalog + mats)
  /prep ah               Sync restock list to Auctionator
  /prep lock             Lock/unlock HUD drag handles
  /prep test             Toggle HUD preview mode
  /prep debug            Dump active player & pet aura names to chat
