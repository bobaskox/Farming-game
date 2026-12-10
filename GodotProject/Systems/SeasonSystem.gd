extends RefCounted
# Calendar derives entirely from the absolute save day. Never reset day:
# animal ages, trades and construction depend on the monotonic counter.
const DAYS_PER_SEASON := 30
const DAYS_PER_YEAR := 120
const NAMES := ["Spring","Summer","Autumn","Winter"]

static func year(day: int) -> int:
	return floori(float(maxi(1,day)-1)/DAYS_PER_YEAR)+1

static func season(day: int) -> int:
	return floori(float(posmod(maxi(1,day)-1,DAYS_PER_YEAR))/DAYS_PER_SEASON)

static func season_day(day: int) -> int:
	return posmod(maxi(1,day)-1,DAYS_PER_SEASON)+1

static func season_name(day: int) -> String:
	return NAMES[season(day)]

static func label(day: int) -> String:
	return "Year %d | %s | Day %d/%d" % [year(day),season_name(day),season_day(day),DAYS_PER_SEASON]

static func short_label(day: int) -> String:
	return "Y%d %s %d/30" % [year(day),season_name(day),season_day(day)]
