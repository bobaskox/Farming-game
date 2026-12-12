extends RefCounted
# Base species parameters. Live animal records retain their existing fields and IDs.
const SPECIES := {
	"pig":{"male_name":"Boar","birth_reserve":2,"birth_weights":[.30,.70],"truffle_trust":4,"truffle_chance":.20,"growth":6,"gestation":5,"recovery":3,"young_ration":1,"adult_ration":2,"pregnant_ration":4,"young_buy":30,"female_buy":120,"male_buy":120,"young_sell":18,"female_sell":75,"male_sell":75,"manure":1,"medicine_price":30,"capacity":[4,8,12,20]},
	"cow":{"male_name":"Bull","birth_weights":[1.0],"growth":8,"gestation":10,"recovery":5,"young_ration":1,"adult_ration":2,"pregnant_ration":4,"young_buy":250,"female_buy":500,"male_buy":450,"young_sell":150,"female_sell":350,"male_sell":300,"manure":2,"medicine_price":50,"capacity":[4,8,12],"build_prices":[1500,2500,4000],"build_days":[3,4,5],"birth_reserve":1,"product":"milk","product_price":20,"tool_price":150,"site":Vector2(20,12)},
	"sheep":{"male_name":"Ram","birth_weights":[.70,.30],"growth":6,"gestation":8,"recovery":3,"young_ration":1,"adult_ration":1,"pregnant_ration":2,"young_buy":150,"female_buy":300,"male_buy":250,"young_sell":100,"female_sell":220,"male_sell":180,"manure":1,"medicine_price":30,"capacity":[6,12,18],"build_prices":[1000,1800,3000],"build_days":[3,4,5],"birth_reserve":2,"product":"wool","product_price":30,"tool_price":100,"wool_days":3,"site":Vector2(20,23)}
}

const POULTRY := {"growth":6,"incubation":3,"medicine_price":15,"capacity":[8,16,24,36],"incubation_capacity":[1,3,6,10],"nest_per_place":3,"buy":[30,9,28],"sell":[24,6,23]}
const ILLNESS_CHANCE := .02
const TREATMENT_DAYS := 2
const TRUST_MAX := 10
