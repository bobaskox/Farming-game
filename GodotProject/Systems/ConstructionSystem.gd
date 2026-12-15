extends RefCounted
# Quotes, work crews, site conflicts, progress and upgrades.
# Stateless service: Farm owns all persisted and runtime fields. No retained Farm reference.
# Call the stable Farm methods when another subsystem is needed.
const Buildings = preload("res://Content/Halfling/Buildings.gd")
const Rules = preload("res://Systems/BuildingRules.gd")
const Tasks = preload("res://Systems/TaskRules.gd")

static func upgrade_pig_pen(farm: Node) -> void:
	farm.begin_build(6 if farm.pen_built else 2)

static func upgrade_pig_feeder(farm: Node) -> void:
	farm.begin_build(8)

static func upgrade_feeder(farm: Node) -> void:
	farm.begin_build(7)

static func upgrade_coop(farm: Node) -> void:
	farm.begin_build(5)

static func build_quote(farm: Node, kind: int) -> Vector2i:
	if kind==farm.Orchard.KIND and farm.profile!=farm.HILLS: return Vector2i.ZERO
	var quote:=Rules.quote(Buildings.OPERATIONS.get(kind,{}),farm)
	if farm.profile==farm.HILLS and quote.x>0:
		if kind==10 and farm.cow_level==0: quote.x=farm.LivestockRules.GOAT.barn
		if kind==12 and farm.sheep_level==0: quote.x=farm.LivestockRules.CURLY.barn
	return quote

static func construction_site(farm: Node, kind: int) -> int:
	return int(Buildings.OPERATIONS.get(kind,{}).get("site",kind))

# Keep the historical maximum of five days for legacy saved jobs, even if a
# specific definition has a shorter current quote. Never charge for restore.
static func valid_saved_job(data: Dictionary, job: Variant) -> bool:
	if not job is Dictionary or not job.has_all(["kind","remaining","start_day"]): return false
	if not job.kind is int or not job.remaining is int or not job.start_day is int: return false
	if not Buildings.OPERATIONS.has(job.kind) or job.remaining<1 or job.remaining>5 or job.start_day<1 or job.start_day>int(data.day)+1: return false
	return Rules.quote(Buildings.OPERATIONS[job.kind],data)!=Vector2i.ZERO

static func can_begin_build(farm: Node, kind: int) -> bool:
	var quote = farm.build_quote(kind)
	if quote.x<=0 or farm.gold<quote.x: return false
	return Tasks.can_reserve(Tasks.construction_targets(farm.construction_jobs,Buildings.OPERATIONS),"site:%d" % construction_site(farm,kind),farm.MAX_BUILDS)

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
	var spec: Dictionary=Buildings.OPERATIONS.get(kind,{})
	if spec.is_empty(): return
	farm.set(spec.field,Rules.next_value(spec,farm))

static func advance_construction(farm: Node) -> bool:
	var completed = false
	for i in range(farm.construction_jobs.size()-1,-1,-1):
		var job: Dictionary=farm.construction_jobs[i]
		if farm.day<=int(job.start_day): continue
		job.remaining=Tasks.remaining_after_dawn(int(job.remaining),int(job.start_day),farm.day)
		if int(job.remaining)>0: continue
		farm.complete_build(int(job.kind))
		farm.construction_jobs.remove_at(i)
		completed=true
	farm.sync_construction_summary()
	return completed

