extends RefCounted
# Adapter from generic production rules to the original quern save fields.
# Queued inputs are already paid; loading never reserves them again.
const Recipes = preload("res://Content/Halfling/Recipes.gd")
const Rules = preload("res://Systems/ProductionRules.gd")

static func queue_mill(farm: Node, kind: int,amount: int) -> void:
	if not farm.mill_built or not Recipes.MILL.has(kind) or farm.mill_queue.size()>=Recipes.QUEUE_LIMIT: return
	var spec: Dictionary=Recipes.MILL[kind]
	var count: int=Rules.reserve_inputs(farm,spec,amount)
	if count<=0:
		farm.notice="Harvest wheat first."
		return
	if farm.mill_pending==0:
		farm.start_mill_job(kind,count)
	else:
		farm.mill_queue.append({"kind":kind,"count":count})
		farm.notice="Added %d wheat to the grinding queue." % count
	farm.save_progress()

static func output_name(kind: int) -> String:
	var spec: Dictionary=Recipes.MILL.get(kind,{})
	return str(spec.outputs.keys()[0]) if not spec.is_empty() else ""

static func start_mill_job(farm: Node, kind: int,count: int) -> void:
	if not Recipes.MILL.has(kind) or count<=0: return
	farm.mill_kind=kind
	farm.mill_pending=count
	farm.mill_seconds=Rules.duration(Recipes.MILL[kind],count)
	farm.mill_until=farm.clock+farm.mill_seconds
	farm.notice="Grinding %d wheat into %s..." % [count,output_name(kind)]

static func finish_mill(farm: Node, persist: bool=true) -> void:
	if farm.mill_pending<=0: return
	var spec: Dictionary=Recipes.MILL.get(farm.mill_kind,{})
	if not Rules.complete_outputs(farm,spec,farm.mill_pending):
		# Never consume a reserved job when its output cannot be committed.
		farm.mill_seconds=maxf(0.5,farm.mill_seconds)
		return
	farm.mill_pending=0
	farm.mill_seconds=0.0
	farm.mill_until=0.0
	if not farm.mill_queue.is_empty():
		var job: Dictionary=farm.mill_queue.pop_front()
		farm.start_mill_job(int(job.kind),int(job.count))
	else: farm.notice="Grinding finished. Collect products at the quern."
	if persist: farm.save_progress()

static func tick(farm: Node, dt: float) -> void:
	if farm.mill_pending<=0: return
	farm.mill_seconds=maxf(0.0,farm.mill_seconds-dt)
	farm.mill_until=farm.clock+farm.mill_seconds
	if farm.mill_seconds<=0.0: farm.finish_mill()

static func finish_for_sleep(farm: Node) -> void:
	while farm.mill_pending>0:
		var jobs_before: int=farm.mill_queue.size()
		farm.finish_mill(false)
		# Avoid an infinite loop if malformed or full output storage blocks a job.
		if farm.mill_pending>0 and farm.mill_queue.size()==jobs_before: break

static func collect(farm: Node, key: String) -> void:
	var count: int=farm.stock.transfer(farm,"mill","bag",key,farm.stock.amount(farm,"mill",key))
	farm.notice="Collected %d %s. %d remain at the quern." % [count,key,farm.stock.amount(farm,"mill",key)]
	farm.save_progress()

static func valid_saved_queue(data: Dictionary) -> bool:
	if not is_finite(float(data.mill_seconds)) or float(data.mill_seconds)<0 or (int(data.mill_pending)==0)!=(float(data.mill_seconds)==0): return false
	if not Recipes.MILL.has(data.mill_kind) or data.mill_queue.size()>Recipes.QUEUE_LIMIT or (int(data.mill_pending)==0 and not data.mill_queue.is_empty()): return false
	for job in data.mill_queue:
		if not job is Dictionary or not job.has_all(["kind","count"]) or not job.kind is int or not job.count is int or not Recipes.MILL.has(job.kind) or job.count<1: return false
	return true
