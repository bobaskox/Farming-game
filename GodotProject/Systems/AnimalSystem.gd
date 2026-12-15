extends RefCounted
# Animal records, daily care, production, growth, breeding and health.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const Natural=preload("res://Systems/NaturalBreeding.gd")
const LivestockRules = preload("res://LivestockRules.gd")

static func new_bird(farm: Node, kind: String,age: int) -> Dictionary:
	var id = farm.next_bird_id
	farm.next_bird_id+=1
	return {"id":id,"name":"%s %d" % [kind,id],"custom_name":false,"age":age,"trust":0,"petted":false,"lifetime_eggs":0,"cared_days":0,"sick":false,"treatment_days":0}

static func new_pig(farm: Node) -> Dictionary:
	var record = farm.new_bird("Piglet",0)
	record.male=randf()<.5
	record.growth=0
	record.fed=false
	record.protected=false
	record.special_ania=false
	record.coat=randi_range(0,3)
	record.pregnancy=0
	record.litter=0
	record.recovery=0
	record.mother_id=-1
	record.lifetime_piglets=0
	record.truffle_day=0
	return record

static func pig_capacity(farm: Node) -> int:
	if farm.pen_built: return int(farm.PIG_CAPACITIES[farm.pig_pen_level-1])
	# Existing Hills saves may still own or have ordered the old starter pig.
	if farm.profile==farm.HILLS and farm.pig_data.is_empty() and farm.pending_pigs()==0: return 0
	return 1

static func pig_reserved_places(farm: Node) -> int:
	return LivestockRules.reserved_places(farm.pig_data,farm.pending_pigs())

static func pig_feeder_capacity(farm: Node) -> int:
	if farm.pig_feeder_level>1: return int(farm.PIG_FEED_CAPACITIES[farm.pig_feeder_level-1])
	var capacity = farm.pig_capacity()*farm.PIG_RATION
	for pig in farm.pig_data:
		if int(pig.pregnancy)>0: capacity+=farm.PIG_RATION
	return capacity

static func has_boar(farm: Node) -> bool:
	for pig in farm.pig_data:
		if LivestockRules.breeding_parent_ready("pig",pig,farm.pig_watered,true): return true
	return false

static func sow_ready(farm: Node, index: int) -> bool:
	return not farm.merchant_pending and LivestockRules.breeding_pair_ready("pig",farm.pig_data,index,farm.pig_watered,farm.pig_capacity()-farm.pig_reserved_places(),LivestockRules.SPECIES.pig.birth_reserve)

static func breed_pig(farm: Node, index: int) -> void:
	if not farm.sow_ready(index):
		farm.notice="Need healthy, fed and watered adult sow and boar, recovery and two free places."
		return
	var pig: Dictionary=farm.pig_data[index]
	Natural.conceive(farm,3,pig)
	if bool(pig.fed):
		pig.feed_credit=farm.PIG_RATION
		pig.fed=false
	farm.notice="%s is expecting piglets in 5 fed days." % pig.name
	farm.save_progress()

static func pig_sale_price(farm: Node, index: int) -> int:
	if index<0 or index>=farm.pig_data.size(): return 0
	return LivestockRules.sale_price("pig",farm.pig_data[index])

static func pending_pigs(farm: Node) -> int:
	return farm.ordered_pigs+farm.ordered_male_piglets+farm.ordered_sows+farm.ordered_boars

static func purchased_pig(farm: Node, male: bool,adult: bool) -> Dictionary:
	var pig = farm.new_pig()
	pig.male=male
	if adult:
		pig.growth=farm.PIG_GROWTH
		pig.age=farm.PIG_GROWTH
		pig.name="%s %d" % ["Boar" if male else "Sow",int(pig.id)]
	return pig

static func pig_ration(farm: Node, index: int) -> int:
	var pig: Dictionary=farm.pig_data[index]
	return LivestockRules.ration("pig",pig)

static func hungry_pig_portions(farm: Node) -> int:
	var total = 0
	for i in range(farm.pig_data.size()):
		if not bool(farm.pig_data[i].fed): total+=farm.pig_ration(i)
	return total

static func hungry_pigs(farm: Node) -> int:
	var count = 0
	for pig in farm.pig_data:
		if not bool(pig.fed): count+=1
	return count

static func pig_refill_space(farm: Node) -> int:
	var space = maxi(0,farm.pig_feeder_capacity()-farm.pig_feed_reserve)
	if farm.pig_feeder_level==1: space=mini(space,maxi(0,farm.hungry_pig_portions()-farm.pig_feed_reserve))
	return space

static func pig_refill_amount(farm: Node) -> int:
	return mini(farm.pig_refill_space(),farm.feed)

static func pig_carrot_amount(farm: Node) -> int:
	# One carrot makes two portions, even when the last hungry piglet needs one.
	# Never exceed the physical trough capacity; leftover basic feed is returned at dawn.
	var space = farm.pig_refill_space()
	var physical_room = maxi(0,farm.pig_feeder_capacity()-farm.pig_feed_reserve)
	return mini(farm.carrots,mini(ceili(float(space)/float(farm.PIG_RATION)),physical_room/farm.PIG_RATION))

static func feed_pig_carrots(farm: Node) -> void:
	var count = farm.pig_carrot_amount()
	if count<=0: return
	farm.carrots-=count
	farm.pig_feed_reserve+=count*farm.PIG_RATION
	farm.notice="Added %d carrots (%d feed portions)." % [count,count*farm.PIG_RATION]

static func refill_pigs(farm: Node) -> void:
	var amount = farm.pig_refill_amount()
	if amount<=0:
		farm.notice="Pigs are fed or need more feed in your bag."
		return
	farm.feed-=amount
	farm.pig_feed_reserve+=amount
	farm.notice="Added %d feed to the pig trough." % amount

static func next_hungry_pig(farm: Node) -> int:
	if farm.merchant_pending: return -1
	if farm.pig_feed_reserve<1: return -1
	for i in range(farm.pig_data.size()):
		if not bool(farm.pig_data[i].fed) and farm.pig_feed_reserve>=farm.pig_ration(i): return i
	return -1

static func finish_pig_feed(farm: Node, index: int) -> bool:
	if farm.merchant_pending: return false
	if index<0 or index>=farm.pig_data.size() or bool(farm.pig_data[index].fed) or farm.pig_feed_reserve<farm.pig_ration(index):
		return false
	farm.pig_feed_reserve-=farm.pig_ration(index)
	farm.pig_data[index].feed_credit=0
	farm.pig_data[index].fed=true
	return true

static func settle_pig_care(farm: Node) -> void:
	farm.scene_3d.clear_pig_feed_visit()
	for i in range(farm.pig_data.size()):
		if not farm.finish_pig_feed(farm.next_hungry_pig()): break
	if farm.pig_feeder_level==1:
		farm.return_feed(farm.pig_feed_reserve)
		farm.pig_feed_reserve=0

static func search_pig_truffle(farm: Node, index: int) -> bool:
	if not farm.dawn_production: return false
	if not farm.pen_built: return false
	if index<0 or index>=farm.pig_data.size(): return false
	var pig: Dictionary=farm.pig_data[index]
	if farm.animal_is_sick(pig) or int(pig.growth)<farm.PIG_GROWTH or int(pig.trust)<LivestockRules.SPECIES.pig.truffle_trust or not bool(pig.fed) or not farm.pig_watered or int(pig.truffle_day)==farm.day: return false
	pig.truffle_day=farm.day
	if randf()<LivestockRules.SPECIES.pig.truffle_chance:
		farm.truffles_ready+=1
		return true
	return false

static func update_pigs_at_dawn(farm: Node) -> void:
	farm.settle_pig_care()
	var newborns: Array[Dictionary]=[]
	farm.pig_birth_notice=""
	for i in range(farm.pig_data.size()):
		var pig: Dictionary=farm.pig_data[i]
		var cared = bool(pig.fed) and farm.pig_watered
		if LivestockRules.production_allowed("pig",pig,farm.pig_watered):
			farm.manure_ready+=LivestockRules.SPECIES.pig.manure
			if farm.pen_built: farm.search_pig_truffle(i)
		farm.daily_bird_update(pig,cared)
		if cared and int(pig.growth)<farm.PIG_GROWTH:
			pig.growth=LivestockRules.growth_after_day("pig",pig,cared)
			if int(pig.growth)==farm.PIG_GROWTH and not bool(pig.custom_name):
				pig.name="%s %d" % ["Boar" if bool(pig.male) else "Sow",int(pig.id)]
		farm.advance_health(pig,int(pig.pregnancy)>0)
		if int(pig.recovery)>0: pig.recovery=int(pig.recovery)-1
		if int(pig.pregnancy)>0 and bool(pig.fed):
			pig.pregnancy=int(pig.pregnancy)-1
			if int(pig.pregnancy)==0:
				var actual: int=int(pig.get("birth_count",pig.litter))
				for j in range(actual):
					var baby = farm.new_pig()
					baby.mother_id=int(pig.id)
					newborns.append(baby)
				pig.lifetime_piglets=int(pig.lifetime_piglets)+actual
				pig.litter=0
				pig.erase("birth_count")
				pig.recovery=farm.PIG_RECOVERY
		pig.fed=false
		pig.feed_credit=0
	farm.pig_watered=false
	for baby in newborns: farm.pig_data.append(baby)
	if not newborns.is_empty(): farm.pig_birth_notice="%d piglets were born!" % newborns.size()

static func deliver_pigs(farm: Node) -> void:
	for i in range(farm.ordered_pigs): farm.pig_data.append(farm.purchased_pig(false,false))
	for i in range(farm.ordered_male_piglets): farm.pig_data.append(farm.purchased_pig(true,false))
	for i in range(farm.ordered_sows): farm.pig_data.append(farm.purchased_pig(false,true))
	for i in range(farm.ordered_boars): farm.pig_data.append(farm.purchased_pig(true,true))
	farm.ordered_pigs=0
	farm.ordered_male_piglets=0
	farm.ordered_sows=0
	farm.ordered_boars=0

static func sell_pig(farm: Node, index: int) -> void:
	if index<0 or index>=farm.pig_data.size(): return
	farm.toggle_animal_sale(3,index)

static func animal_records(farm: Node, kind: int) -> Array[Dictionary]:
	match kind:
		0: return farm.hen_data
		1: return farm.chick_data
		2: return farm.rooster_data
		3: return farm.pig_data
		4: return farm.cow_data
		5: return farm.sheep_data
	return []

static func animal_is_sick(farm: Node, record: Dictionary) -> bool:
	return bool(record.get("sick",false))

static func health_status(farm: Node, record: Dictionary) -> String:
	if not farm.animal_is_sick(record): return "Healthy"
	var remaining = int(record.get("treatment_days",0))
	return "Healing (%d days)" % remaining if remaining>0 else "Sick"

static func advance_health(farm: Node, record: Dictionary,immune: bool,roll: float=-1.0) -> void:
	if roll<0.0 and farm.illness_rolls_enabled and not farm.animal_is_sick(record) and not immune: roll=randf()
	LivestockRules.health_step(record,immune,roll)

static func medicine_key(farm: Node, kind: int) -> String:
	return "sheep_medicine" if kind==farm.SHEEP_KIND else ("cow_medicine" if kind==farm.COW_KIND else ("pig_medicine" if kind==3 else "poultry_medicine"))

static func treat_animal(farm: Node, kind: int,index: int) -> bool:
	var record = farm.bird_record(kind,index)
	if record.is_empty() or not farm.animal_is_sick(record) or int(record.get("treatment_days",0))>0: return false
	var key = farm.medicine_key(kind)
	if int(farm.get(key))<1:
		farm.notice="Order the appropriate medicine at the Trading Post."
		return false
	farm.set(key,int(farm.get(key))-1)
	record.treatment_days=farm.TREATMENT_DAYS
	farm.notice="%s treated. Recovery in two days." % record.name
	farm.save_progress()
	return true

static func care_line(farm: Node, kind: int,index: int) -> String:
	var record = farm.bird_record(kind,index)
	var has_food: bool=bool(record.get("fed",false)) if kind>=3 else [index<farm.fed,index<farm.fed_chicks,index<farm.fed_roosters][kind]
	var has_water: bool=farm.sheep_watered if kind==farm.SHEEP_KIND else (farm.cow_watered if kind==farm.COW_KIND else (farm.pig_watered if kind==3 else [index<farm.drunk_hens,index<farm.drunk_chicks,index<farm.drunk_roosters][kind]))
	var family:=""
	if farm.daily_care_unlocked and int(record.get("pregnancy",0))>0:
		family="Pregnant (%d days) | " % record.pregnancy
	return family+"Fed: %s | Water: %s | Pet: %s | %s" % ["Yes" if has_food else "No","Yes" if has_water else "No","Yes" if bool(record.petted) else "No",farm.health_status(record)]+(" | Milk: %d" % int(record.milk_ready) if kind==farm.COW_KIND and LivestockRules.adult(farm.dairy_species,record) and not bool(record.male) else "")+(" | Wool: %d/3" % int(record.wool_days) if kind==farm.SHEEP_KIND and LivestockRules.adult("sheep",record) else "")

static func sick_count(farm: Node, pigs_only: bool=false) -> int:
	var total = 0
	for kind in range(6):
		if kind>=farm.COW_KIND or pigs_only!=(kind==3): continue
		for record in farm.animal_records(kind):
			if farm.animal_is_sick(record): total+=1
	return total

static func buy_daily_care(farm: Node) -> void:
	if farm.daily_care_unlocked or farm.gold<farm.DAILY_CARE_PRICE: return
	farm.gold-=farm.DAILY_CARE_PRICE
	farm.daily_care_unlocked=true
	farm.notice="Daily Care unlocked on your HUD." if farm.profile==farm.LEGACY else "Animal Journal unlocked. Press J to open."
	farm.save_progress()

static func daily_bird_update(farm: Node, record: Dictionary,cared: bool) -> void:
	LivestockRules.daily_care(record,cared)

static func egg_quality(farm: Node, value: int,roll: float) -> int:
	if value>=10: return 3 if roll<.33 else 2
	if value>=7: return 2
	if value>=4: return 1
	return 0

static func egg_value(farm: Node, counts: Array[int]) -> int:
	var result = 0
	for i in range(4): result+=counts[i]*farm.item_registry.price("egg_%d" % i,0)
	return result

static func visible_egg_quality(farm: Node, index: int) -> int:
	if index<farm.nest_records.size(): return int(farm.nest_records[index].quality)
	var i = index-farm.nest_records.size()
	return farm.incubation_quality[i] if i>=0 and i<farm.incubation_quality.size() else 0

static func coop_capacity(farm: Node) -> int:
	return int(farm.COOP_CAPACITIES[farm.coop_level-1]) if farm.coop_built else 0

static func incubation_capacity(farm: Node) -> int:
	return int(farm.INCUBATION_CAPACITIES[farm.coop_level-1]) if farm.coop_built else 0

static func feeder_capacity(farm: Node) -> int:
	return farm.coop_capacity() if farm.feeder_level==1 else int(farm.FEEDER_CAPACITIES[farm.feeder_level-1])

static func refill_amount(farm: Node) -> int:
	var space = maxi(0,farm.feeder_capacity()-farm.stored_feed)
	if farm.feeder_level==1:
		space=mini(space,maxi(0,farm.flock_size()-farm.total_fed()-farm.stored_feed))
	return mini(farm.feed,space)

static func refill_feeder(farm: Node) -> void:
	var amount = farm.refill_amount()
	if amount<=0:
		farm.notice="No feed needed or no feed in bag."
		return
	farm.feed-=amount
	farm.stored_feed+=amount
	farm.feeding_requested=farm.total_fed()<farm.flock_size()
	farm.notice="Added %d portions to the feeder." % amount

static func flock_size(farm: Node) -> int:
	return farm.hens+farm.rooster_count+farm.chick_ages.size()

static func pending_birds(farm: Node) -> int:
	return farm.ordered_hens+farm.ordered_chicks+farm.ordered_male_chicks+farm.ordered_roosters

static func reserved_places(farm: Node) -> int:
	return farm.flock_size()+farm.incubating.size()+farm.pending_birds()

static func total_fed(farm: Node) -> int:
	return farm.fed+farm.fed_chicks+farm.fed_roosters

static func total_drunk(farm: Node) -> int:
	return farm.drunk_hens+farm.drunk_chicks+farm.drunk_roosters

static func care_busy(farm: Node) -> bool:
	return farm.feeding_requested or (is_instance_valid(farm.scene_3d) and farm.scene_3d.care_kind>=0)

static func next_care_visit(farm: Node) -> Vector3i:
	if farm.merchant_pending: return Vector3i(-1,-1,-1)
	if farm.feeding_requested:
		if farm.stored_feed>0:
			if farm.fed<farm.hens:
				return Vector3i(0,farm.fed,0)
			if farm.fed_chicks<farm.chick_ages.size():
				return Vector3i(1,farm.fed_chicks,0)
			if farm.fed_roosters<farm.rooster_count:
				return Vector3i(2,farm.fed_roosters,0)
		farm.feeding_requested=false
	return Vector3i(-1,-1,-1)

static func finish_care_visit(farm: Node, kind: int,index: int,task: int) -> void:
	if farm.merchant_pending: return
	if task==0:
		if farm.stored_feed<=0:
			farm.feeding_requested=false
			return
		match kind:
			0:
				if index!=farm.fed or index>=farm.hens: return
				farm.fed+=1
			1:
				if index!=farm.fed_chicks or index>=farm.chick_ages.size(): return
				farm.fed_chicks+=1
			2:
				if index!=farm.fed_roosters or index>=farm.rooster_count: return
				farm.fed_roosters+=1
		farm.stored_feed-=1
		if farm.stored_feed<=0 or farm.total_fed()>=farm.flock_size():
			farm.feeding_requested=false
		farm.notice="Fed %d/%d birds today." % [farm.total_fed(),farm.flock_size()]

static func settle_pending_care(farm: Node) -> void:
	# Resolve only care already requested, without waiting for visual visits.
	# next_care_visit starts at the first unserved bird, so completed visits
	# (including a bird currently walking away) cannot consume twice.
	if is_instance_valid(farm.scene_3d):
		var visitor: Node3D=farm.scene_3d.care_bird()
		if is_instance_valid(visitor):
			visitor.rotation.x=0
		farm.scene_3d.clear_care_visit()
	for i in range(farm.flock_size()+1):
		var visit = farm.next_care_visit()
		if visit.x<0:
			break
		farm.finish_care_visit(visit.x,visit.y,visit.z)
	farm.feeding_requested=false

static func hen_index_by_id(farm: Node, parent_id: int) -> int:
	for i in range(farm.hen_data.size()):
		if int(farm.hen_data[i].id)==parent_id: return i
	return -1

static func hen_brooding_slot(farm: Node, index: int) -> int:
	if index<0 or index>=farm.hen_data.size(): return -1
	return farm.incubating_hen_ids.find(int(farm.hen_data[index].id))

static func egg_parent_index(farm: Node, egg: Dictionary) -> int:
	if egg.has("hen_id"):
		var index = farm.hen_index_by_id(int(egg.hen_id))
		if index>=0 and farm.hen_brooding_slot(index)<0 and not farm.animal_is_sick(farm.hen_data[index]) and not bool(farm.hen_data[index].get("for_sale",false)): return index
		return -1
	# Legacy eggs had no mother ID.
	for i in range(farm.hens):
		if farm.hen_brooding_slot(i)<0 and not farm.animal_is_sick(farm.hen_data[i]) and not bool(farm.hen_data[i].get("for_sale",false)): return i
	return -1

static func incubatable_egg_index(farm: Node) -> int:
	if farm.reserved_places()>=farm.coop_capacity() or farm.incubating.size()>=farm.incubation_capacity(): return -1
	var selected = -1
	for i in range(farm.nest_records.size()):
		if bool(farm.nest_records[i].fertile) and farm.egg_parent_index(farm.nest_records[i])>=0:
			if selected<0 or int(farm.nest_records[i].quality)<int(farm.nest_records[selected].quality): selected=i
	return selected

static func start_incubation(farm: Node) -> void:
	var selected = farm.incubatable_egg_index()
	if selected<0:
		farm.notice="No eligible fertile egg, mother, nest or coop space."
		return
	var parent = farm.egg_parent_index(farm.nest_records[selected])
	begin_brood(farm,selected,parent)
	farm.notice="%s is brooding for 3 fed days." % farm.hen_data[parent].name
	farm.save_progress()

static func begin_brood(farm: Node,selected:int,parent:int) -> void:
	farm.incubating_hen_ids.append(int(farm.hen_data[parent].id))
	farm.incubation_quality.append(int(farm.nest_records[selected].quality))
	farm.nest_records.remove_at(selected)
	farm.fertile_eggs-=1
	farm.nest_eggs-=1
	farm.incubating.append(LivestockRules.POULTRY.incubation)
	farm.incubating_male.append(randf()<.5)

static func nest_storage_capacity(farm: Node) -> int:
	return farm.coop_capacity()*LivestockRules.POULTRY.nest_per_place

static func hen_can_lay(farm: Node, index: int) -> bool:
	if not farm.dawn_production: return false
	# No egg is destroyed, even when migrating an older overfull nest.
	if farm.nest_eggs>=farm.nest_storage_capacity(): return false
	if farm.feeding_requested and farm.stored_feed>0 and farm.fed_roosters<farm.rooster_count and not farm.has_available_rooster(): return false
	return index>=0 and index<farm.hens and index<farm.fed and index<farm.drunk_hens and farm.hen_brooding_slot(index)<0 and not farm.animal_is_sick(farm.hen_data[index]) and int(farm.hen_data[index].get("laid_day",0))!=farm.day

static func has_available_rooster(farm: Node) -> bool:
	for i in range(farm.rooster_data.size()):
		var rooster: Dictionary=farm.rooster_data[i]
		if i<farm.fed_roosters and i<farm.drunk_roosters and not bool(rooster.get("for_sale",false)) and not farm.animal_is_sick(rooster): return true
	return false

static func lay_hen_egg(farm: Node, index: int) -> bool:
	if not farm.hen_can_lay(index): return false
	var record: Dictionary=farm.hen_data[index]
	var quality = farm.egg_quality(int(record.trust),randf())
	var fertile = not farm.fertile_laid_today and not bool(record.get("for_sale",false)) and farm.has_available_rooster()
	farm.nest_records.append({"quality":quality,"fertile":fertile,"hen_id":int(record.id)})
	farm.nest_eggs+=1
	record.lifetime_eggs=int(record.lifetime_eggs)+1
	record.laid_day=farm.day
	if fertile:
		farm.fertile_eggs+=1
		farm.fertile_laid_today=true
	return true

static func cow_capacity(farm: Node) -> int:
	return 0 if farm.cow_level==0 else int(LivestockRules.SPECIES.cow.capacity[farm.cow_level-1])

static func cow_pending(farm: Node) -> int:
	return farm.ordered_female_calves+farm.ordered_male_calves+farm.ordered_cows+farm.ordered_bulls

static func cow_reserved_places(farm: Node) -> int:
	return LivestockRules.reserved_places(farm.cow_data,farm.cow_pending())

static func cow_sick_count(farm: Node) -> int:
	var total = 0
	for cow in farm.cow_data:
		if farm.animal_is_sick(cow): total+=1
	return total

static func cow_type(farm: Node, cow: Dictionary) -> String:
	return ("Bull" if bool(cow.male) else "Cow") if LivestockRules.adult(farm.dairy_species,cow) else "Calf"

static func new_cow(farm: Node, male: bool,adult: bool) -> Dictionary:
	var record = farm.new_bird("Bull" if male and adult else ("Cow" if adult else "Calf"),int(LivestockRules.SPECIES[farm.dairy_species].growth) if adult else 0)
	record.merge({"male":male,"growth":int(LivestockRules.SPECIES[farm.dairy_species].growth) if adult else 0,"fed":false,"pregnancy":0,"litter":0,"recovery":0,"milk_ready":0,"feed_credit":0},true)
	return record

static func deliver_cows(farm: Node) -> void:
	for kind in range(4):
		var key: String=["ordered_female_calves","ordered_male_calves","ordered_cows","ordered_bulls"][kind]
		for i in range(int(farm.get(key))): farm.cow_data.append(farm.new_cow(kind%2==1,kind>=2))
		farm.set(key,0)
	farm.feed_cows_from_reserve()

static func cow_hungry_portions(farm: Node) -> int:
	var total = 0
	for cow in farm.cow_data:
		if not bool(cow.fed): total+=LivestockRules.ration(farm.dairy_species,cow)
	return total

static func cow_feeder_capacity(farm: Node) -> int:
	return farm.cow_capacity()*4 if farm.cow_feeder_level==1 else int(farm.COW_FEED_CAPS[farm.cow_feeder_level-1])

static func cow_refill_amount(farm: Node) -> int:
	var room = maxi(0,farm.cow_feeder_capacity()-farm.cow_feed_reserve)
	if farm.cow_feeder_level==1: room=mini(room,maxi(0,farm.cow_hungry_portions()-farm.cow_feed_reserve))
	return mini(room,farm.feed)

static func feed_cows_from_reserve(farm: Node) -> void:
	if farm.merchant_pending: return
	for cow in farm.cow_data:
		if bool(cow.fed): continue
		var ration = LivestockRules.ration(farm.dairy_species,cow)
		if farm.cow_feed_reserve<ration: continue
		farm.cow_feed_reserve-=ration
		cow.fed=true
		cow.feed_credit=0

static func cow_refill(farm: Node) -> void:
	var count = farm.cow_refill_amount()
	farm.feed-=count
	farm.cow_feed_reserve+=count
	farm.feed_cows_from_reserve()
	farm.notice="Added %d feed portions." % count

static func cow_breed_ready(farm: Node, index: int) -> bool:
	# Avoid counting occupied places for ineligible animals in the ledger.
	var herd:Array=farm.cow_data
	if index<0 or index>=herd.size() or not farm.cow_watered or farm.merchant_pending: return false
	var animal:Dictionary=herd[index]
	if animal.male or not animal.fed: return false
	var species:String=farm.dairy_species
	if not LivestockRules.breeding_parent_ready(species,animal,true,false): return false
	if cow_capacity(farm)-cow_reserved_places(farm)<farm.dairy_birth_places(): return false
	for mate in herd:
		if mate.male and LivestockRules.breeding_parent_ready(species,mate,true,true): return true
	return false

static func breed_cow(farm: Node, index: int) -> void:
	if not farm.cow_breed_ready(index):
		farm.notice="Need healthy, fed and watered adult goat and buck, recovery and two free places." if farm.profile==farm.HILLS else "Need healthy, fed and watered adult cow and bull, recovery and a free place."
		return
	var cow: Dictionary=farm.cow_data[index]
	Natural.conceive(farm,4,cow)
	cow.fed=false
	cow.feed_credit=LivestockRules.SPECIES[farm.dairy_species].adult_ration
	farm.feed_cows_from_reserve()
	farm.notice=("%s is expecting kids." if farm.profile==farm.HILLS else "%s is expecting a calf.") % cow.name
	farm.save_progress()

static func update_cows_at_dawn(farm: Node) -> void:
	farm.cow_news=""
	farm.feed_cows_from_reserve()
	if farm.cow_feeder_level==1:
		farm.return_feed(farm.cow_feed_reserve)
		farm.cow_feed_reserve=0
	var babies: Array[Dictionary]=[]
	for cow in farm.cow_data:
		var cared = LivestockRules.cared_today(bool(cow.fed),farm.cow_watered)
		var was_sick = farm.animal_is_sick(cow)
		cow.milk_ready=0
		if LivestockRules.production_allowed(farm.dairy_species,cow,farm.cow_watered):
			farm.cow_manure_ready+=LivestockRules.SPECIES.cow.manure
			if not bool(cow.male): cow.milk_ready=LivestockRules.yield_for_trust(int(cow.trust))
		var grown = LivestockRules.adult(farm.dairy_species,cow)
		farm.daily_bird_update(cow,cared)
		if not grown: cow.growth=LivestockRules.growth_after_day(farm.dairy_species,cow,cared)
		if not grown and LivestockRules.adult(farm.dairy_species,cow):
			if not bool(cow.custom_name): cow.name="%s %d" % [farm.cow_type(cow),int(cow.id)]
			farm.cow_news="%s grew up!" % cow.name
		farm.advance_health(cow,int(cow.pregnancy)>0)
		if farm.animal_is_sick(cow): cow.milk_ready=0
		elif was_sick: farm.cow_news="%s recovered." % cow.name
		if int(cow.recovery)>0: cow.recovery=int(cow.recovery)-1
		if int(cow.pregnancy)>0 and bool(cow.fed):
			cow.pregnancy=int(cow.pregnancy)-1
			if int(cow.pregnancy)==0:
				# Before twins, every saved pregnancy reserved one place.
				var count:=int(cow.get("birth_count",1)) if farm.profile==farm.HILLS else 1
				for i in count:
					babies.append(farm.new_cow(randf()<.5,false))
				cow.erase("birth_count")
				cow.litter=0
				cow.recovery=LivestockRules.SPECIES[farm.dairy_species].recovery
				farm.cow_news="Twin kids were born!" if count==2 else ("A kid was born!" if farm.profile==farm.HILLS else "A calf was born!")
		cow.fed=false
		cow.feed_credit=0
	farm.cow_data.append_array(babies)
	farm.cow_watered=false

static func collect_cow_milk(farm: Node, index: int) -> void:
	if index<0 or index>=farm.cow_data.size(): return
	if not farm.milk_pail:
		farm.notice="Buy a Milk Pail in Tools first."
		return
	var cow: Dictionary=farm.cow_data[index]
	if farm.animal_is_sick(cow) or bool(cow.male) or not LivestockRules.adult(farm.dairy_species,cow): return
	var count = mini(int(cow.milk_ready),farm.bag_room("milk"))
	if count<=0:
		farm.notice="No milk ready or backpack full."
		return
	farm.milk+=count
	cow.milk_ready=int(cow.milk_ready)-count
	farm.notice="Collected %d milk." % count
	farm.save_progress()

static func sheep_capacity(farm: Node) -> int:
	return 0 if farm.sheep_level==0 else int(LivestockRules.SPECIES.sheep.capacity[farm.sheep_level-1])

static func sheep_pending(farm: Node) -> int:
	return farm.ordered_female_lambs+farm.ordered_male_lambs+farm.ordered_ewes+farm.ordered_rams

static func sheep_reserved_places(farm: Node) -> int:
	return LivestockRules.reserved_places(farm.sheep_data,farm.sheep_pending())

static func sheep_sick_count(farm: Node) -> int:
	var total = 0
	for sheep in farm.sheep_data:
		if farm.animal_is_sick(sheep): total+=1
	return total

static func sheep_type(farm: Node, sheep: Dictionary) -> String:
	return ("Ram" if bool(sheep.male) else "Ewe") if LivestockRules.adult("sheep",sheep) else "Lamb"

static func new_sheep(farm: Node, male: bool,adult: bool) -> Dictionary:
	var record = farm.new_bird("Ram" if male and adult else ("Ewe" if adult else "Lamb"),int(LivestockRules.SPECIES.sheep.growth) if adult else 0)
	record.merge({"male":male,"growth":int(LivestockRules.SPECIES.sheep.growth) if adult else 0,"fed":false,"pregnancy":0,"litter":0,"recovery":0,"wool_days":int(LivestockRules.SPECIES.sheep.wool_days) if adult else 0,"feed_credit":0},true)
	return record

static func deliver_sheep(farm: Node) -> void:
	for kind in range(4):
		var key: String=["ordered_female_lambs","ordered_male_lambs","ordered_ewes","ordered_rams"][kind]
		for i in range(int(farm.get(key))): farm.sheep_data.append(farm.new_sheep(kind%2==1,kind>=2))
		farm.set(key,0)
	farm.feed_sheep_from_reserve()

static func sheep_hungry_portions(farm: Node) -> int:
	var total = 0
	for sheep in farm.sheep_data:
		if not bool(sheep.fed): total+=LivestockRules.ration("sheep",sheep)
	return total

static func sheep_feeder_capacity(farm: Node) -> int:
	return farm.sheep_capacity()*2 if farm.sheep_feeder_level==1 else int(farm.SHEEP_FEED_CAPS[farm.sheep_feeder_level-1])

static func sheep_refill_amount(farm: Node) -> int:
	var room = maxi(0,farm.sheep_feeder_capacity()-farm.sheep_feed_reserve)
	if farm.sheep_feeder_level==1: room=mini(room,maxi(0,farm.sheep_hungry_portions()-farm.sheep_feed_reserve))
	return mini(room,farm.feed)

static func feed_sheep_from_reserve(farm: Node) -> void:
	if farm.merchant_pending: return
	for sheep in farm.sheep_data:
		if bool(sheep.fed): continue
		var ration = LivestockRules.ration("sheep",sheep)
		if farm.sheep_feed_reserve<ration: continue
		farm.sheep_feed_reserve-=ration
		sheep.fed=true
		sheep.feed_credit=0

static func sheep_refill(farm: Node) -> void:
	var count = farm.sheep_refill_amount()
	farm.feed-=count
	farm.sheep_feed_reserve+=count
	farm.feed_sheep_from_reserve()
	farm.notice="Added %d feed portions." % count

static func sheep_breed_ready(farm: Node, index: int) -> bool:
	return not farm.merchant_pending and LivestockRules.breeding_pair_ready("sheep",farm.sheep_data,index,farm.sheep_watered,farm.sheep_capacity()-farm.sheep_reserved_places(),LivestockRules.SPECIES.sheep.birth_reserve)

static func breed_sheep(farm: Node, index: int) -> void:
	if not farm.sheep_breed_ready(index):
		farm.notice="Need healthy, fed and watered adult sheep and ram, recovery and two free places."
		return
	var sheep: Dictionary=farm.sheep_data[index]
	Natural.conceive(farm,5,sheep)
	sheep.fed=false
	sheep.feed_credit=LivestockRules.SPECIES.sheep.adult_ration
	farm.feed_sheep_from_reserve()
	farm.notice="%s is expecting lambs." % sheep.name
	farm.save_progress()

static func update_sheep_at_dawn(farm: Node) -> void:
	farm.sheep_news=""
	farm.feed_sheep_from_reserve()
	if farm.sheep_feeder_level==1:
		farm.return_feed(farm.sheep_feed_reserve)
		farm.sheep_feed_reserve=0
	var babies: Array[Dictionary]=[]
	for sheep in farm.sheep_data:
		var cared = LivestockRules.cared_today(bool(sheep.fed),farm.sheep_watered)
		if LivestockRules.production_allowed("sheep",sheep,farm.sheep_watered):
			farm.sheep_manure_ready+=LivestockRules.SPECIES.sheep.manure
			sheep.wool_days=mini(LivestockRules.SPECIES.sheep.wool_days,int(sheep.wool_days)+1)
		var grown = LivestockRules.adult("sheep",sheep)
		farm.daily_bird_update(sheep,cared)
		sheep.growth=LivestockRules.growth_after_day("sheep",sheep,cared)
		if not grown and LivestockRules.adult("sheep",sheep):
			if not bool(sheep.custom_name): sheep.name="%s %d" % [farm.sheep_type(sheep),int(sheep.id)]
			farm.sheep_news="%s grew up!" % sheep.name
		farm.advance_health(sheep,int(sheep.pregnancy)>0)
		if int(sheep.recovery)>0: sheep.recovery=int(sheep.recovery)-1
		if int(sheep.pregnancy)>0 and bool(sheep.fed):
			sheep.pregnancy=int(sheep.pregnancy)-1
			if int(sheep.pregnancy)==0:
				var actual: int=int(sheep.get("birth_count",sheep.litter))
				for i in range(actual): babies.append(farm.new_sheep(randf()<.5,false))
				farm.sheep_news="%d lambs born!" % actual
				sheep.litter=0
				sheep.erase("birth_count")
				sheep.recovery=LivestockRules.SPECIES.sheep.recovery
		sheep.fed=false
		sheep.feed_credit=0
	farm.sheep_data.append_array(babies)
	farm.sheep_watered=false

static func shear_sheep(farm: Node, index: int) -> void:
	if index<0 or index>=farm.sheep_data.size(): return
	if not farm.shears:
		farm.notice="Buy Shears in Tools first."
		return
	var sheep: Dictionary=farm.sheep_data[index]
	if farm.animal_is_sick(sheep) or not LivestockRules.adult("sheep",sheep) or int(sheep.wool_days)<LivestockRules.SPECIES.sheep.wool_days: return
	var count = LivestockRules.yield_for_trust(int(sheep.trust))
	if farm.bag_room("wool")<count:
		farm.notice="Backpack full. Fleece stays on the sheep."
		return
	farm.wool+=count
	sheep.wool_days=0
	farm.notice="Collected %d wool." % count
	farm.save_progress()

