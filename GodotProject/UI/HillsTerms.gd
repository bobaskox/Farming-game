extends RefCounted

# Keep the stable save keys and action IDs. Translate whole words only.
const TERMS:={
	"chickens":"ducks","chicken":"duck","coop":"duck house","poultry":"ducks",
	"hen":"duck","hens":"ducks","rooster":"drake","roosters":"drakes","chick":"duckling","chicks":"ducklings",
	"cow":"goat","cows":"goats","cattle":"goats","cowshed":"goat barn","calf":"kid","calves":"kids",
	"bull":"buck","bulls":"bucks","sheep":"curlyling","ewe":"ewe","ewes":"ewes",
	"lamb":"young curlyling","lambs":"young curlylings","shears":"brush","shear":"brush","shearing":"brushing",
	"shorn":"brushed","sheared":"brushed","wool":"curly wool"
}
static var words:=RegEx.create_from_string("[A-Za-z]+")
static func label(value:String) -> String:
	value=value.replace("Chicken Coop","Duck House").replace("Chicken coop","Duck house").replace("chicken coop","duck house")
	var result:=""
	var offset:=0
	for hit in words.search_all(value):
		var token:=hit.get_string()
		var key:=token.to_lower()
		if not TERMS.has(key): continue
		var text:String=TERMS[key]
		if token[0]!=key[0]: text=text.capitalize()
		result+=value.substr(offset,hit.get_start()-offset)+text
		offset=hit.get_end()
	return result+value.substr(offset)
