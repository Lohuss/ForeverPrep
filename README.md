# ForeverPrep 2.5.8

Extract ForeverPrep into _forever_/Interface/AddOns and open /prep → Buff Coverage outside combat. Keep a backup of SavedVariables before upgrading. Existing profiles remain in place. The planner stores per-character settings in ForeverPrepCharDB.coverage and never applies a suggestion over a preset.

## Price a set of buffs

1. Open **Buff Coverage > Stats**. The first pair shows your selected total and the maximum compatible total. Drag or scroll to select a reachable minimum. Icons show which sources every combination reaching or exceeding that target needs for this stat, regardless of prices. Hover for names and the next threshold that requires another source. Zero skips the stat.
2. **Minimum** updates immediately using local prices for one application. All targets at zero cost 0g. The estimate ignores bag stock, planned wipes and raid length. A stronger, cheaper effect can satisfy a lower minimum. An item covering two targets is purchased once.
3. Hover over **Apply kit** to see the winning combination. Click to replace the current preparation choices in **Consumables**. **Undo** restores the previous selection. **Clear** resets the sliders without touching your items. Saved profiles and combat selections stay intact.
4. Unknown prices are excluded and flagged. If a necessary quote is missing or goals conflict, the addon keeps your current choices. Run **Scan all**, execute the list in Auctionator Shopping, then press **Refresh**.

Lower ranks share a slot with higher ranks. For a 6 MP5 target, Lesser Mageblood competes with stronger alternatives using local prices. Scan the full catalog again to fill missing quotes for newly added ranks.

### Optimize one pull

Set **Pull** (0 to 50 gold, 25 silver per wheel step, default 7 gold) and click **Calculate**. The highest weighted score within the cap wins, with cheaper kits winning ties. Only eligible elixirs and food with known prices count, once per pull regardless of inventory. Hover **Apply elixirs + food** to inspect the result. Applying replaces only those slots and keeps your flask. **Undo** restores the previous kit. Move a stat slider or clear to resume manual planning.

### Read the comparison table

Hover over a stat to compare item names, effects and unit prices. Stronger bonuses appear first in bright green. For the same bonus, lower prices come first. Redder prices indicate higher costs within the comparison. A green check means at least one in bags. A red cross means none. Manual planning quantities do not affect those icons. A question mark indicates an unavailable quote.

## Raid planning

- **Plans** compares the current build with Economy, Balanced, Maximum and other efficient combinations. The Slider kit meets manual targets at minimum price. Hover a slider for its weighted contribution. Percentages compare scores with the highest priced-option score including combat effects. Economy and Balanced seek the cheapest plans reaching 60% and 90% respectively. Each row shows the estimated total for the raid and its weighted score. Hover to compare the items. Click to preview those exact items and inspect **Items** or **Shopping**. Click **Selected plan** to return to the preset. The preview never changes saved consumables.
- **Scan all** in Buff Coverage or **Scan all + mats** in AH & Craft creates the Full Catalog list. Run it in Auctionator Shopping at the auction house, then click **Refresh** in Buff Coverage. All auctionable catalog items, custom consumables, recipe materials and turn-in materials are included once. Shift-click the AH scan button for the old preset scan. Use the scope button to switch between catalog prices and preset restocking.
- **Kit** is the estimated total value before inventory. **Missing** estimates the extra spend after inventory. A partial price is marked with a question mark. The **Buy list** button exports only the auction deficits of the displayed kit.
- **Stats** adds compatible bonuses. Two crit elixirs contribute 2% together. Grilled Squid and a main-hand Elemental Sharpening Stone bring the total to 5%. **Weights** keeps all editable priorities. **Items** shows owned/required, unit price and marginal score. Hover for the item effect, inventory indicator and unit price. **Alternatives** estimates a same-slot swap.
- **Settings** and **Weights** accept numbers in the right column. Press Enter to save. Zone, off-hand, engineering and elemental switches use 0 or 1. In Items, enter owned counts by item name or use Reset bags to resume inventory counts. Click Refresh after scanning.
- **Shopping** lists deficits. Buy list creates a shopping list for missing auction items only. No purchase occurs. Shopping aggregates ingredients for lower-cost recipes and turn-ins. Vendor components stay off the auction list. Use AH & Craft for the legacy workflow.
- A question mark indicates missing data. With no prices, select Current to inspect your kit. Shared aura names can indicate a buff family rather than the precise item used.

See [Calculation rules](CALCULATIONS.md) for assumptions and verification. Original instructions and credits are in README.txt.


## Validation and packaging

Run `lua5.1 tests/run.lua` or `lua5.4 tests/run.lua` from the project root. The suite needs no addon installation. Run `python3 tests/package.py` to create the installable ZIP. See [the review](REVIEW.md) for environments, assumptions and the client smoke test.
