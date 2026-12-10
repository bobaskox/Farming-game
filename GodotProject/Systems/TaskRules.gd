extends RefCounted
# Reservation of targets and worker slots from persisted jobs, not a second
# mutable queue. Builders use site IDs; future helpers may use namespaced targets.
static func can_reserve(reservations: Array, target: String, limit: int) -> bool:
	if target.is_empty() or limit<=0 or reservations.size()>=limit: return false
	return target not in reservations

static func reserve(reservations: Array, target: String, limit: int) -> bool:
	if not can_reserve(reservations,target,limit): return false
	reservations.append(target)
	return true

# A paid job starts tomorrow and uses full work days. Dawn of the start
# day does not consume any work. Preserve the existing construction timing.
static func remaining_after_dawn(remaining: int, start_day: int, day: int) -> int:
	return maxi(0,remaining-1) if day>start_day else remaining

static func construction_targets(jobs: Array, definitions: Dictionary) -> Array:
	var result: Array=[]
	for job in jobs:
		var spec: Dictionary=definitions.get(int(job.kind),{})
		if not spec.is_empty(): result.append("site:%d" % int(spec.site))
	return result
