extends RefCounted
# Shared, deterministic mammal rules. The farm owns stock, transactions and save data.
# Cow and sheep share these rules with the pig system.
const SPECIES := {
	"pig":{"growth":6,"gestation":5,"recovery":3,"young_ration":1,"adult_ration":2,"pregnant_ration":4,"young_buy":30,"female_buy":120,"male_buy":120,"young_sell":18,"female_sell":75,"male_sell":75,"manure":1,"medicine_price":30,"capacity":[4,8,12,20]},
	"cow":{"growth":8,"gestation":10,"recovery":5,"young_ration":1,"adult_ration":2,"pregnant_ration":4,"young_buy":250,"female_buy":500,"male_buy":450,"young_sell":150,"female_sell":350,"male_sell":300,"manure":2,"medicine_price":50,"capacity":[4,8,12],"build_prices":[1500,2500,4000],"build_days":[3,4,5],"birth_reserve":1,"product":"milk","product_price":20,"tool_price":150,"site":Vector2(20,12)},
	"sheep":{"growth":6,"gestation":8,"recovery":3,"young_ration":1,"adult_ration":1,"pregnant_ration":2,"young_buy":150,"female_buy":300,"male_buy":250,"young_sell":100,"female_sell":220,"male_sell":180,"manure":1,"medicine_price":30,"capacity":[6,12,18],"build_prices":[1000,1800,3000],"build_days":[3,4,5],"birth_reserve":2,"product":"wool","product_price":30,"tool_price":100,"wool_days":3,"site":Vector2(20,23)}
}
const ILLNESS_CHANCE := .02
const TREATMENT_DAYS := 2
const TRUST_MAX := 10

static func adult(species: String,record: Dictionary) -> bool:
	return int(record.get("growth",0))>=int(SPECIES[species].growth)

static func ration(species: String,record: Dictionary) -> int:
	var spec: Dictionary=SPECIES[species]
	var amount: int=int(spec.young_ration)
	if adult(species,record):
		amount=int(spec.pregnant_ration) if int(record.get("pregnancy",0))>0 else int(spec.adult_ration)
	return maxi(0,amount-int(record.get("feed_credit",0)))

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
	var growth := int(record.get("growth",0))
	return mini(int(SPECIES[species].growth),growth+1) if cared else growth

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
	var male_name: String={"pig":"Boar","cow":"Bull","sheep":"Ram"}[species]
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
	if species=="pig": return 1 if roll<.30 else 2
	if species=="sheep": return 1 if roll<.70 else 2
	return 1
