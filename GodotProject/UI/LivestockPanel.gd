extends RefCounted
# Presentation-only category adapter for existing animal records and rules.
const FILTER_BASE := -40
const SELECT_BASE := -1000
const UPGRADES_ACTION := -44
const UPGRADE_TAB := 4

static func is_ledger(farm: Node, menu: int) -> bool:
	return menu==3 or menu==farm.PIG_PEN_MENU or menu==farm.COW_LEDGER or menu==farm.SHEEP_LEDGER

static func kinds(farm: Node, menu: int) -> Array:
	if menu==farm.PIG_PEN_MENU: return [3]
	if menu==farm.COW_LEDGER: return [farm.COW_KIND]
	if menu==farm.SHEEP_LEDGER: return [farm.SHEEP_KIND]
	return [0,1,2]

static func filters(farm: Node, menu: int) -> Array:
	if menu==farm.PIG_PEN_MENU: return ["All","Piglets","Sows","Boars"]
	if menu==farm.COW_LEDGER: return ["All","Calves","Cows","Bulls"]
	if menu==farm.SHEEP_LEDGER: return ["All","Lambs","Ewes","Rams"]
	return ["All","Chicks","Hens","Roosters"]

static func category(farm: Node, kind: int, record: Dictionary) -> int:
	if kind<3: return [2,1,3][kind]
	var species: String=["pig","cow","sheep"][kind-3]
	if not farm.LivestockRules.adult(species,record): return 1
	return 3 if bool(record.male) else 2

static func entries(farm: Node, menu: int, filter: int=0) -> Array[Vector2i]:
	var result: Array[Vector2i]=[]
	for kind in kinds(farm,menu):
		var records: Array=farm.animal_records(kind)
		for index in range(records.size()):
			if filter==0 or category(farm,kind,records[index])==filter:
				result.append(Vector2i(kind,index))
	return result

static func count_labels(farm: Node, menu: int) -> Array[String]:
	var out: Array[String]=[]
	var names: Array=filters(farm,menu)
	for k in range(4): out.append("%s (%d)" % [names[k],entries(farm,menu,k).size()])
	return out

static func counts(farm: Node, menu: int) -> Vector4i:
	# actual, reserved (includes actual), capacity, building level.
	if menu==farm.PIG_PEN_MENU: return Vector4i(farm.pig_data.size(),farm.pig_reserved_places(),farm.pig_capacity(),farm.pig_pen_level)
	if menu==farm.COW_LEDGER: return Vector4i(farm.cow_data.size(),farm.cow_reserved_places(),farm.cow_capacity(),farm.cow_level)
	if menu==farm.SHEEP_LEDGER: return Vector4i(farm.sheep_data.size(),farm.sheep_reserved_places(),farm.sheep_capacity(),farm.sheep_level)
	return Vector4i(farm.flock_size(),farm.reserved_places(),farm.coop_capacity(),farm.coop_level)

static func action_for(entry: Vector2i) -> int:
	return SELECT_BASE-entry.x*64-entry.y

static func entry_for(action: int) -> Vector2i:
	var offset: int=SELECT_BASE-action
	return Vector2i(offset/64,offset%64)

static func is_select(action: int) -> bool:
	return action<=SELECT_BASE and action>SELECT_BASE-384

static func icon_for(action: int) -> String:
	return ["hen","chick","rooster","pig","cow","sheep"][entry_for(action).x]

static func animal_rows(farm: Node, menu: int, filter: int) -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	var names: Array=filters(farm,menu)
	for entry in entries(farm,menu,filter):
		var record: Dictionary=farm.bird_record(entry.x,entry.y)
		var stage: String=names[category(farm,entry.x,record)]
		var sex: String="Male" if (entry.x==2 or (entry.x==1 and farm.chick_male[entry.y]) or (entry.x>=3 and bool(record.get("male",false)))) else "Female"
		var summary: String="%s | %s | %s" % [record.name,stage,sex]
		if farm.has_care_records():
			summary+=" | Trust %d/10 | " % int(record.trust)+farm.health_status(record)
		if bool(record.get("for_sale",false)): summary+=" | For sale"
		out.append({"text":summary,"id":action_for(entry),"ok":true})
	return out
