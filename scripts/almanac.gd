class_name Almanac
## Calendar facts for the world: today's date, season and moon phase (tablet's local clock;
## --date / --season / --moon override them for tests).

const SYNODIC_DAYS := 29.530588853
const NEW_MOON_UNIX := 947182440.0      # 2000-01-06 18:14 UTC


static func date() -> Dictionary:
	if Settings.force_date != "":
		var p := Settings.force_date.split("-")
		if p.size() == 3:
			return {"year": p[0].to_int(), "month": p[1].to_int(), "day": p[2].to_int()}
	return Time.get_date_dict_from_system()


const SOLAR_FESTIVALS := {
	"01-01": {"name": "元旦", "kind": "newyear", "food": "红枣暖甜茶"},
	"01-02": {"name": "元旦假期", "kind": "newyear", "food": "红枣暖甜茶"},
	"01-03": {"name": "元旦假期", "kind": "newyear", "food": "红枣暖甜茶"},
	"11-09": {"name": "小家纪念日", "kind": "anniversary", "food": "桂花小茶点"},
	"12-21": {"name": "冬至", "kind": "dongzhi", "food": "桂花甜汤圆"},
	"12-22": {"name": "冬至", "kind": "dongzhi", "food": "桂花甜汤圆"},
	"12-24": {"name": "岁末暖夜", "kind": "winter_warm", "food": "肉桂热苹果茶"},
	"12-25": {"name": "冬日暖灯节", "kind": "winter_warm", "food": "肉桂热苹果茶"},
	"12-31": {"name": "跨年夜", "kind": "newyear", "food": "守岁热果茶"},
}

const LUNAR_FESTIVALS := {
	"2026-01-26": {"name": "腊八节", "kind": "laba", "food": "热乎乎的腊八粥"},
	"2026-02-10": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2026-02-11": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2026-02-16": {"name": "除夕", "kind": "chuxi", "food": "热腾腾的年夜饺子"},
	"2026-02-17": {"name": "春节", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2026-02-18": {"name": "大年初二", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2026-02-19": {"name": "大年初三", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2026-02-20": {"name": "大年初四", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2026-02-21": {"name": "大年初五", "kind": "spring_festival", "food": "金元宝水饺"},
	"2026-03-03": {"name": "元宵节", "kind": "yuanxiao", "food": "黑芝麻甜汤圆"},
	"2026-06-19": {"name": "端午节", "kind": "duanwu", "food": "清香竹叶粽"},
	"2026-09-25": {"name": "中秋节", "kind": "zhongqiu", "food": "小月饼与桂花茶"},
	"2027-01-15": {"name": "腊八节", "kind": "laba", "food": "热乎乎的腊八粥"},
	"2027-01-30": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2027-01-31": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2027-02-05": {"name": "除夕", "kind": "chuxi", "food": "热腾腾的年夜饺子"},
	"2027-02-06": {"name": "春节", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2027-02-07": {"name": "大年初二", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2027-02-08": {"name": "大年初三", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2027-02-09": {"name": "大年初四", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2027-02-10": {"name": "大年初五", "kind": "spring_festival", "food": "金元宝水饺"},
	"2027-02-20": {"name": "元宵节", "kind": "yuanxiao", "food": "黑芝麻甜汤圆"},
	"2027-06-09": {"name": "端午节", "kind": "duanwu", "food": "清香竹叶粽"},
	"2027-09-15": {"name": "中秋节", "kind": "zhongqiu", "food": "小月饼与桂花茶"},
	"2028-01-04": {"name": "腊八节", "kind": "laba", "food": "热乎乎的腊八粥"},
	"2028-01-19": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2028-01-20": {"name": "小年", "kind": "xiaonian", "food": "热腾腾的小年水饺"},
	"2028-01-25": {"name": "除夕", "kind": "chuxi", "food": "热腾腾的年夜饺子"},
	"2028-01-26": {"name": "春节", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2028-01-27": {"name": "大年初二", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2028-01-28": {"name": "大年初三", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2028-01-29": {"name": "大年初四", "kind": "spring_festival", "food": "热腾腾的新春水饺"},
	"2028-01-30": {"name": "大年初五", "kind": "spring_festival", "food": "金元宝水饺"},
	"2028-02-09": {"name": "元宵节", "kind": "yuanxiao", "food": "黑芝麻甜汤圆"},
	"2028-05-28": {"name": "端午节", "kind": "duanwu", "food": "清香竹叶粽"},
	"2028-10-03": {"name": "中秋节", "kind": "zhongqiu", "food": "小月饼与桂花茶"},
}


static func date_key() -> String:
	var d := date()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


static func festival() -> Dictionary:
	var full := date_key()
	if LUNAR_FESTIVALS.has(full):
		return LUNAR_FESTIVALS[full]
	var mmdd := full.substr(5)
	if SOLAR_FESTIVALS.has(mmdd):
		return SOLAR_FESTIVALS[mmdd]
	return {}


static func season() -> String:
	if Settings.force_season in ["spring", "summer", "autumn", "winter"]:
		return Settings.force_season
	var m: int = date()["month"]
	if m >= 3 and m <= 5:
		return "spring"
	if m >= 6 and m <= 8:
		return "summer"
	if m >= 9 and m <= 11:
		return "autumn"
	return "winter"


## 0 = new moon, 0.5 = full, back to 1.
static func moon_phase() -> float:
	if Settings.force_moon >= 0.0:
		return fmod(Settings.force_moon, 1.0)
	var unix := Time.get_unix_time_from_system()
	if Settings.force_date != "":
		unix = Time.get_unix_time_from_datetime_string(date_key() + "T22:00:00")
	return fposmod((unix - NEW_MOON_UNIX) / 86400.0 / SYNODIC_DAYS, 1.0)


## How bright the moon is, 0 (new) .. 1 (full).
static func moon_light() -> float:
	return 0.5 * (1.0 - cos(TAU * moon_phase()))


## 1 through the night, easing in at dusk and out at dawn.
static func night_weight(h: float) -> float:
	if h >= 20.5 or h < 5.0:
		return 1.0
	if h >= 19.0:
		return (h - 19.0) / 1.5
	if h < 6.5:
		return 1.0 - (h - 5.0) / 1.5
	return 0.0
