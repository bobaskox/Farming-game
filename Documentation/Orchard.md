# Orchard — development stage 4
Source: Greenhill_Farm_Sadownictwo.md; 28-day seasons from Alpha 0.35 override the older 30-day calendar.
- Hills only. Existing construction service handles kind 14, 300/600/1000 G, 2/3/4 full work days.
- Stable fixed slots: 14/24/34; trees 2/3/4 per species and bushes 2/4/6 per species.
- Reserved northeastern ground replaces decorative orchard trees only after construction. Location and spacing are technical layout choices, subject to physical-device review.
- Old saves default to level zero, Hills sandbox starts fully expanded. No other profiles change.
- Approach an unlocked slot and Use to see its species, price and seasons. Purchases charge once and reserve that stable ID. A marker changes to a provisional sapling at the next dawn, even in winter; no growth on delivery. Sparse plant records are saved; older saves default to empty slots.
- Juvenile growth uses completed watered days and the common perennial lifecycle; rain waters young plants, winter pauses growth, mature plants require no water. Existing watering-can tier/radius limits apply. Fertilizer costs four manure for trees and one for bushes once per year before first harvest, with spring reset. The same lifecycle advances fruit progress, with annual tree/bush limits, plum continuity, and expiry outside fruit seasons.
- Temporary plant visuals reflect size, dormancy, watering and fertilizer. Hand harvesting runs for 0.65 seconds, checks backpack space for the whole batch both before and at completion, and stores fruit with stable registry keys and 20-item stacks. Ready fruit is shown in temporary models, disappears after harvest, and has distinct provisional icons. Trade, cellar routing, removal, final species models and the book remain future stages.
- Keep this branch off main until complete playable orchard and regression checks.
