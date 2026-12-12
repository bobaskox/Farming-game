extends RefCounted
# Stable compatibility facade for existing annual beds, UI and saves.
const Base = preload("res://Content/Halfling/Crops.gd")
const CARROT_GROWTH := Base.CARROT_GROWTH
const CARROT_YIELD := Base.CARROT_YIELD
const FERTILIZED_CARROT_YIELD := Base.FERTILIZED_CARROT_YIELD
const WHEAT_GROWTH := Base.WHEAT_GROWTH
const WHEAT_YIELD := Base.WHEAT_YIELD
const WHEAT_PRICE := Base.WHEAT_PRICE
const WHEAT_SEED_PRICE := Base.WHEAT_SEED_PRICE
const CROPS := Base.CROPS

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


static func max_harvests(crop: String) -> int:
	return int(rules(crop).get("max_harvests", 1))

static func regrowth_days(crop: String) -> int:
	return int(rules(crop).get("regrowth_days", 0))

static func footprint(crop: String) -> int:
	return int(rules(crop).get("footprint",1))

static func in_season(crop: String, season: int) -> bool:
	return season in rules(crop).get("seasons",[])

# Season 4 is the pre-seasonal base-price quote, used only for old pending shipments.
static func product_price(product: String, season: int) -> int:
	for crop in CROPS:
		var config: Dictionary=CROPS[crop]
		if config.product_key==product:
			return int(config.season_prices[season]) if season>=0 and season<4 else int(config.sale_price)
	return 0
