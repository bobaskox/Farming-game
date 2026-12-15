extends RefCounted
# Base building operations. Integer kinds, state fields and site IDs are stable save/UI aliases.
const Animals = preload("res://Content/Halfling/Animals.gd")
const NAMES := ["","Chicken coop","Pig enclosure","Milling service","Home expansion","Coop expansion","Pen expansion","Chicken feeder","Pig feeder","Root cellar","Cowshed","Cow feeder","Sheep barn","Sheep feeder","Orchard"]
const HOUSE_PRICES := [500,1500,3000]
const HOUSE_DAYS := [2,3,5]
const COOP_PRICES := [200,500,1000]
const PIG_PEN_PRICES := [300,700,1400]
const FEEDER_PRICES := [100,250]
const PIG_FEED_PRICES := [150,350]
const COW_FEED_PRICES := [150,350]
const SHEEP_FEED_PRICES := [150,350]
const MAX_CREWS := 2
# min_level is the current state at which the first quote applies.
# A boolean state is treated as levels 0/1; completion writes a boolean.
# Requirements are minimum values of other saved building fields.
const OPERATIONS := {
	1: {"id":"halfling:coop","site":1,"field":"coop_built","boolean":true,"min_level":0,"prices":[60],"days":[2],"requires":{},"action":761},
	2: {"id":"halfling:pig_pen","site":2,"field":"pen_built","boolean":true,"min_level":0,"prices":[100],"days":[2],"requires":{},"action":762},
	3: {"id":"halfling:quern","site":3,"field":"mill_built","boolean":true,"min_level":0,"prices":[45],"days":[1],"requires":{},"action":763},
	4: {"id":"halfling:home_upgrade","site":4,"field":"house_level","boolean":false,"min_level":1,"prices":HOUSE_PRICES,"days":HOUSE_DAYS,"requires":{},"action":764},
	5: {"id":"halfling:coop_upgrade","site":1,"field":"coop_level","boolean":false,"min_level":1,"prices":COOP_PRICES,"days":[2,3,4],"requires":{"coop_built":1},"action":765},
	6: {"id":"halfling:pen_upgrade","site":2,"field":"pig_pen_level","boolean":false,"min_level":1,"prices":PIG_PEN_PRICES,"days":[2,3,4],"requires":{"pen_built":1},"action":766},
	7: {"id":"halfling:coop_feeder","site":1,"field":"feeder_level","boolean":false,"min_level":1,"prices":FEEDER_PRICES,"days":[1,1],"requires":{"coop_built":1},"action":767},
	8: {"id":"halfling:pig_feeder","site":2,"field":"pig_feeder_level","boolean":false,"min_level":1,"prices":PIG_FEED_PRICES,"days":[1,1],"requires":{"pen_built":1},"action":768},
	9: {"id":"halfling:cellar","site":9,"field":"cellar_built","boolean":true,"min_level":0,"prices":[90],"days":[2],"requires":{},"action":789},
	10: {"id":"halfling:cowshed","site":10,"field":"cow_level","boolean":false,"min_level":0,"prices":Animals.SPECIES.cow.build_prices,"days":Animals.SPECIES.cow.build_days,"requires":{},"action":1310},
	11: {"id":"halfling:cow_feeder","site":10,"field":"cow_feeder_level","boolean":false,"min_level":1,"prices":COW_FEED_PRICES,"days":[1,1],"requires":{"cow_level":1},"action":1311},
	12: {"id":"halfling:sheep_barn","site":12,"field":"sheep_level","boolean":false,"min_level":0,"prices":Animals.SPECIES.sheep.build_prices,"days":Animals.SPECIES.sheep.build_days,"requires":{},"action":1412},
	13: {"id":"halfling:sheep_feeder","site":12,"field":"sheep_feeder_level","boolean":false,"min_level":1,"prices":SHEEP_FEED_PRICES,"days":[1,1],"requires":{"sheep_level":1},"action":1413},
	14: {"id":"halfling:orchard","site":14,"field":"orchard_level","boolean":false,"min_level":0,"prices":[300,600,1000],"days":[2,3,4],"requires":{},"action":1945}
}
