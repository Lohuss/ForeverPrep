# Calculation rules and evidence

## Data boundary

The shipped ForeverPrep 2.4.0 Data.lua, Core.lua slot warnings and Recipes.lua are the baseline for interface 16001. Rules.lua transcribes numerical effects separately from English notes. Review the matching key, duration, exclusion channel, recipe, tests and new in-game tooltip together after each patch. Prefer a learned recipe over the bundled fallback. No online requests run in WoW.

- [Grizzly](https://warcraft.wiki.gg/wiki/Elixir_of_the_Grizzly) confirms 25 Strength and two percentage points of crit. [Phalanx](https://warcraft.wiki.gg/wiki/Elixir_of_the_Phalanx) gives 400 health, 500 armor and a historical duration of 30 minutes before the duration change. Its December 11 Sungrass change matters for old learned recipes. There is no bundled Phalanx recipe. Rescan Alchemy after updates.
- The model follows local conflicts for the shared two-point elixir crit bonus, Agility, intellect, spirit, health regeneration and the armor lock. General and school spell damage use independent slots. Raid composition represents assumed class buffs. Aura matches are informational. Independent sources like food and flasks add. Each hand has one temporary effect. Enable off-hand only with an eligible weapon. Weapon type and actual weapon enchant identity require manual checks.
- User-specified compatibility examples are regression expectations. Untested stacking, durations, oil charges and cooldowns are estimates. No Classic Era or TBC dataset was imported.


- [Blizzard's Forever hotfix log](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-18-2026) extends 30-minute stat elixirs to one hour. The planner uses 60 minutes for Phalanx and the bundled recipes use two Gromsblood for Grizzly and three Dreamfoil each for Owl and Sages. Rescan learned recipes after a patch.

## Scoring and coverage

Stats compares selected preparation totals with compatible maxima under current raid, zone and weapon settings. Each tick is a distinct achievable sum after slot locks and shared channels. Timed combat items are excluded. Individual maxima may conflict across stats.

Indicators show the minimum count of each source type across all combinations meeting or exceeding that stat target, independent of price. At +209 Spell Damage, a flask (+150) and elixir (+35) need either oil (+24) or food (+28). At +213 food becomes mandatory. At +237 all four are required.

### Compatible maxima with all catalog options enabled

| Stat | Best | Stat | Best |
| --- | ---: | --- | ---: |
| AP | 80 | Agility | 70 |
| Armor | 500 | Dodge / parry reduction | 2% |
| Crit | 9% | Fire | 40 |
| Frost | 15 | HP5 | 20 |
| Haste | 2% | Healing Power | 108 |
| Health | 1600 | Hit | 2% |
| Holy | 40 | Intellect | 75 |
| MP5 | 30 | Mana | 2000 |
| Nature | 40 | Resistance | 25 |
| Shadow | 40 | Spell Damage | 237 |
| Spirit | 95 | Stamina | 124 |
| Strength | 75 | Weapon Damage | 16 |

A point is a user-defined preference, not simulated DPS. Retribution emphasizes physical offense and Holy damage. Protection emphasizes armor, stamina and spell damage. Threat adds its weight to Holy and half to Spell. Mitigation adds 0.05 times its weight to Armor and Health and 0.5 times to Stamina. These are editable heuristics. Spell and healing templates are starting points for other specs. For WoWSims, enter comparable EP values by hand, after checking the level, rating conversions and units. There is no verified cross-version import format.

Each slot allows one choice. Shared channels keep the strongest amount. General spell and Holy bonuses are separate. Phalanx reserves armor regardless of input order. Raid buffs can suppress individual channels. Timed bonuses are averaged over the configured fight. Combat groups model one choice per potion, rune or explosive cooldown. Unsupported utility effects, restoration amounts, poisons, pets, custom items and proc damage are not assigned invented scores. The original tracking workflow remains available for them.

The solver builds a cost/score frontier by slot. A state retains only overlaps and locks that can influence later choices. A cheaper state with an equal or better score can discard a more expensive one with the same future effects. Economy and Balanced target 60% and 90% of maximum priced score. These are score targets. Every price is a result of the selected quantities and local quotes. The frontier is exact for the modeled additive per-row costs, not a simulator of every possible use sequence. Shared hands can change final recipe rounding. Scores and costs for the selected kit are recomputed after choosing a plan.

## Live minimum in Stats

Each slider stores its target by class and specialization. Its positions are the sorted, distinct positive bonuses available from eligible preparation items plus zero. A 1% critical strike tier is available from Grilled Squid (13928). See the [Forever simulator's consumable notes](https://github.com/wowsims/forever/blob/master/docs/consumables.md). Combat potions and inferred secondary bonuses are excluded. Raid buffs, encounter settings, class restrictions and off-hand eligibility determine which providers are available.

Each positive goal requires a compatible total meeting or exceeding its threshold. A single item may meet several goals. The search tries the goal with the fewest compatible candidates first. It reserves occupied slots and locks, and discards more expensive prefixes with equivalent remaining choices. Ties favor fewer items. Score weights do not influence this minimum. A slider value can be individually attainable but incompatible with another target. The interface reports conflicts instead of silently lowering the request.

Prices are in copper for one simultaneous application of all selected effects, before inventory. Compare direct purchase with complete crafting or turn-in batches. Multiple applications of the same oil share a container when charges permit. A partial market compares priced options only. If every legal solution needs a missing quote, no total is shown. With no targets the answer is always zero. Items, Plans and Shopping retain the separate raid calculation with quantities, stock and wipes.

The preview changes only the desired bonuses. Apply kit updates the current catalog slots outside combat, marks the active profile dirty and preserves saved snapshots. Undo is session-local. A target of zero does not forbid an incidental stat.

## Timing, prices and shopping

- Divide raid time into equal segments between wipes, rounding each segment up to whole durations. Flasks persist. Oil containers default to five applications. Remaining partial charges in bags are not inferred. Combat uses assume evenly spaced attempts, 120 seconds for potions and runes and 300 for sapper charges. An explicit catalog cooldown overrides these defaults. Utility items use saved targets.
- Price lookup uses the existing local adapter. Coverage records up to 14 changed quotes per item, realm and faction and uses the latest Auctionator price for a same-day scan or a recent undated quote. The seven-day median is a fallback for older or missing quotes. The last observation appears separately. Where provided, Auctionator v1 GetAuctionAgeByItemID supplies an age in days. An age of seven days or more excludes that quote. Older clients may only expose a price. The local observation time cannot establish scan freshness. No private Auctionator database access or HTTP calls are used.
- Unknown values remain unknown. Unknown or blocked candidates are excluded from priced recommendations. A known recipe can supply a price independently. Shopping aggregates quantities, subtracts owned items, rounds missing batches up and deducts shared materials once. Craft comparisons assume accessible recipes and ignore labor. Farm, vendor and quest sources are labeled separately. Auctionator receives only positive auction deficits on user request. No purchase occurs.
- For a new patch, compare the affected Data.lua item, Rules.lua channels, Recipes.lua material amounts and learned recipe. Recheck the duration, death behavior and stacking in game, then add a regression case before changing a rule.
