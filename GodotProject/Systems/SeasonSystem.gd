extends RefCounted
# Calendar derives entirely from the absolute save day. Never reset day:
# animal ages, trades and construction depend on the monotonic counter.
const DAYS_PER_SEASON := 28
const DAYS_PER_YEAR := DAYS_PER_SEASON * 4
const WEEKDAYS := ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
const EVENING_AT := 240.0
const NIGHT_AT := 300.0

static func weekday(day: int) -> String:
	return WEEKDAYS[posmod(day-1,7)]

static func clock_label(elapsed: float) -> String:
	var minutes := 360 + floori(clampf(elapsed,0.0,NIGHT_AT)*3.0)
	return "%02d:%02d" % [floori(minutes/60.0), minutes%60]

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
	return "Y%d | %s | %s %d/%d" % [year(day),weekday(day),season_name(day),season_day(day),DAYS_PER_SEASON]

static func short_label(day: int) -> String:
	return "%s %s %d" % [weekday(day),season_name(day),season_day(day)]
