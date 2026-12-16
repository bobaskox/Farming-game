extends RefCounted

const CropCatalog = preload("res://Systems/CropCatalog.gd")
const Orchard=preload("res://Content/Halfling/Orchard.gd")

const DEFINITIONS := [
	{"key": "seeds", "name": "Carrot seeds", "icon": "carrot_seed", "category": "seed", "stack": 20, "stores": ["bag", "pantry", "orders", "deliveries"], "crop": "carrot", "uses": ["sow"]},
	{"key": "carrots", "name": "Carrots", "icon": "carrot", "category": "crop", "stack": 20, "stores": ["bag", "pantry", "orders", "deliveries", "cellar", "shipment"], "crop": "carrot", "uses": ["ship"], "buy": 7, "buy_seasons": [7, 7, 7, 9]},
	{"key": "feed", "name": "Feed", "icon": "feed_sack", "category": "feed", "stack": 20, "stores": ["bag", "pantry", "orders", "deliveries", "mill"], "uses": ["animal care"], "buy": 2},
	{"key": "wheat_seeds", "name": "Wheat seeds", "icon": "wheat_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "wheat", "uses": ["sow"]},
	{"key": "wheat", "name": "Wheat", "icon": "wheat", "category": "crop", "stack": 20, "stores": ["bag", "pantry", "orders", "deliveries", "cellar", "shipment"], "crop": "wheat", "uses": ["ship", "grind"], "buy": 3},
	{"key": "egg_0", "name": "Regular eggs", "icon": "egg", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 4, "egg_grade": 0},
	{"key": "egg_1", "name": "Good eggs", "icon": "egg_good", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 5, "egg_grade": 1},
	{"key": "egg_2", "name": "High quality eggs", "icon": "egg_high", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 6, "egg_grade": 2},
	{"key": "egg_3", "name": "Excellent eggs", "icon": "egg_excellent", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 8, "egg_grade": 3},
	{"key": "manure", "name": "Fertilizer", "icon": "manure", "category": "fertilizer", "stack": 20, "stores": ["bag", "resource_chest"], "uses": ["fertilize crops"]},
	{"key": "truffles", "name": "Truffles", "icon": "truffle", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 20},
	{"key": "wood", "name": "Wood", "icon": "wood", "category": "wood", "stack": 20, "stores": ["bag", "resource_chest"], "uses": ["store"]},
	{"key": "stone", "name": "Stone", "icon": "stone", "category": "stone", "stack": 20, "stores": ["bag", "resource_chest"], "uses": ["store"]},
	{"key": "fiber", "name": "Plant fiber", "icon": "fiber", "category": "fiber", "stack": 20, "stores": ["bag", "resource_chest"], "uses": ["store"]},
	{"key": "pig_medicine", "name": "Pig medicine", "icon": "medicine", "category": "medicine", "stack": 20, "stores": ["bag", "orders", "deliveries", "resource_chest"], "uses": ["treat pig"], "buy": 30},
	{"key": "poultry_medicine", "name": "Poultry medicine", "icon": "medicine", "category": "medicine", "stack": 20, "stores": ["bag", "orders", "deliveries", "resource_chest"], "uses": ["treat poultry"], "buy": 15},
	{"key": "flour", "name": "Flour", "icon": "flour", "category": "processed", "stack": 20, "stores": ["bag", "shipment", "mill"], "uses": ["ship"], "sell": 3},
	{"key": "milk", "name": "Milk", "icon": "milk", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 20},
	{"key": "cow_medicine", "name": "Cow medicine", "icon": "medicine", "category": "medicine", "stack": 20, "stores": ["bag", "orders", "deliveries", "resource_chest"], "uses": ["treat cow"], "buy": 50},
	{"key": "wool", "name": "Wool", "icon": "wool", "category": "animal_product", "stack": 20, "stores": ["bag", "shipment"], "uses": ["ship"], "sell": 30},
	{"key": "sheep_medicine", "name": "Sheep medicine", "icon": "medicine", "category": "medicine", "stack": 20, "stores": ["bag", "orders", "deliveries", "resource_chest"], "uses": ["treat sheep"], "buy": 30},
	{"key": "potato_seeds", "name": "Potato seeds", "icon": "potato_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "potato", "uses": ["sow"]},
	{"key": "potatoes", "name": "Potatoes", "icon": "potato", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "potato", "uses": ["ship"]},
	{"key": "cabbage_seeds", "name": "Cabbage seeds", "icon": "cabbage_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "cabbage", "uses": ["sow"]},
	{"key": "cabbages", "name": "Cabbages", "icon": "cabbage", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "cabbage", "uses": ["ship"]},
	{"key": "cucumber_seeds", "name": "Cucumber seeds", "icon": "cucumber_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "cucumber", "uses": ["sow"]},
	{"key": "cucumbers", "name": "Cucumbers", "icon": "cucumber", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "cucumber", "uses": ["ship"]},
	{"key": "strawberry_seeds", "name": "Strawberry seeds", "icon": "strawberry_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "strawberry", "uses": ["sow"]},
	{"key": "strawberries", "name": "Strawberries", "icon": "strawberry", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "strawberry", "uses": ["ship"]},
	{"key": "tomato_seeds", "name": "Tomato seeds", "icon": "tomato_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "tomato", "uses": ["sow"]},
	{"key": "tomatoes", "name": "Tomatoes", "icon": "tomato", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "tomato", "uses": ["ship"]},
	{"key": "pumpkin_seeds", "name": "Pumpkin seeds", "icon": "pumpkin_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "pumpkin", "uses": ["sow"]},
	{"key": "pumpkins", "name": "Pumpkins", "icon": "pumpkin", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "pumpkin", "uses": ["ship"]},
	{"key": "onion_seeds", "name": "Onion seeds", "icon": "onion_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "onion", "uses": ["sow"]},
	{"key": "onions", "name": "Onions", "icon": "onion", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "onion", "uses": ["ship"]},
	{"key": "radish_seeds", "name": "Radish seeds", "icon": "radish_seed", "category": "seed", "stack": 20, "stores": ["bag", "orders", "deliveries"], "crop": "radish", "uses": ["sow"]},
	{"key": "radishes", "name": "Radishes", "icon": "radish", "category": "crop", "stack": 20, "stores": ["bag", "cellar", "shipment"], "crop": "radish", "uses": ["ship"]},
	{"key": "hoe", "name": "Hoe", "icon": "hoe", "category": "tool", "stack": 1, "stores": ["equipment"]},
	{"key": "watering_can", "name": "Watering can", "icon": "can", "category": "tool", "stack": 1, "stores": ["equipment"]},
	{"key": "sickle", "name": "Sickle", "icon": "sickle", "category": "tool", "stack": 1, "stores": ["equipment"]},
	{"key": "axe", "name": "Axe", "icon": "axe", "category": "tool", "stack": 1, "stores": ["equipment"]},
	{"key": "pickaxe", "name": "Pickaxe", "icon": "pickaxe", "category": "tool", "stack": 1, "stores": ["equipment"]},
	{"key": "milk_pail", "name": "Milk pail", "icon": "milk_pail", "category": "tool", "stack": 1, "stores": ["equipment"], "buy": 150},
	{"key": "shears", "name": "Shears", "icon": "shears", "category": "tool", "stack": 1, "stores": ["equipment"], "buy": 100}
]

static func definitions() -> Array:
	var result := DEFINITIONS.duplicate(true)
	for item in result:
		if not item.has("crop"): continue
		var crop: Dictionary = CropCatalog.rules(item.crop)
		if item.category == "seed":
			item.buy = crop.seed_price
		else:
			item.sell = crop.sale_price
			item.season_prices = crop.season_prices
	for species in Orchard.TREES+Orchard.BUSHES:
		var prices:Array=Orchard.rules(species).season_prices
		result.append({"key":species,"name":str(species).capitalize(),"icon":species,"category":"fruit","stack":20,"stores":["bag","cellar","shipment"],"sell":prices[0],"season_prices":prices})
	return result
