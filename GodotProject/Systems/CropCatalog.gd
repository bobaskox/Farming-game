extends RefCounted
# Single source of crop rules. Only crops with full shop, inventory and
# rendering support belong in this catalog.
const CARROT_GROWTH := 6
const CARROT_YIELD := 3
const FERTILIZED_CARROT_YIELD := 5
const WHEAT_GROWTH := 8
const WHEAT_YIELD := 8
const WHEAT_PRICE := 2
const WHEAT_SEED_PRICE := 3

# regrowth_days and max_harvests control repeated harvests; footprint is the number of grid cells.
const CROPS := {
	"carrot": {
		"season_prices": [5,5,5,8],
		"seasons": [0,1,2],
		"growth_days": CARROT_GROWTH, "yield": CARROT_YIELD,
		"fertilized_yield": FERTILIZED_CARROT_YIELD, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand",
		"seed_key": "seeds", "product_key": "carrots", "seed_icon": "carrot_seed",
		"seed_price": 2, "sale_price": 5, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Carrots planted. Water for 6 growing days."
	},
	"wheat": {
		"season_prices": [2,2,3,3],
		"seasons": [0,1],
		"growth_days": WHEAT_GROWTH, "yield": WHEAT_YIELD,
		"fertilized_yield": WHEAT_YIELD, "water": false,
		"fertilizer_cost": 0, "harvest_kind": "sickle",
		"seed_key": "wheat_seeds", "product_key": "wheat", "seed_icon": "wheat_seed",
		"seed_price": WHEAT_SEED_PRICE, "sale_price": WHEAT_PRICE, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Wheat planted. Grows in 8 days without watering."
	},
	"potato": {
		"season_prices": [8,8,8,12],
		"seasons": [0,1,2],
		"growth_days": 10, "yield": 4, "fertilized_yield": 6, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand", "seed_key": "potato_seeds",
		"product_key": "potatoes", "seed_icon": "potato_seed", "seed_price": 5,
		"sale_price": 8, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Potatoes planted. Water for 10 growing days."
	},
	"cabbage": {
		"season_prices": [30,40,30,45],
		"seasons": [0,2],
		"growth_days": 12, "yield": 1, "fertilized_yield": 2, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand", "seed_key": "cabbage_seeds",
		"product_key": "cabbages", "seed_icon": "cabbage_seed", "seed_price": 7,
		"sale_price": 30, "regrowth_days": 0, "max_harvests": 1, "footprint": 1,
		"plant_notice": "Cabbages planted. Water for 12 growing days."
	},
	"cucumber": {
		"season_prices": [6,4,6,8],
		"seasons": [1],
		"growth_days": 10, "yield": 4, "fertilized_yield": 6, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand", "seed_key": "cucumber_seeds",
		"product_key": "cucumbers", "seed_icon": "cucumber_seed", "seed_price": 18,
		"sale_price": 4, "regrowth_days": 3, "max_harvests": 5, "footprint": 1,
		"plant_notice": "Cucumber planted. First harvest after 10 watered days."
	},
	"strawberry": {
		"season_prices": [5,5,7,9],
		"seasons": [0,1],
		"growth_days": 12, "yield": 4, "fertilized_yield": 6, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand", "seed_key": "strawberry_seeds",
		"product_key": "strawberries", "seed_icon": "strawberry_seed", "seed_price": 18,
		"sale_price": 5, "regrowth_days": 4, "max_harvests": 4, "footprint": 1,
		"plant_notice": "Strawberry planted. First harvest after 12 watered days."
	},
	"tomato": {
		"season_prices": [7,5,7,9],
		"seasons": [1],
		"growth_days": 9, "yield": 3, "fertilized_yield": 5, "water": true,
		"fertilizer_cost": 1, "harvest_kind": "hand", "seed_key": "tomato_seeds",
		"product_key": "tomatoes", "seed_icon": "tomato_seed", "seed_price": 15,
		"sale_price": 5, "regrowth_days": 3, "max_harvests": 4, "footprint": 1,
		"plant_notice": "Tomato planted. First harvest after 9 watered days."
	},
	"pumpkin": {
		"season_prices": [100,80,80,120],
		"seasons": [1,2],
		"growth_days": 14, "yield": 1, "fertilized_yield": 2, "water": true,
		"fertilizer_cost": 2, "harvest_kind": "hand", "seed_key": "pumpkin_seeds",
		"product_key": "pumpkins", "seed_icon": "pumpkin_seed", "seed_price": 20,
		"sale_price": 80, "regrowth_days": 0, "max_harvests": 1, "footprint": 2,
		"plant_notice": "Pumpkin planted on two plots. Water for 14 growing days."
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
