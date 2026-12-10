extends RefCounted
# Single source of crop rules. Only crops with full shop, inventory and
# rendering support belong in this catalog. Stage 1 enables no new crops.
const CARROT_GROWTH := 6
const CARROT_YIELD := 3
const FERTILIZED_CARROT_YIELD := 5
const WHEAT_GROWTH := 8
const WHEAT_YIELD := 8
const WHEAT_PRICE := 2
const WHEAT_SEED_PRICE := 3

# regrowth_days, max_harvests and footprint describe future crop capabilities;
# no multi-harvest or multi-tile gameplay is activated in this stage.
const CROPS := {
	"carrot": {
		"growth_days": CARROT_GROWTH, "yield": CARROT_YIELD,
		"fertilized_yield": FERTILIZED_CARROT_YIELD, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand",
		"seed_key": "seeds", "product_key": "carrots", "seed_icon": "carrot_seed",
		"seed_price": 2, "sale_price": 5, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Carrots planted. Water for 6 growing days."
	},
	"wheat": {
		"growth_days": WHEAT_GROWTH, "yield": WHEAT_YIELD,
		"fertilized_yield": WHEAT_YIELD, "water": false,
		"fertilizer_cost": 0, "harvest_kind": "sickle",
		"seed_key": "wheat_seeds", "product_key": "wheat", "seed_icon": "wheat_seed",
		"seed_price": WHEAT_SEED_PRICE, "sale_price": WHEAT_PRICE, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Wheat planted. Grows in 8 days without watering."
	}
}

static func has_crop(crop: String) -> bool:
	return CROPS.has(crop)

static func rules(crop: String) -> Dictionary:
	return CROPS.get(crop, {})

static func growth_days(crop: String) -> int:
	# Empty beds historically use carrot maturity as a harmless fallback.
	return int(rules(crop).get("growth_days", CARROT_GROWTH))

static func requires_water(crop: String) -> bool:
	return bool(rules(crop).get("water", false))

static func fertilizer_cost(crop: String) -> int:
	return int(rules(crop).get("fertilizer_cost", 0))

static func harvest_amount(crop: String, fertilized: bool) -> int:
	return int(rules(crop).get("fertilized_yield" if fertilized else "yield", 0))
