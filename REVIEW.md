# ForeverPrep 2.5.1 review

The audit compared the working 2.5.0 files with the original 2.4.0 Git baseline and the Buff Coverage requirements. It covers the following areas.

| Area | Finding and correction | Verification |
| --- | --- | --- |
| Catalog and patches | Phalanx still used a 30-minute override. Three fallback recipes used outdated quantities. | Duration, catalog, recipe and cumulative bonus assertions |
| Compatibility | Phalanx depended on evaluation order. The planner used a hard-coded list of overlap keys. | Both orders, independent spell schools, shared crit, class buffs and cooldown groups |
| Optimization | Sampling 240 candidates could discard the best affordable kit. | Exact comparison against enumeration of 256 subsets across 121 copper budgets and a synthetic full-market frontier |
| Profiles | The old test checked an unrelated table. | Actual Core.lua save and load of a legacy character profile, including independent weight settings |
| Economics | Stale scans, direct-only costs and material rounding distorted totals. | Missing prices, age API failure, median, recipe batches, duplicate names, vendor exclusion and quantity export |
| UI and combat | Periodic refresh interrupted edits. Button-only mocks missed the input paths. | Frame callbacks for budget, bags, weights and combat lockout with Lua 5.1 and 5.4 |
| Localization | Lua comments and new interface strings were checked across the repository, including libraries. | English source review and language scan |

## Client verification still required

1. Back up SavedVariables, enable Lua errors and taint logging, reload with Auctionator enabled and disabled. Open every tab and restore an existing profile.
2. On the Forever client compare actual buff amounts before and after Grizzly, Mongoose, Phalanx, arcane and holy elixirs. Check a raid intellect buff, weapon effects, zone restrictions and flask persistence.
3. Inspect the shopping list after an AH scan and after changing bag stock. Check the client-specific API age units, real quantities and learned recipe yields.
4. Enter and leave combat with the window open. Check the HUD, bag events, action restrictions and taint log.

The standalone suite uses simulated frame, market, time and bag calls. It does not certify native rendering, the live game rules or protected action behavior. The API adapter uses local observations when a historical series is unavailable. Utility effects without numbers remain visible in Current and have no inferred performance value.
