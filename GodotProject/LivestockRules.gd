extends RefCounted
# Shared, deterministic mammal rules. The farm owns stock, transactions and save data.
# Cow and sheep share these rules with the pig system.
const Base = preload("res://Content/Halfling/Animals.gd")
# Keep original save slots and barn limits. Only Hills uses these overrides.
const GOAT := {"male_name":"Buck","growth":6,"gestation":8,"recovery":3,"young_ration":1,"adult_ration":1,"pregnant_ration":2,"young_buy":90,"female_buy":200,"male_buy":160,"young_sell":60,"female_sell":130,"male_sell":100,"medicine_price":25,"product_price":14,"barn":800,"manure":2,"birth_reserve":2,"birth_weights":[.70,.30]}
const CURLY := {"male_name":"Ram","growth":6,"gestation":8,"recovery":3,"young_ration":1,"adult_ration":1,"pregnant_ration":2,"young_buy":100,"female_buy":220,"male_buy":180,"young_sell":60,"female_sell":150,"male_sell":120,"product_price":24,"tool_price":80,"barn":700,"manure":1,"birth_reserve":2,"birth_weights":[.70,.30]}
const SPECIES := {"cow":Base.SPECIES.cow,"sheep":Base.SPECIES.sheep,"pig":Base.SPECIES.pig,"goat":GOAT,"curly":CURLY}
const GOAT_BIRTH := GOAT
const POULTRY := Base.POULTRY
const ILLNESS_CHANCE := Base.ILLNESS_CHANCE
const TREATMENT_DAYS := Base.TREATMENT_DAYS
const TRUST_MAX := Base.TRUST_MAX

static func valid_mammal(spec: Dictionary) -> bool:
	if not spec.has_all(["growth","gestation","recovery","young_ration","adult_ration","pregnant_ration","birth_reserve","birth_weights","manure","male_name","young_sell","female_sell","male_sell"]): return false
	for key in ["growth","gestation","recovery","young_ration","adult_ration","pregnant_ration","birth_reserve","manure","young_sell","female_sell","male_sell"]:
		if not spec[key] is int or spec[key]<0: return false
	if spec.growth<1 or spec.gestation<1 or spec.birth_reserve<1 or not spec.male_name is String: return false
	if not spec.birth_weights is Array or spec.birth_weights.is_empty() or spec.birth_weights.size()>spec.birth_reserve: return false
	var total: float=0.0
	for weight in spec.birth_weights:
		if not (weight is float or weight is int) or float(weight)<0.0: return false
		total+=float(weight)
	return is_equal_approx(total,1.0)

static func adult_for(spec: Dictionary,record: Dictionary) -> bool:
	return int(record.get("growth",0))>=int(spec.growth)

static func ration_for(spec: Dictionary,record: Dictionary) -> int:
	var amount: int=int(spec.young_ration)
	if adult_for(spec,record):
		amount=int(spec.pregnant_ration) if int(record.get("pregnancy",0))>0 else int(spec.adult_ration)
	return maxi(0,amount-int(record.get("feed_credit",0)))

static func growth_for(spec: Dictionary,record: Dictionary,cared: bool) -> int:
	var growth: int=int(record.get("growth",0))
	return mini(int(spec.growth),growth+1) if cared else growth

static func birth_count_for(spec: Dictionary,roll: float) -> int:
	var weights:Array=spec.birth_weights
	# All current herds have either a fixed litter or one probability cutoff.
	if weights.size()==1: return 1
	if weights.size()==2: return 1 if roll<float(weights[0]) else 2
	var cumulative: float=0.0
	for i in weights.size():
		cumulative+=float(weights[i])
		if roll<cumulative: return i+1
	return weights.size()


static func adult(species: String,record: Dictionary) -> bool:
	return adult_for(SPECIES[species],record)

static func ration(species: String,record: Dictionary) -> int:
	return ration_for(SPECIES[species],record)

static func sale_price(species: String,record: Dictionary) -> int:
	var spec: Dictionary=SPECIES[species]
	if not adult(species,record): return int(spec.young_sell)
	return int(spec.male_sell) if bool(record.get("male",false)) else int(spec.female_sell)

static func reserved_places(records: Array,pending: int) -> int:
	var total := records.size()+pending
	for record in records:
		total+=int(record.get("litter",0))
	return total

static func cared_today(fed: bool,watered: bool) -> bool:
	return fed and watered

static func production_allowed(species: String,record: Dictionary,watered: bool) -> bool:
	return adult(species,record) and cared_today(bool(record.get("fed",false)),watered) and not bool(record.get("sick",false))

static func growth_after_day(species: String,record: Dictionary,cared: bool) -> int:
	return growth_for(SPECIES[species],record,cared)

static func yield_for_trust(trust: int) -> int:
	return 3 if trust>=TRUST_MAX else (2 if trust>=5 else 1)

static func pet(record: Dictionary) -> void:
	record.petted=true
	record.trust=mini(TRUST_MAX,int(record.trust)+1)

static func daily_care(record: Dictionary,cared: bool) -> void:
	record.age=int(record.age)+1
	record.petted=false
	if cared:
		record.cared_days=int(record.cared_days)+1
	else:
		record.trust=maxi(0,int(record.trust)-2)

static func health_step(record: Dictionary,immune: bool,roll: float) -> void:
	if bool(record.get("sick",false)):
		var remaining := int(record.get("treatment_days",0))
		if remaining>0:
			record.treatment_days=remaining-1
			if remaining==1: record.sick=false
		return
	if immune or roll<0.0: return
	if roll<ILLNESS_CHANCE:
		record.sick=true
		record.treatment_days=0

# Shared breeding eligibility; trust is deliberately irrelevant.
static func breeding_parent_ready(species: String,record: Dictionary,watered: bool,male: bool) -> bool:
	return adult(species,record) and bool(record.get("male",false))==male and cared_today(bool(record.get("fed",false)),watered) and not bool(record.get("sick",false)) and not bool(record.get("for_sale",false)) and int(record.get("pregnancy",0))==0 and int(record.get("recovery",0))==0

static func breeding_pair_ready(species: String,records: Array,index: int,watered: bool,free_places: int,minimum_places: int) -> bool:
	if index<0 or index>=records.size() or free_places<minimum_places: return false
	if not breeding_parent_ready(species,records[index],watered,false): return false
	for record in records:
		if breeding_parent_ready(species,record,watered,true): return true
	return false

# Explain every relevant blocker without changing the existing breeding rules.
static func breeding_blockers(species: String,records: Array,index: int,watered: bool,free_places: int,minimum_places: int) -> String:
	if index<0 or index>=records.size(): return "Select an animal."
	var female: Dictionary=records[index]
	var problems: PackedStringArray=[]
	var male_name: String=SPECIES[species].male_name
	if bool(female.get("male",false)): return male_name
	if not adult(species,female): problems.append("Not adult")
	if bool(female.get("sick",false)): problems.append("Female sick")
	if not bool(female.get("fed",false)): problems.append("Female hungry")
	if not watered: problems.append("Water empty")
	if bool(female.get("for_sale",false)): problems.append("For sale")
	if int(female.get("pregnancy",0))>0: problems.append("Pregnant: %d days" % int(female.pregnancy))
	if int(female.get("recovery",0))>0: problems.append("Recovery: %d days" % int(female.recovery))
	if free_places<minimum_places: problems.append("Need %d free places" % minimum_places)
	var adult_males: Array=[]
	var eligible: bool=false
	for record in records:
		if bool(record.get("male",false)) and adult(species,record):
			adult_males.append(record)
			if breeding_parent_ready(species,record,watered,true): eligible=true
	if not eligible:
		if adult_males.is_empty(): problems.append("No adult "+male_name.to_lower())
		else:
			var healthy: bool=false
			var fed: bool=false
			var available: bool=false
			for record in adult_males:
				if not bool(record.get("for_sale",false)):
					available=true
					if not bool(record.get("sick",false)):
						healthy=true
						if bool(record.get("fed",false)): fed=true
			if not available: problems.append(male_name+" for sale")
			elif not healthy: problems.append(male_name+" sick")
			elif not fed: problems.append(male_name+" hungry")
	return "Ready" if problems.is_empty() else " | ".join(problems)

# Fixed distribution, independent of capacity once two places are reserved.
static func birth_count(species: String,roll: float) -> int:
	return birth_count_for(SPECIES[species],roll)
