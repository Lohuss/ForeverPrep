# ForeverPrep 2.5.3

Extract ForeverPrep into _forever_/Interface/AddOns and open /prep → Buff Coverage outside combat. Keep a backup of SavedVariables before upgrading. Existing profiles remain in place. The planner stores per-character settings in ForeverPrepCharDB.coverage and never applies a suggestion over a preset.

- **Plans** compares the current build with Economy, Balanced, Maximum and other efficient combinations. Each row shows the estimated total for the raid and its weighted score. Hover for quantities. Click to preview those exact items and inspect **Items** or **Shopping**. Click **Selected plan** to return to the preset. The preview never changes saved consumables.
- **Scan all** in Buff Coverage or **Scan all + mats** in AH & Craft creates the Full Catalog list. Run it in Auctionator Shopping at the auction house, then click **Refresh** in Buff Coverage. All auctionable catalog items, custom consumables, recipe materials and turn-in materials are included once. Shift-click the AH scan button for the old preset scan. Use the scope button to switch between catalog prices and preset restocking.
- **Kit** is the estimated total value before inventory. **Missing** estimates the extra spend after inventory. A partial price is marked with a question mark. The **Buy list** button exports only the auction deficits of the displayed kit.
- **Stats** compares the strongest selected preparation item with the strongest eligible single item per stat. For example, two critical strike elixirs show 2% / 2%. A missing bonus still appears when a suitable item exists. Hover for names and prices. **Weights** keeps all editable priorities. **Items** shows owned/required, unit price, hourly cost and marginal score. Hover for conflicts, crafting, replacement and efficiency. **Alternatives** estimates a same-slot swap.
- **Settings** and **Weights** accept numbers in the right column. Press Enter to save. Zone, off-hand, engineering and elemental switches use 0 or 1. In Items, enter owned counts by item name or use Reset bags to resume inventory counts. Click Refresh after scanning.
- **Shopping** lists deficits. Buy list creates a shopping list for missing auction items only. No purchase occurs. Shopping aggregates ingredients for lower-cost recipes and turn-ins. Vendor components stay off the auction list. Use AH & Craft for the legacy workflow.
- A question mark indicates missing data. With no prices, select Current to inspect your kit. Shared aura names can indicate a buff family rather than the precise item used.

See [Calculation rules](CALCULATIONS.md) for assumptions and verification. Original instructions and credits are in README.txt.


## Validation and packaging

Run `lua5.1 tests/run.lua` or `lua5.4 tests/run.lua` from the project root. The suite needs no addon installation. Run `python3 tests/package.py` to create the installable ZIP. See [the review](REVIEW.md) for environments, assumptions and the client smoke test.
