extends RefCounted
# Stable slot IDs and species. Positions never move during expansion.
const KIND:=14
const ACTION:=1945
const BOUNDS:=Rect2(15,-7,14.4,12)
const ENTRY:=Vector2(23.3,5)
const CREW:=Vector3(23.3,0,5.9)
const TREES:=["apple","pear","cherry","plum"]
const BUSHES:=["raspberry","blueberry","currant"]
const NAMES:=["Apple Tree","Pear Tree","Cherry Tree","Plum Tree","Raspberry Bush","Blueberry Bush","Currant Bush"]
const DATA:=[
	[120,45,10,10,15,[2],1,[8,8,6,10]],
	[160,50,12,8,12,[2],1,[12,12,9,15]],
	[200,60,10,8,12,[1],1,[16,12,16,20]],
	[140,45,12,10,15,[1,2],1,[11,8,8,13]],
	[60,20,5,4,6,[1],4,[7,5,7,9]],
	[90,25,6,5,8,[1],4,[10,7,10,12]],
	[50,18,6,6,9,[1],4,[6,4,6,8]]
]

static func rules(species:String) -> Dictionary:
	var index:=TREES.find(species)
	if index<0:
		index=BUSHES.find(species)
		if index<0: return {}
		index+=4
	var d:Array=DATA[index]
	return {"name":NAMES[index],"price":d[0],"growth_days":d[1],"fruit_days":d[2],"regrowth_days":d[2],"yield":d[3],"fertilized_yield":d[4],"fruit_seasons":d[5],"max_harvests":d[6],"season_prices":d[7],"growth_seasons":[0,1,2],"water_young":true,"fertilizer_cost":4 if index<4 else 1}

static func slots(level:int) -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if level<1 or level>3: return result
	for species in 4:
		for n in range(level+1):
			result.append({"id":"%s:%d"%[TREES[species],n+1],"species":TREES[species],"position":Vector2(16.3+2.0*species,-5.7+2.8*n)})
	for species in 3:
		for n in range(level*2):
			result.append({"id":"%s:%d"%[BUSHES[species],n+1],"species":BUSHES[species],"position":Vector2(24.4+1.9*species,-5.7+1.8*n)})
	return result
