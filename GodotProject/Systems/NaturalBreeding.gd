extends RefCounted

const Rules=preload("res://LivestockRules.gd")
const CHANCE:=.25
const BROOD_CHANCE:=.30
const SPECIES:={3:"pig",4:"cow",5:"sheep"}

# One draw per enclosure. Rotating the starting point gives later arrivals
# a turn without letting a large herd multiply the daily probability.
static func select_pair(f,kind:int,roll:float) -> Array:
	if f.profile==f.LEGACY or f.merchant_pending or roll>=CHANCE: return []
	var stock:Array=f.animal_records(kind)
	if stock.size()<2: return []
	var water:bool
	var room:int
	var required:=2
	match kind:
		3:
			water=f.pig_watered
			room=f.pig_capacity()-f.pig_reserved_places()
		4:
			water=f.cow_watered
			room=f.cow_capacity()-f.cow_reserved_places()
			required=f.dairy_birth_places()
		5:
			water=f.sheep_watered
			room=f.sheep_capacity()-f.sheep_reserved_places()
		_: return []
	if not water or room<required: return []
	var mother:Dictionary={}
	var father:Dictionary={}
	for offset in stock.size():
		var r:Dictionary=stock[(f.day+offset)%stock.size()]
		if not Rules.breeding_parent_ready(f.dairy_species if kind==4 else SPECIES[kind],r,water,r.male): continue
		if r.male and father.is_empty(): father=r
		if not r.male and mother.is_empty(): mother=r
		if not mother.is_empty() and not father.is_empty(): return [mother,father]
	return []

static func plan(f) -> Dictionary:
	var pairs:Dictionary={}
	if f.profile==f.LEGACY: return pairs
	f.settle_pig_care()
	f.feed_cows_from_reserve()
	f.feed_sheep_from_reserve()
	for kind in SPECIES:
		var pair:=select_pair(f,kind,randf())
		if not pair.is_empty(): pairs[kind]=pair
	return pairs

static func conceive(f,kind:int,mother:Dictionary) -> void:
	var species:String=f.dairy_species if kind==4 else SPECIES[kind]
	var rules:Dictionary=Rules.SPECIES[species]
	mother.pregnancy=rules.gestation
	mother.litter=f.dairy_birth_places() if kind==4 else rules.birth_reserve
	if kind==4:
		if f.profile==f.HILLS: mother.birth_count=Rules.birth_count_for(Rules.GOAT_BIRTH,randf())
	else:
		mother.birth_count=Rules.birth_count(species,randf())

# Apply only after yesterday's production, health and pregnancies have settled.
# No partial save and no consumption of the first gestation day at conception.
static func finish(f,pairs:Dictionary) -> void:
	for kind in pairs:
		var pair:Array=pairs[kind]
		if f.animal_is_sick(pair[0]) or f.animal_is_sick(pair[1]): continue
		conceive(f,kind,pair[0])
		remember(f,pair[0],pair[1])

static func remember(f,mother:Dictionary,father:Dictionary) -> void:
	mother.pair_day=f.day
	mother.partner_id=father.id

# Only a freshly laid fertile egg is eligible. Older eggs remain available
# for a deliberate nest interaction. Existing broods tick before new ones.
static func brood(f,first:int,roll:float) -> bool:
	if f.profile==f.LEGACY or roll>=BROOD_CHANCE or first>=f.nest_records.size(): return false
	if f.reserved_places()>=f.coop_capacity() or f.incubating.size()>=f.incubation_capacity(): return false
	var father:Dictionary={}
	for i in mini(f.rooster_count,mini(f.fed_roosters,f.drunk_roosters)):
		var r:Dictionary=f.rooster_data[i]
		if not f.animal_is_sick(r) and not r.get("for_sale",false):
			father=r
			break
	if father.is_empty(): return false
	for i in range(first,f.nest_records.size()):
		var egg:Dictionary=f.nest_records[i]
		if not egg.fertile: continue
		var parent:int=f.egg_parent_index(egg)
		if parent<0 or parent>=mini(f.fed,f.drunk_hens): continue
		f.AnimalSystem.begin_brood(f,i,parent)
		remember(f,f.hen_data[parent],father)
		return true
	return false

# Rebuild from stable IDs after a load or map switch. The animation timer
# stays local to the current session, independent of sale list indices.
static func signals(f) -> Array:
	var result:=[]
	for kind in [0,3,4,5]:
		for r in f.animal_records(kind):
			if r.get("pair_day",-1)==f.day:
				result.append({"kind":kind,"mother":r.id,"father":r.partner_id,"start":-1.0})
	return result
