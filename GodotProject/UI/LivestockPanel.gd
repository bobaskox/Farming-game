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
	var species: String=["pig",farm.dairy_species,"sheep"][kind-3]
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

const Style=preload("res://UI/CozyStyle.gd")
const LEVELS:=["feeder_level","","","pig_feeder_level","cow_feeder_level","sheep_feeder_level"]

static func supply(f,k:int,drink:bool) -> Dictionary:
	if k==f.Care.POND:
		var frozen:bool=f.scene_3d.winter_pond.frozen(f)
		return {"icon":"snowy" if frozen else "water","label":"Bucket","amount":f.bucket_water,"limit":f.Care.capacity(f),"hint":"Clear ice" if frozen else "Pond"}
	if k==6:
		return {"icon":"water","label":"Bucket","amount":f.bucket_water,"limit":f.Care.capacity(f),"hint":"%d per animal"%f.Care.ration(f)}
	if drink:
		var total:int=f.Care.demand(f,k)
		var amount:int=total if f.get(f.Care.WATER[k]) else f.poured[k]
		var hint:="Bucket %d/%d"%[f.bucket_water,f.Care.capacity(f)]
		if total==0: hint="No animals"
		elif amount==total: hint="Done today"
		elif f.Care.phase(f,k)==4: hint="Stale water"
		return {"icon":"water","label":"Water x2" if f.Care.ration(f)==2 else "Water","amount":amount,"limit":total,"hint":hint}
	var cap:=0
	match k:
		0: cap=f.feeder_capacity()
		3: cap=f.pig_feeder_capacity()
		4: cap=f.cow_feeder_capacity()
		5: cap=f.sheep_feeder_capacity()
	var level:int=f.get(LEVELS[k])
	return {"icon":"feed_sack","label":"Feed Lv %d"%level,"amount":f.get(f.Care.FEED[k]),"limit":cap,"hint":"Daily" if level==1 else "Auto reserve"}

static func draw_supply(f,box:Rect2,s:float,item:Dictionary) -> void:
	f.rounded_panel(box,Style.CARD,Style.EDGE,int(7*s),1)
	f.icon_at(item.icon,box.position+Vector2(18,19)*s,24*s)
	var bar:=Rect2(box.position+Vector2(35,25)*s,Vector2(box.size.x-46*s,6*s))
	var size:=int(14*s)
	var title:="%s  %d/%d"%[item.label,item.amount,item.limit]
	var hint:String=item.hint
	var left:float=f.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var right:float=f.font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	f.draw_string(f.font,box.position+Vector2(35,18)*s,title,HORIZONTAL_ALIGNMENT_LEFT,bar.size.x,size,Style.INK)
	if left+right+8*s<=bar.size.x:
		f.draw_string(f.font,box.position+Vector2(35,18)*s,hint,HORIZONTAL_ALIGNMENT_RIGHT,bar.size.x,size,Style.INK)
	f.rounded_panel(bar,Style.MUTED,Color.TRANSPARENT,int(3*s),0)
	if item.amount>0 and item.limit>0:
		bar.size.x*=clampf(float(item.amount)/item.limit,0,1)
		f.draw_rect(bar,Color("#328aa9") if item.icon=="water" else Color("#729344"))
