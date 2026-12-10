extends RefCounted
# Quotes, work crews, site conflicts, progress and upgrades.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const LivestockRules = preload("res://LivestockRules.gd")

static func upgrade_pig_pen(farm: Node) -> void:
	farm.begin_build(6 if farm.pen_built else 2)

static func upgrade_pig_feeder(farm: Node) -> void:
	farm.begin_build(8)

static func upgrade_feeder(farm: Node) -> void:
	farm.begin_build(7)

static func upgrade_coop(farm: Node) -> void:
	farm.begin_build(5)

static func build_quote(farm: Node, kind: int) -> Vector2i:
	match kind:
		1: return Vector2i(60,2) if not farm.coop_built else Vector2i.ZERO
		2: return Vector2i(100,2) if not farm.pen_built else Vector2i.ZERO
		3: return Vector2i(45,1) if not farm.mill_built else Vector2i.ZERO
		4: return Vector2i(farm.HOUSE_PRICES[farm.house_level-1],farm.HOUSE_DAYS[farm.house_level-1]) if farm.house_level<4 else Vector2i.ZERO
		5: return Vector2i(farm.COOP_PRICES[farm.coop_level-1],farm.coop_level+1) if farm.coop_built and farm.coop_level<4 else Vector2i.ZERO
		6: return Vector2i(farm.PIG_PEN_PRICES[farm.pig_pen_level-1],farm.pig_pen_level+1) if farm.pen_built and farm.pig_pen_level<4 else Vector2i.ZERO
		7: return Vector2i(farm.FEEDER_PRICES[farm.feeder_level-1],1) if farm.coop_built and farm.feeder_level<3 else Vector2i.ZERO
		8: return Vector2i(farm.PIG_FEED_PRICES[farm.pig_feeder_level-1],1) if farm.pen_built and farm.pig_feeder_level<3 else Vector2i.ZERO
		9: return Vector2i(90,2) if not farm.cellar_built else Vector2i.ZERO
		10: return Vector2i(int(LivestockRules.SPECIES.cow.build_prices[farm.cow_level]),int(LivestockRules.SPECIES.cow.build_days[farm.cow_level])) if farm.cow_level<3 else Vector2i.ZERO
		11: return Vector2i(farm.COW_FEED_PRICES[farm.cow_feeder_level-1],1) if farm.cow_level>0 and farm.cow_feeder_level<3 else Vector2i.ZERO
		12: return Vector2i(int(LivestockRules.SPECIES.sheep.build_prices[farm.sheep_level]),int(LivestockRules.SPECIES.sheep.build_days[farm.sheep_level])) if farm.sheep_level<3 else Vector2i.ZERO
		13: return Vector2i(farm.SHEEP_FEED_PRICES[farm.sheep_feeder_level-1],1) if farm.sheep_level>0 and farm.sheep_feeder_level<3 else Vector2i.ZERO
	return Vector2i.ZERO

static func construction_site(farm: Node, kind: int) -> int:
	match kind:
		1,5,7: return 1
		2,6,8: return 2
		10,11: return 10
		12,13: return 12
	return kind

static func can_begin_build(farm: Node, kind: int) -> bool:
	var quote = farm.build_quote(kind)
	if quote.x<=0 or farm.gold<quote.x or farm.construction_jobs.size()>=farm.MAX_BUILDS: return false
	for job in farm.construction_jobs:
		if farm.construction_site(int(job.kind))==farm.construction_site(kind): return false
	return true

static func sync_construction_summary(farm: Node) -> void:
	farm.construction_kind=0 if farm.construction_jobs.is_empty() else int(farm.construction_jobs[0].kind)
	farm.construction_days=0 if farm.construction_jobs.is_empty() else int(farm.construction_jobs[0].remaining)

static func build_status(farm: Node, job: Dictionary) -> String:
	return "Starts tomorrow | %d work days" % int(job.remaining) if farm.day<int(job.start_day) else "Under construction | %d work days left" % int(job.remaining)

static func begin_build(farm: Node, kind: int) -> void:
	if not farm.can_begin_build(kind):
		farm.notice="Unavailable, insufficient gold, site occupied, or both crews busy."
		return
	var quote = farm.build_quote(kind)
	farm.gold-=quote.x
	farm.construction_jobs.append({"kind":kind,"remaining":quote.y,"start_day":farm.day+1})
	farm.sync_construction_summary()
	farm.notice="%s: work starts tomorrow, %d full days." % [farm.BUILD_NAMES[kind],quote.y]
	farm.save_progress()

static func complete_build(farm: Node, kind: int) -> void:
	match kind:
		1: farm.coop_built=true
		2: farm.pen_built=true
		3: farm.mill_built=true
		4: farm.house_level+=1
		5: farm.coop_level+=1
		6: farm.pig_pen_level+=1
		7: farm.feeder_level+=1
		8: farm.pig_feeder_level+=1
		9: farm.cellar_built=true
		10: farm.cow_level+=1
		11: farm.cow_feeder_level+=1
		12: farm.sheep_level+=1
		13: farm.sheep_feeder_level+=1

static func advance_construction(farm: Node) -> bool:
	var completed = false
	for i in range(farm.construction_jobs.size()-1,-1,-1):
		var job: Dictionary=farm.construction_jobs[i]
		if farm.day<=int(job.start_day): continue
		job.remaining=int(job.remaining)-1
		if int(job.remaining)>0: continue
		farm.complete_build(int(job.kind))
		farm.construction_jobs.remove_at(i)
		completed=true
	farm.sync_construction_summary()
	return completed

