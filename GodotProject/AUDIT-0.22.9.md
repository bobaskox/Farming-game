# Alpha 0.22.9 – stage 10 audit

Stage 9 baseline passed GitHub Actions. This patch hardens crop-save types, removes the redundant rainy-day bed refresh, avoids allocating seasonal lighting palettes every frame, and hides meadow flower patches in autumn/winter. All approved crop parameters and prices remain unchanged.

## Test coverage
- Existing crop, animal, tool, construction, inventory, trade, save migration, navigation, world rebuild, and browser regression checks.
- New 360-dawn mixed farm fixture: all crop types; seasonal planting, watering, manure, harvests, seed orders and feed orders; cellar transfers and winter sales; daily exact crop conservation and shipment settlement; annual actual file save/reload; livestock winter production.
- Invalid crop field type rejection.

## Limits and balance
This is a deterministic integration fixture for care and illness, not a human playthrough or device benchmark. Existing separate illness and breeding tests remain in the suite. A real mobile performance test and visual inspection are still required. No new economy numbers are introduced. A farmer may buy carrots before winter, store them and sell them for a seasonal premium; same-season winter purchase/resale remains unprofitable. No change to animal feed prices or breeding parameters.
