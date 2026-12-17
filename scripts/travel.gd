class_name Travel
extends Node
## Trips (free version): she decides to go (her DSH tool; --travel-now in tests), walks out of the gate and
## the home stays empty; halfway on a long trip a postcard comes (her own words on the back, if she wrote any,
## and a seasonal scenic footer); she comes back with a photo and a souvenir (or a small seasonal find from a
## short nearby park stroll). She can also gift souvenirs or leave a freshly prepared serving on the table.

signal changed                       # anything the room or the album shows changed
signal postcard_arrived(trip: Dictionary)
signal came_back(trip: Dictionary)
signal set_out(trip: Dictionary)     # remote: she decided to go (the window walks her to the gate)
signal went_out                      # remote: she left the little home
signal tell_plugin(msg: Dictionary)  # remote: what the user did here, for the plugin to keep

const FILE := "user://travel.json"
const BEFORE_PLUGIN := "user://travel_before_plugin.json"
const DIR := "res://assets/travel/"
const HOURS := [8.0, 20.0]           # a long trip lasts this long (real hours), the postcard comes halfway
const SHORT_HOURS := [1.5, 2.5]      # nearby park stroll duration (real hours), no postcard halfway
const SEASONS := ["winter", "winter", "spring", "spring", "spring", "summer", "summer", "summer", "autumn", "autumn", "autumn", "winter"]

const PLACE_SEASONS := {
	"harbin": ["winter"],
	"changbaishan": ["winter"],
	"mohe": ["winter"],
	"otaru": ["winter"],
	"altay": ["winter"],
	"qingdao": ["summer"],
}

const PLACE_HOURS := {
	"mohe": [6.0, 12.0],
	"park": [1.5, 2.5],
}

const PARK_FINDS := {
	"spring": "樱花花瓣",
	"summer": "四叶草",
	"autumn": "银杏叶书签",
	"winter": "小松果",
}

const PACK_ITEMS := {
	"satchel": {"id": "satchel", "name": "蓝灰小挎包", "short": "小挎包", "effect": "远行多带回 1 件纪念品，散步多捡 1 样小拾物"},
	"flask": {"id": "flask", "name": "暖橙保温壶", "short": "保温壶", "effect": "路上随时喝热水，回家歇脚时间减半"},
	"umbrella": {"id": "umbrella", "name": "晴雨小折伞", "short": "小折伞", "effect": "小雨也能去公园散步，大雨可撑伞去室内瓷坊茶铺"},
	"lantern": {"id": "lantern", "name": "暖橙小提灯", "short": "小提灯", "effect": "照亮夜路与短昼旅途，行程缩短约 15%"},
}

const PACK_ORDER := ["satchel", "flask", "umbrella", "lantern"]

const WARDROBE_UNLOCKS := [
	{"id": "snow_boots", "name": "蓝灰围巾与雪地靴", "short": "雪地围巾靴", "places": ["harbin", "xuexiang", "changbaishan", "mohe", "otaru", "altay"], "winter_places": ["beijing", "huangshan", "sailimu", "xian", "lhasa", "kyoto", "luoyang"], "hint": "去过冰雪目的地解锁"},
	{"id": "sea_hat", "name": "海风暖橙飘带草帽", "short": "海风草帽", "places": ["xiamen", "qingdao", "huaniaodao", "sanya"], "winter_places": [], "hint": "去过海滨或海岛解锁"},
	{"id": "rain_charm", "name": "江南青竹晴雨扣", "short": "青竹晴雨扣", "places": ["hangzhou", "suzhou", "guilin", "suichang", "jingdezhen", "xianghu", "chongqing", "kyoto"], "winter_places": [], "hint": "去过江南水乡或瓷坊解锁"},
	{"id": "wind_cape", "name": "远方暖橙防风披肩扣", "short": "防风披肩扣", "places": ["dunhuang", "xian", "dali", "sailimu", "huangshan", "lhasa", "luoyang"], "winter_places": [], "hint": "去过西北或古城山岳解锁"},
]

const SHARE_ITEMS := {
	"hangzhou": {"item": "刚泡好的西湖龙井", "do": "泡龙井茶"},
	"suichang": {"item": "剥开的遂昌长粽", "do": "尝遂昌长粽"},
	"xianghu": {"item": "一碟萧山萝卜干", "do": "尝萧山萝卜干"},
	"changbaishan": {"item": "剥好的长白山温泉蛋", "do": "剥长白山温泉蛋"},
}

const SCENIC_NOTES := {
	"hangzhou": {"spring": "苏堤的柳丝刚蘸到水，风里都是软的", "summer": "荷叶挨着荷叶，风过时翻起一片白背", "autumn": "晚风里有桂花味，雷峰塔的影子拉得很长", "winter": "断桥边的残荷立在冷水里，湖面格外安静"},
	"suzhou": {"spring": "月洞门外的细雨，把青石板洗得发亮", "summer": "芭蕉叶大得能遮阴，池里的锦鲤躲在石影下", "autumn": "白墙角落下几片黄叶，水面上一点风也没有", "winter": "花窗格子里漏进一点冬阳，茶气散得很慢"},
	"huangshan": {"spring": "山缝里开了小野花，云海从脚底下漫上来", "summer": "松针上挂着雾珠，山顶的风比山下凉快得多", "autumn": "日出把云海染成橘红色，松影落在石头上", "winter": "迎客松的针叶裹着白霜，踩雪声传得很远"},
	"xiamen": {"spring": "海风潮乎乎的，老院子墙头垂下一串花", "summer": "白浪一层层拍在礁石上，阳光晒得石头暖洋洋", "autumn": "傍晚的海风不燥了，巷子里飘来一段钢琴声", "winter": "南方的冬天海还是蓝的，浪花漫过脚边的沙"},
	"xuexiang": {"spring": "山谷刚下过春雨，化雪后的原木屋檐滴着水珠", "summer": "林子里的细雨洗绿了松针，木屋收起了厚雪，夜风很凉", "autumn": "秋雨刚停，松林先黄了一层，木屋烟囱早早升起白烟", "winter": "屋顶的雪厚得像白蘑菇，红灯笼把雪照成暖橙色"},
	"shanghai": {"spring": "江风吹过来带点凉意，对岸的灯一盏接一盏亮了", "summer": "夏夜的江面晃着粉紫色的灯影，汽笛声慢悠悠的", "autumn": "梧桐叶落了满街，傍晚江上的晚霞像橘子汽水", "winter": "江边的风有点冻耳朵，亮灯的塔在夜空里特别清楚"},
	"suichang": {"spring": "山谷的晨雾还没散，竹林里全是新笋和泥土味", "summer": "蓄满水的梯田像一块块亮镜子，把天光接住了", "autumn": "一层层稻田黄透了，山腰小村飘着做长粽的香气", "winter": "清晨梯田结了一层薄霜，山里安静得只听见竹叶响"},
	"xianghu": {"spring": "湖面像没擦干的玻璃，远山淡淡地洇在水里", "summer": "木栈道边的芦苇绿得发亮，小木舟轻轻晃着水波", "autumn": "芦苇荡全变成金黄色了，夕阳把湖水染得暖融融", "winter": "起雾的早晨，湖面像没擦干的玻璃"},
	"beijing": {"spring": "灰瓦屋檐上掠过鸽哨声，胡同口的槐花刚开", "summer": "老槐树把青石板遮出大片凉阴，蝉声一声接一声", "autumn": "金黄的银杏叶铺在灰瓦上，风里有糖炒栗子香", "winter": "细雪静静落在青砖灰瓦上，枝头还挂着几个冻红柿"},
	"xian": {"spring": "古老的城砖缝里冒出小草，春风顺着城墙跑得很远", "summer": "太阳落下去以后，青砖还留着白天的余温", "autumn": "天色刚暗成群青蓝，城墙上的一排红灯笼全亮了", "winter": "城墙上的红灯笼在冷风里轻轻晃，暖光映着旧砖"},
	"guilin": {"spring": "细雨像烟一样拢着青峰，竹筏划开绿绸子似的水", "summer": "江水清得能数见水底鹅卵石，把脚伸进去凉丝丝的", "autumn": "秋天的江面平得像块碧玉，一层层山影倒映在水里", "winter": "薄雾贴着江面慢慢走，远处的青山像淡墨画出来的"},
	"dali": {"spring": "苍山腰上系着一条白云带，洱海蓝得晃眼睛", "summer": "午后的风穿过水边大树，湖面上碎银似地闪着光", "autumn": "天高得没有一丝杂色，晒在院里的蓝白染布随风鼓起来", "winter": "冬天的阳光还是暖的，水鸟贴着蓝盈盈的湖面飞"},
	"chengdu": {"spring": "竹叶间漏下碎阳光，盖碗茶的盖子轻轻磕出清脆响声", "summer": "高高的翠竹挡住了暑气，竹椅坐上去凉快又踏实", "autumn": "细雨打在竹叶上沙沙响，铜茶壶嘴冒着一缕白热气", "winter": "捧着热乎乎的盖碗茶窝在竹椅里，半天都不想起来"},
	"dunhuang": {"spring": "风吹过沙脊留下一道道细波纹，沙粒簌簌地轻响", "summer": "傍晚的沙山还带着日头的暖意，月牙泉绿得像块宝石", "autumn": "夕阳把连绵的沙丘染成金橙色，风里有远远的驼铃声", "winter": "清冷的夕光落在金色沙脊上，一弯泉水安安静静映着天"},
	"harbin": {"winter": "透明的大冰块里透出蓝紫和暖粉的彩灯，整座冰城堡亮得像童话一样"},
	"changbaishan": {"winter": "厚厚的白雪围着冒热气的天然温泉池，松枝挂满雾凇，剥一颗温泉蛋暖手刚刚好"},
	"mohe": {"winter": "零下几十度的夜空飘起绿紫色的极光带，清晨泼一瓢热水在日出里化成金色冰雾弧线"},
	"qingdao": {"summer": "长长的栈桥伸进蓝海里，回澜阁顶着海风，岸边红瓦绿树间全是清凉的海浪声"},
	"sailimu": {"spring": "湖冰刚化开一角，天山雪顶映在宝石蓝的水里，草甸冒出了嫩芽", "summer": "湖畔开满了金黄的小野花，赛里木湖蓝得像一块透亮的大蓝宝石", "autumn": "秋风把湖岸草坡吹成浅金色，远处的雪峰在蓝天下格外清晰", "winter": "整片高山湖安静地结了蓝冰，岸边白雪连着远处的天山雪岭"},
	"huaniaodao": {"spring": "海岛的春雾轻轻散开，海角上的黑白老灯塔守着一整片蓝海", "summer": "白色海边小路旁开满了蓝紫绣球花，傍晚灯塔亮起了暖黄的光", "autumn": "秋天的海风清清爽爽，站在海角回望，海水蓝得没有一丝杂色", "winter": "冬日海岛格外安静，海浪拍着礁石，老灯塔的灯光在暮色里很暖"},
	"otaru": {"winter": "覆满白雪的运河岸边亮起一排暖黄煤气灯，灯影在静静的水面上晃动"},
	"jingdezhen": {"spring": "花窗外落着江南春雨，木架上的青花小碗泛着温润的白瓷光", "summer": "屋外竹影摇晃，瓷坊里却阴凉安静，刚画好的钴蓝花纹清清爽爽", "autumn": "秋阳斜斜照进木格窗，一排排素坯和青花瓶安安静静等入窑", "winter": "外头风冷，古窑瓷坊里暖烘烘的，捧着温热的青花小杯就不想撒手"},
	"lhasa": {"spring": "高原的天蓝得像洗过一样，红白相间的宫墙在春阳下格外耀眼", "summer": "日光城的阳光暖融融的，云朵低得像伸手就能碰到，风却清清爽爽", "autumn": "金黄的杨树叶映着白墙红檐，远处的雪山在澄澈蓝天下清晰极了", "winter": "冬日拉萨的太阳晒得身上暖洋洋的，广场上的水池静静映着整座宫殿"},
	"chongqing": {"spring": "晚风从嘉陵江面吹过来，层层叠叠的吊脚楼灯火把春夜照得暖哄哄的", "summer": "江边夜风吹散了热气，吊脚楼金橙色的灯影在水波里一晃一晃", "autumn": "山城秋夜下过一阵细雨，石阶亮晶晶的，江对岸全是暖融融的万家灯火", "winter": "江雾轻轻拢着半山腰的暖黄灯火，空气里飘着热腾腾的牛油红汤香气"},
	"sanya": {"spring": "弯弯的椰树影落在白沙滩上，浅海像一块透亮的薄荷绿玻璃", "summer": "晴空下的大海蓝得发亮，白浪花一圈圈漫上细软的沙滩，椰风清爽", "autumn": "傍晚的椰林吹着软软的海风，天边的晚霞把海湾染成了蜜桃粉橙色", "winter": "北方在飘雪的时候，这边的阳光还晒得沙滩暖洋洋，海水清澈又温和"},
	"kyoto": {"spring": "岚山脚下的桂川水绿盈盈的，渡月桥边飘过几瓣淡粉色的春樱", "summer": "满山苍翠的枫林与竹影倒映在清溪里，木桥上的风带着山水的凉意", "autumn": "整座岚山染满了层层叠叠的红枫与金叶，渡月桥横在清亮的秋水之上", "winter": "薄雪轻轻落在渡月桥的木栏杆上，远山安静得像一幅淡雅的水彩画"},
	"altay": {"winter": "粉金色的晨光洒在厚雪木屋顶上，禾木图瓦小村的烟囱升起笔直的暖白炊烟"},
	"luoyang": {"spring": "城门下成片的洛阳牡丹开得正好，晚风里都是甜润的花香", "summer": "夜风拂过应天门高高的飞檐，金灿灿的宫灯把石阶照得透亮", "autumn": "群青夜色下的朱红城楼格外恢弘，一盏盏牡丹宫灯暖融融地亮着", "winter": "冬夜清冷，应天门恢弘的暖金灯火却像盛唐的一场暖梦"},
	"park": {"spring": "小湖边的樱花树正落着粉白花瓣，长椅上晒得暖洋洋的", "summer": "树荫把石板小路遮得凉快极了，草丛里藏着小小的四叶草", "autumn": "金黄的银杏叶铺满了湖边步道，踩上去沙沙作响", "winter": "冬日阳光照在安静的小湖面上，松树下掉了好几颗小松果"},
}

const SOUVENIR_DO := {
	"hangzhou": "泡龙井茶", "suzhou": "摇丝绸团扇", "huangshan": "打理迎客松盆景", "xiamen": "听钢琴音乐盒",
	"xuexiang": "点亮雪屋小摆件", "shanghai": "摇东方明珠水晶球", "suichang": "尝遂昌长粽", "xianghu": "尝萧山萝卜干",
	"beijing": "看兔儿爷", "xian": "看小陶马", "guilin": "摸漓江鹅卵石", "dali": "看扎染挂布",
	"chengdu": "抱熊猫玩偶", "dunhuang": "摇驼铃", "harbin": "点亮冰灯城堡",
	"changbaishan": "剥长白山温泉蛋", "mohe": "摇极光水晶球", "qingdao": "听海螺风铃",
	"sailimu": "摸小天鹅木雕", "huaniaodao": "点亮迷你小灯塔", "otaru": "看玻璃小企鹅", "jingdezhen": "用青花杯喝茶",
	"lhasa": "摸彩绘小牦牛", "chongqing": "看迷你小铜锅", "sanya": "摸椰壳小海豚", "kyoto": "推红叶不倒翁",
	"altay": "摇白桦木小雪橇", "luoyang": "点亮牡丹小宫灯",
}

const WORLD_CARD_KINDS := {
	"moment": "日常片刻",
	"dish": "炉火食味",
	"build": "慢速共筑",
	"quote": "书屋摘句",
}

var places: Dictionary = {}          # id -> {name, en, short, postcard, postcard_summer?, photos, souvenir, ...}
var data := {"trips": [], "drawer": [], "wishlist": [], "pack": [], "last_return": null, "afterglowUntil": 0.0,
	"weatherNote": null, "last_wish_fulfilled": null, "todayWeather": "", "magazine": "", "magazine_new": false,
	"unseen": 0, "inside": false, "notes_read": {}, "note_left": 0.0, "outfit": "maid", "gifts": [], "table_gift": null,
	"stoveWarm": null, "world_keepsakes": []}
var _wk_fp := ""
var remote := false                  # the plugin keeps the record (data["kept_by_plugin"] in the saved copy)
var notes_state := {}                # remote: {unread, on_table} of the coffee-table notes
var leaving := ""                    # place she is walking to the gate for
var _leave_message := ""
var _leave_to := ""
var _leave_seconds := 0.0
var _check := 0.0
var _got_remote := false
var quiet_next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var p = JSON.parse_string(FileAccess.get_file_as_string(DIR + "places.json")) \
		if FileAccess.file_exists(DIR + "places.json") else null
	places = p if p is Dictionary else {}
	if Settings.travel_save and FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			data.merge(d, true)
			remote = bool(data.get("kept_by_plugin", false))
			notes_state = data.get("notes", {})
	if not (data.get("gifts") is Array):
		data["gifts"] = []
	for spec in Settings.travel_seed.split(",", false):
		var parts := spec.split(":", true, 1)
		_seed_trip(parts[0], parts[1] if parts.size() > 1 else Settings.travel_to)
	if Settings.test_gift != "":
		var gp := Settings.test_gift.split(":", true, 2)
		if gp.size() >= 2:
			gift_souvenir(gp[0], gp[1], gp[2] if gp.size() > 2 else "")
	if Settings.inside != "":
		data["inside"] = Settings.inside == "on"
	if Settings.test_magazine != "":
		data["magazine"] = Settings.test_magazine
	if Settings.test_pack != "":
		data["pack"] = clean_pack(Settings.test_pack.split(",", false))
	_sync_local_world_keepsakes(true)
	if Settings.travel_now != "":
		go(Settings.travel_now, Settings.travel_message, Settings.trip_minutes * 60.0, Settings.travel_to)


static func clean_to(raw: String) -> String:
	var s := raw.strip_edges()
	for pfx in ["寄给：", "寄给:", "送给：", "送给:", "留给：", "留给:", "递给：", "递给:"]:
		if s.begins_with(pfx):
			s = s.substr(pfx.length()).strip_edges()
			break
	if s.begins_with("寄给") or s.begins_with("送给") or s.begins_with("留给") or s.begins_with("递给"):
		s = s.substr(2).strip_edges()
	elif s.begins_with("给"):
		s = s.substr(1).strip_edges()
	s = s.left(20)
	return "" if s in ["家里", "家里的你", "小家", "自己"] else s


static func season_of(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system()["bias"] * 60))
	var m := clampi(int(d.get("month", 1)) - 1, 0, 11)
	return SEASONS[m]


func current_season() -> String:
	return Settings.force_season if Settings.force_season != "" else season_of(_now())


func is_short_trip(pid: String) -> bool:
	var p: Dictionary = places.get(pid, {})
	return pid == "park" or bool(p.get("short_trip", false))


func allowed_seasons(pid: String) -> Array:
	var p: Dictionary = places.get(pid, {})
	if p.get("seasons") is Array and not (p["seasons"] as Array).is_empty():
		return p["seasons"]
	return PLACE_SEASONS.get(pid, [])


func in_season(pid: String, season := "") -> bool:
	var s := season if season != "" else current_season()
	var allowed := allowed_seasons(pid)
	return allowed.is_empty() or allowed.has(s)


func trip_season(t: Dictionary) -> String:
	var s := str(t.get("season", ""))
	if s != "":
		return s
	return Settings.force_season if Settings.force_season != "" else season_of(float(t.get("left", _now())))


func trip_weather(t: Dictionary) -> String:
	var w := str(t.get("weather", ""))
	if w != "":
		return w
	var pid := str(t.get("place", ""))
	var s := trip_season(t)
	if pid == "mohe":
		return "aurora"
	if pid in ["harbin", "changbaishan", "otaru", "altay"] or (pid in ["xuexiang", "sailimu"] and s == "winter"):
		return "snow"
	if pid == "xuexiang" and s != "winter":
		return "rain"
	if s == "winter" and pid in ["beijing", "huangshan", "xian", "park"]:
		return "snow"
	if pid in ["lhasa", "sanya"]:
		return "clear"
	if s == "autumn" and pid in ["beijing", "xianghu", "suzhou", "xian", "kyoto", "luoyang", "park"]:
		return "leaves"
	if s in ["spring", "summer"] and pid in ["guilin", "suzhou", "jingdezhen", "chongqing"]:
		return "rain"
	return "clear"


func postcard_tex_name(t: Dictionary) -> String:
	var pid := str(t.get("place", ""))
	var p: Dictionary = places.get(pid, {})
	if pid == "xuexiang" and trip_season(t) != "winter":
		var alt := str(p.get("postcard_summer", ""))
		if alt != "" and ResourceLoader.exists(DIR + alt):
			return alt
	return str(p.get("postcard", ""))


func scenic_note(t: Dictionary) -> String:
	var pid := str(t.get("place", ""))
	var s := trip_season(t)
	var p: Dictionary = places.get(pid, {})
	var notes: Dictionary = p.get("notes", {}) if p.get("notes") is Dictionary else {}
	if notes.has(s):
		return str(notes[s])
	var fb: Dictionary = SCENIC_NOTES.get(pid, {})
	if fb.has(s):
		return str(fb[s])
	for any_val in notes.values():
		return str(any_val)
	for any_fb in fb.values():
		return str(any_fb)
	return ""


func souvenir_action(pid: String) -> String:
	var p: Dictionary = places.get(pid, {})
	var act := str(p.get("souvenir_do", ""))
	return act if act != "" else str(SOUVENIR_DO.get(pid, ""))


func can_go(place: String) -> bool:
	return places.has(place) and places[place].get("postcard", "") != "" and not places[place].get("photos", []).is_empty()


func away() -> Dictionary:
	var t: Array = data["trips"]
	return t[-1] if not t.is_empty() and not t[-1]["home"] else {}


func is_away() -> bool:
	return not away().is_empty()


func is_inside() -> bool:
	return data["inside"] and not is_away()


func set_inside(on: bool) -> void:
	if remote:
		return
	data["inside"] = on
	Settings.log_line("home: she %s" % ("came in" if on else "went out"))
	_store()
	changed.emit()


func apply_remote(d: Dictionary) -> void:
	var first := not remote or not _got_remote or quiet_next > 0
	quiet_next = maxi(quiet_next - 1, 0)
	if Settings.travel_save and not data.get("kept_by_plugin", false) and FileAccess.file_exists(FILE) \
			and not FileAccess.file_exists(BEFORE_PLUGIN):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), ProjectSettings.globalize_path(BEFORE_PLUGIN))
	var before: Array = data["trips"]
	var was_inside := is_inside()
	remote = true
	_got_remote = true
	for k in ["trips", "drawer", "wishlist", "pack", "last_return", "afterglowUntil", "weatherNote", "last_wish_fulfilled", "todayWeather", "magazine", "magazine_new", "unseen", "inside", "note_left", "chosen", "outfit", "gifts", "table_gift", "stoveWarm", "world_keepsakes"]:
		if d.has(k):
			data[k] = d[k]
	if not (data.get("world_keepsakes") is Array):
		data["world_keepsakes"] = []
	if not (data.get("gifts") is Array):
		data["gifts"] = []
	if not (data.get("drawer") is Array):
		data["drawer"] = []
	if not (data.get("wishlist") is Array):
		data["wishlist"] = []
	data["pack"] = clean_pack(data.get("pack", []))
	notes_state = d.get("notes", {})
	data["notes"] = notes_state
	data["kept_by_plugin"] = true
	_store()
	if not first:
		var trips: Array = data["trips"]
		for i in trips.size():
			var t: Dictionary = trips[i]
			var old: Dictionary = before[i] if i < before.size() else {}
			if old.is_empty() and not t["home"]:
				Settings.log_line("travel: going to %s" % t["place"])
				set_out.emit(t)
			if t.get("postcard", false) and not old.get("postcard", false) and not t["home"]:
				Settings.log_line("travel: postcard from %s" % t["place"])
				postcard_arrived.emit(t)
			if t["home"] and not old.get("home", false) and not old.is_empty():
				Settings.log_line("travel: back from %s" % t["place"])
				came_back.emit(t)
		if was_inside and not is_inside() and not is_away():
			went_out.emit()
	changed.emit()


func take_magazine_news() -> bool:
	if not data["magazine_new"]:
		return false
	data["magazine_new"] = false
	_store()
	return true


func go(place: String, message := "", seconds := 0.0, to := "") -> bool:
	if is_away() or leaving != "" or not can_go(place) or not in_season(place):
		return false
	leaving = place
	_leave_message = message
	_leave_to = "" if is_short_trip(place) else clean_to(to)
	_leave_seconds = seconds
	Settings.log_line("travel: going to %s" % place)
	return true


func set_off() -> void:
	if remote:
		leaving = ""
		changed.emit()
		return
	var now := _now()
	var short := is_short_trip(leaving)
	var hrs: Array = places.get(leaving, {}).get("hours", PLACE_HOURS.get(leaving, SHORT_HOURS if short else HOURS))
	var length := _leave_seconds if _leave_seconds > 0.0 else _rng.randf_range(float(hrs[0]), float(hrs[1])) * 3600.0
	var season := current_season()
	var rec := {"place": leaving, "left": now, "back": now + length,
		"postcard_at": now + length if short else now + length * 0.5,
		"message": _leave_message, "season": season, "postcard": false, "home": false, "photo": "", "souvenir": ""}
	if short:
		rec["short_trip"] = true
	rec["weather"] = trip_weather(rec)
	if _leave_to != "":
		rec["to"] = _leave_to
	data["trips"].append(rec)
	if data["magazine"] == leaving:
		data["magazine"] = ""
	leaving = ""
	_leave_to = ""
	_store()
	changed.emit()


func write_postcard(text: String, to = null) -> bool:
	var a := away()
	if a.is_empty() or bool(a.get("short_trip", false)) or a["postcard"]:
		return false
	a["message"] = text
	if to != null:
		var cleaned := clean_to(str(to))
		if cleaned != "":
			a["to"] = cleaned
		else:
			a.erase("to")
	_store()
	return true


func come_back_early(keep: String) -> bool:
	var a := away()
	if a.is_empty():
		return false
	if not bool(a.get("short_trip", false)):
		a["early"] = "souvenir" if keep == "souvenir" else "photo"
	a["back"] = minf(a["back"], _now())
	a["postcard_at"] = minf(a["postcard_at"], a["back"])
	Settings.log_line("travel: coming home early from %s" % a["place"])
	_store()
	return true


static func clean_pack(raw) -> Array:
	var out := []
	if not (raw is Array or raw is PackedStringArray):
		return out
	for v in raw:
		var s := str(v).strip_edges().to_lower()
		if PACK_ITEMS.has(s) and not out.has(s) and out.size() < 2:
			out.append(s)
	return out


func pack_ids() -> Array:
	return clean_pack(data.get("pack", []))


func pack_items() -> Array:
	var out := []
	for id in pack_ids():
		out.append(PACK_ITEMS[id])
	return out


func set_pack(items: Array) -> void:
	if is_away():
		return
	var cleaned := clean_pack(items)
	data["pack"] = cleaned
	if remote:
		tell_plugin.emit({"t": "user", "op": "pack", "items": cleaned})
	_store()
	changed.emit()


func toggle_pack_item(item_id: String) -> bool:
	if is_away() or not PACK_ITEMS.has(item_id):
		return false
	var cur := pack_ids()
	if cur.has(item_id):
		cur.erase(item_id)
	else:
		if cur.size() >= 2:
			cur.pop_front()
		cur.append(item_id)
	set_pack(cur)
	return cur.has(item_id)


func unlocked_accessories() -> Array:
	var out := []
	var done: Array = data["trips"].filter(func(t): return bool(t.get("home", false)) and not bool(t.get("short_trip", false)))
	for u in WARDROBE_UNLOCKS:
		var hit_trip: Dictionary = {}
		for t in done:
			var pid := str(t.get("place", ""))
			var ts := trip_season(t)
			var tw := trip_weather(t)
			if (u["places"] as Array).has(pid) or ((u["winter_places"] as Array).has(pid) and (ts == "winter" or tw == "snow")):
				hit_trip = t
				break
		if not hit_trip.is_empty():
			var pid := str(hit_trip.get("place", ""))
			var pname := str(places.get(pid, {}).get("short", places.get(pid, {}).get("name", pid)))
			var entry: Dictionary = u.duplicate(true)
			entry["place_name"] = pname
			entry["trip_no"] = trip_no_of(hit_trip)
			out.append(entry)
	return out


func set_magazine(place: String) -> void:
	if place != "" and is_short_trip(place):
		return
	data["magazine"] = place
	data["magazine_new"] = place != ""
	if remote:
		tell_plugin.emit({"t": "user", "op": "magazine", "place": place})
	_store()
	changed.emit()


func find_owned_souvenir(raw: String) -> String:
	var q := raw.strip_edges()
	if q == "":
		return ""
	var owned := souvenirs()
	for pid in owned:
		var p: Dictionary = places.get(pid, {})
		var candidates := [str(pid), str(p.get("souvenir", "")), str(p.get("short", "")), str(p.get("name", ""))]
		if SHARE_ITEMS.has(pid):
			candidates.append(str(SHARE_ITEMS[pid]["item"]))
		for c in candidates:
			if c != "" and (c == q or c.contains(q) or q.contains(c)):
				return str(pid)
	return ""


func gift_souvenir(item_raw: String, to_raw: String, message := "") -> String:
	var to := clean_to(to_raw)
	if to == "":
		return "missing_recipient"
	var pid := find_owned_souvenir(item_raw)
	if pid == "":
		return "no_souvenir"
	var now := _now()
	var note := message.strip_edges().left(120)
	if not (data.get("gifts") is Array):
		data["gifts"] = []
	var gifts: Array = data["gifts"]
	if SHARE_ITEMS.has(pid):
		var sitem: String = SHARE_ITEMS[pid]["item"]
		data["table_gift"] = {"place": pid, "item": sitem, "to": to, "message": note, "at": now, "until": now + 6.0 * 3600.0}
		gifts.append({"place": pid, "item": sitem, "to": to, "message": note, "at": now, "kind": "share"})
	else:
		for t in data["trips"]:
			if t["home"] and str(t["place"]) == pid and str(t.get("souvenir", "")) != "" and str(t.get("gifted", "")) == "":
				t["gifted"] = to
				break
		var rem := 0
		for t in data["trips"]:
			if t["home"] and str(t["place"]) == pid and str(t.get("souvenir", "")) != "" and str(t.get("gifted", "")) == "":
				rem += 1
		var iname := str(places.get(pid, {}).get("souvenir", pid))
		gifts.append({"place": pid, "item": iname, "to": to, "message": note, "at": now, "kind": "keepsake", "remaining": rem})
		if rem == 0 and data.get("table_gift") is Dictionary and str(data["table_gift"].get("place", "")) == pid:
			data["table_gift"] = null
	_store()
	changed.emit()
	return ""


func active_table_gift() -> Dictionary:
	var tg = data.get("table_gift")
	if tg is Dictionary and _now() < float(tg.get("until", 0.0)):
		return tg
	return {}


func active_stove_warm() -> Dictionary:
	var sw = data.get("stoveWarm")
	if sw is Dictionary and _now() < float(sw.get("until", 0.0)) and str(sw.get("dish", "")) != "":
		return sw
	return {}


func world_keepsakes() -> Array:
	var raw = data.get("world_keepsakes", [])
	return raw if raw is Array else []


static func _clean_card_str(raw, max_len: int) -> String:
	var s := str(raw if raw != null else "").strip_edges()
	var tag_re := RegEx.new()
	tag_re.compile("<[^>]{1,80}>|\\[(?:\\/?(?:INST|SYS|SYSTEM|PROMPT|IGNORE)[^\\]]*)\\]")
	s = tag_re.sub(s, "", true)
	s = s.replace("\r", " ").replace("\n", " ").strip_edges()
	return s.left(max_len)


func _world_keepsakes_dir() -> String:
	if Settings.world_keepsakes_dir != "":
		return Settings.world_keepsakes_dir
	if not Settings.travel_save or OS.has_feature("web"):
		return ""
	var appdata := OS.get_environment("APPDATA")
	if appdata == "":
		return ""
	return appdata.path_join("旅行的大肥鱼").path_join("world_keepsakes")


func _sync_local_world_keepsakes(quiet := false) -> bool:
	if remote:
		return false
	var dir_path := _world_keepsakes_dir()
	if dir_path == "" or not DirAccess.dir_exists_absolute(dir_path):
		return false
	var files := DirAccess.get_files_at(dir_path)
	var entries := []
	for fname in files:
		if fname.get_extension().to_lower() != "json" or fname.contains(".."):
			continue
		var full := dir_path.path_join(fname)
		var f := FileAccess.open(full, FileAccess.READ)
		if f == null:
			continue
		var sz := f.get_length()
		f.close()
		if sz <= 2 or sz > 8192:
			continue
		var mt := FileAccess.get_modified_time(full)
		entries.append({"name": fname, "full": full, "mtime": mt, "size": sz})
	entries.sort_custom(func(a, b): return a["mtime"] > b["mtime"])
	if entries.size() > 120:
		entries = entries.slice(0, 120)
	var fp_parts := PackedStringArray()
	for e in entries:
		fp_parts.append("%s:%d:%d" % [str(e["name"]), int(e["mtime"]), int(e["size"])])
	var fp := "|".join(fp_parts)
	if fp == _wk_fp:
		return false
	_wk_fp = fp
	var cards := []
	var seen_ids := {}
	for e in entries:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(str(e["full"])))
		if not (parsed is Dictionary):
			continue
		var txt := _clean_card_str(parsed.get("text", ""), 120)
		if txt == "":
			continue
		var k := _clean_card_str(parsed.get("kind", "moment"), 16).to_lower()
		if not WORLD_CARD_KINDS.has(k):
			k = "moment"
		var pl := _clean_card_str(parsed.get("place", "小世界"), 20)
		if pl == "":
			pl = "小世界"
		var ttl := _clean_card_str(parsed.get("title", ""), 36)
		if ttl == "":
			ttl = "%s·%s" % [pl, str(WORLD_CARD_KINDS[k])]
		var at_val := float(parsed.get("at", e["mtime"]))
		var dt := _clean_card_str(parsed.get("date", ""), 16)
		if dt == "":
			dt = day_text(at_val)
		var cid := _clean_card_str(parsed.get("id", str(e["name"]).get_basename()), 64)
		if seen_ids.has(cid):
			continue
		seen_ids[cid] = true
		cards.append({
			"id": cid, "at": at_val, "date": dt, "place": pl,
			"kind": k, "kindLabel": str(WORLD_CARD_KINDS[k]),
			"title": ttl, "text": txt,
		})
	cards.sort_custom(func(a, b): return float(a["at"]) > float(b["at"]))
	data["world_keepsakes"] = cards.slice(0, 60)
	if not quiet:
		changed.emit()
	return true


func gift_labels() -> Array:
	var gifts: Array = data.get("gifts", []) if data.get("gifts") is Array else []
	var recent := gifts.slice(maxi(gifts.size() - 8, 0))
	recent.reverse()
	var out := []
	for g in recent:
		var dt := day_text(float(g.get("at", _now())))
		if str(g.get("kind", "")) == "share":
			out.append("给%s留了%s（%s）" % [str(g.get("to", "")), str(g.get("item", "")), dt])
		else:
			out.append("把%s送给了%s（%s）" % [str(g.get("item", "")), str(g.get("to", "")), dt])
	return out


func trips_with_postcards() -> Array:
	return data["trips"].filter(func(t): return bool(t.get("postcard", false)) and not bool(t.get("short_trip", false)))


func park_trips() -> Array:
	return data["trips"].filter(func(t): return bool(t.get("short_trip", false)) and bool(t.get("home", false)))


func album_entries() -> Array:
	var out := []
	for t in data["trips"]:
		var short := bool(t.get("short_trip", false))
		if (not short and bool(t.get("postcard", false))) or (short and bool(t.get("home", false))):
			out.append(t)
	return out


func postcards_by_place() -> Array:
	var counts := {}
	var order := []
	for t in trips_with_postcards():
		var pid := str(t["place"])
		if not counts.has(pid):
			counts[pid] = 0
			order.append(pid)
		counts[pid] += 1
	return order.map(func(pid): return [pid, str(places.get(pid, {}).get("short", pid)), int(counts[pid])])


## Postcards kept on her own wall (unaddressed / for home). Postcards addressed to 妈妈 / 姐姐 stay in the album.
func wall_trips() -> Array:
	return trips_with_postcards().filter(func(t): return str(t.get("to", "")).strip_edges() == "")


func souvenirs() -> Array:
	var out := []
	for t in data["trips"]:
		if t["home"] and str(t.get("souvenir", "")) != "" and str(t.get("gifted", "")) == "" and not out.has(t["place"]):
			out.append(t["place"])
	return out


func completed_long_trips() -> int:
	var n := 0
	for t in data["trips"]:
		if bool(t.get("home", false)) and not bool(t.get("short_trip", false)):
			n += 1
	return n


func visited_place_ids() -> Array:
	var out := []
	for t in data["trips"]:
		if bool(t.get("home", false)) and not bool(t.get("short_trip", false)):
			var pid := str(t.get("place", ""))
			if pid != "" and not out.has(pid):
				out.append(pid)
	return out


func pinned_photo_trips() -> Array:
	var out := []
	for t in data["trips"]:
		if bool(t.get("home", false)) and str(t.get("photo", "")) != "" and bool(t.get("photoPinned", false)):
			out.append(t)
	return out


func souvenir_groups() -> Array:
	var map := {}
	var order := []
	for t in data["trips"]:
		if not bool(t.get("home", false)) or str(t.get("souvenir", "")) == "":
			continue
		var pid := str(t["place"])
		if not map.has(pid):
			map[pid] = {
				"place": pid,
				"name": str(places.get(pid, {}).get("souvenir", t["souvenir"])),
				"count": 0,
				"gifted_count": 0,
				"gifted_to": [],
				"trip_nos": [],
				"latest_trip": t,
			}
			order.append(pid)
		var g: Dictionary = map[pid]
		g["latest_trip"] = t
		var who := str(t.get("gifted", "")).strip_edges()
		if who != "":
			g["gifted_count"] = int(g["gifted_count"]) + 1
			var gto: Array = g["gifted_to"]
			if not gto.has(who):
				gto.append(who)
		else:
			g["count"] = int(g["count"]) + 1
			(g["trip_nos"] as Array).append(str(trip_no_of(t)))
		if bool(t.get("bonusSouvenir", false)):
			var bwho := str(t.get("bonusGiftedTo", "")).strip_edges()
			if bwho != "":
				g["gifted_count"] = int(g["gifted_count"]) + 1
				var gto2: Array = g["gifted_to"]
				if not gto2.has(bwho):
					gto2.append(bwho)
			else:
				g["count"] = int(g["count"]) + 1
				var tnos: Array = g["trip_nos"]
				if not tnos.has(str(trip_no_of(t))):
					tnos.append(str(trip_no_of(t)))
	var out := []
	for pid in order:
		out.append(map[pid])
	return out


func trip_label(t: Dictionary, when: String) -> String:
	var ts := float(t.get(when, t.get("back", t.get("left", 0.0))))
	var pid := str(t.get("place", ""))
	return "%s·%s" % [day_text(ts), places.get(pid, {}).get("short", pid)]


func wall_labels(slots: int) -> Array:
	var cards := wall_trips()
	cards.reverse()
	return cards.slice(0, slots).map(func(t): return trip_label(t, "postcard_at"))


func sent_to_labels() -> Array:
	var cards := trips_with_postcards().filter(func(t): return str(t.get("to", "")).strip_edges() != "")
	cards.reverse()
	return cards.map(func(t): return "%s（%s）" % [str(t["to"]), trip_label(t, "postcard_at")])


func drawer_items() -> Array:
	var out := []
	var seen_nos := {}
	if data.get("drawer") is Array:
		for item in data["drawer"]:
			if item is Dictionary and str(item.get("name", "")) != "":
				out.append(item)
				seen_nos[int(item.get("tripNo", 0))] = true
	var trips: Array = data.get("trips", [])
	for idx in trips.size():
		var t: Dictionary = trips[idx]
		var tno := int(t.get("tripNo", idx + 1))
		if bool(t.get("home", false)) and str(t.get("find", "")) != "" and not seen_nos.has(tno):
			out.append({"name": str(t["find"]), "place": str(t.get("place", "park")),
				"at": float(t.get("back", t.get("left", 0.0))), "tripNo": tno})
			seen_nos[tno] = true
	return out


func trip_no_of(t: Dictionary) -> int:
	if int(t.get("tripNo", 0)) > 0:
		return int(t["tripNo"])
	var idx: int = data["trips"].find(t)
	return idx + 1 if idx >= 0 else 1


func souvenir_count(pid: String) -> int:
	var n := 0
	for x in data["trips"]:
		if x["home"] and str(x["place"]) == pid and str(x.get("souvenir", "")) != "" and str(x.get("gifted", "")) == "":
			n += 1
	return n


func shelf_labels() -> Array:
	var out := []
	for g in souvenir_groups():
		var place := str(g["place"])
		var t: Dictionary = g["latest_trip"]
		var prefix := "挂在墙上·" if place == "dali" else ""
		var cnt := int(g["count"])
		if cnt == 0:
			var gto: Array = g["gifted_to"]
			var who := "、".join(PackedStringArray(gto)) if not gto.is_empty() else "家人"
			out.append("%s（已送给%s·%s%s）" % [str(g["name"]), who, prefix, trip_label(t, "back")])
		elif cnt > 1:
			var nos := "、".join(PackedStringArray(g["trip_nos"]))
			out.append("%s（共 %d 件·第 %s 趟·%s%s）" % [str(g["name"]), cnt, nos, prefix, trip_label(t, "back")])
		else:
			out.append("%s（第 %d 趟·%s%s）" % [str(g["name"]), trip_no_of(t), prefix, trip_label(t, "back")])
	return out


func mark_seen() -> void:
	if remote and int(data["unseen"]) > 0:
		tell_plugin.emit({"t": "user", "op": "seen"})
	data["unseen"] = 0
	_store()
	changed.emit()


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or remote:
		return
	_check = 1.0
	var now := _now()
	_sync_local_world_keepsakes(false)
	if data.get("table_gift") is Dictionary and now >= float(data["table_gift"].get("until", 0.0)):
		data["table_gift"] = null
		_store()
		changed.emit()
	if data.get("stoveWarm") is Dictionary and now >= float(data["stoveWarm"].get("until", 0.0)):
		data["stoveWarm"] = null
		_store()
		changed.emit()
	var a := away()
	if a.is_empty():
		return
	if not bool(a.get("short_trip", false)) and not a["postcard"] and now >= a["postcard_at"]:
		a["postcard"] = true
		data["unseen"] += 1
		_store()
		Settings.log_line("travel: postcard from %s" % a["place"])
		postcard_arrived.emit(a)
		changed.emit()
	if now >= a["back"]:
		_come_home(a)
		_store()
		Settings.log_line("travel: back from %s" % a["place"])
		came_back.emit(a)
		changed.emit()


func _come_home(a: Dictionary) -> void:
	a["home"] = true
	data["inside"] = true
	var place: Dictionary = places.get(a["place"], {})
	var had := []
	for t in data["trips"]:
		if t != a and t["place"] == a["place"]:
			had.append(t["photo"])
	var photos: Array = place.get("photos", [])
	var fresh := photos.filter(func(p): return not had.has(p))
	var pool := fresh if not fresh.is_empty() else photos
	a["photo"] = pool[_rng.randi() % pool.size()] if not pool.is_empty() else ""
	if bool(a.get("short_trip", false)):
		a["postcard"] = false
		a["souvenir"] = ""
		a["find"] = PARK_FINDS.get(trip_season(a), "一片落叶")
	else:
		a["postcard"] = true
		a["souvenir"] = place.get("souvenir", "")
		match a.get("early", ""):
			"photo": a["souvenir"] = ""
			"souvenir": a["photo"] = ""
	data["unseen"] += 1


const SEED_FALLBACK := {
	"beijing": {"name": "北京·胡同", "short": "北京", "souvenir": "兔儿爷"},
	"xian": {"name": "西安·城墙", "short": "西安", "souvenir": "小陶马"},
	"guilin": {"name": "桂林·漓江", "short": "桂林", "souvenir": "漓江鹅卵石"},
	"dali": {"name": "大理·洱海", "short": "大理", "souvenir": "蓝白扎染布"},
	"chengdu": {"name": "成都·竹林茶铺", "short": "成都", "souvenir": "熊猫玩偶"},
	"dunhuang": {"name": "敦煌·鸣沙山", "short": "敦煌", "souvenir": "沙子小瓶与驼铃"},
	"harbin": {"name": "哈尔滨·冰雪大世界", "short": "哈尔滨", "souvenir": "冰灯城堡摆件", "seasons": ["winter"]},
	"changbaishan": {"name": "长白山", "short": "长白山", "souvenir": "温泉鸡蛋小竹篮", "seasons": ["winter"]},
	"mohe": {"name": "漠河·北极村", "short": "漠河", "souvenir": "极光水晶球", "seasons": ["winter"], "hours": [6.0, 12.0]},
	"qingdao": {"name": "青岛·栈桥海边", "short": "青岛", "souvenir": "海螺风铃", "seasons": ["summer"]},
	"sailimu": {"name": "新疆·赛里木湖", "short": "赛里木湖", "souvenir": "小天鹅木雕"},
	"huaniaodao": {"name": "舟山·花鸟岛灯塔", "short": "花鸟岛", "souvenir": "迷你小灯塔摆件"},
	"otaru": {"name": "北海道·小樽运河", "short": "小樽", "souvenir": "小樽玻璃小企鹅", "seasons": ["winter"]},
	"jingdezhen": {"name": "景德镇·古窑瓷坊", "short": "景德镇", "souvenir": "手绘青花小茶杯", "indoor": true},
	"lhasa": {"name": "拉萨·布达拉宫", "short": "拉萨", "souvenir": "彩绘小牦牛"},
	"chongqing": {"name": "重庆·洪崖洞江畔", "short": "重庆", "souvenir": "迷你鸳鸯小铜锅"},
	"sanya": {"name": "三亚·椰林海湾", "short": "三亚", "souvenir": "椰壳小海豚"},
	"kyoto": {"name": "京都·岚山渡月桥", "short": "京都", "souvenir": "京都红叶不倒翁"},
	"altay": {"name": "阿勒泰·禾木雪村", "short": "阿勒泰", "souvenir": "白桦木小雪橇", "seasons": ["winter"]},
	"luoyang": {"name": "洛阳·应天门", "short": "洛阳", "souvenir": "洛阳牡丹小宫灯"},
	"park": {"name": "附近公园", "short": "公园", "souvenir": "", "short_trip": true, "hours": [1.5, 2.5]},
}

func _seed_trip(place_spec: String, to_raw := "") -> void:
	var place := place_spec
	var seed_season := ""
	if place.contains("#"):
		var sp := place.split("#", true, 1)
		place = sp[0]
		seed_season = sp[1]
	var seed_comp := ""
	if place.contains("@"):
		var cp := place.split("@", true, 1)
		place = cp[0]
		seed_comp = cp[1].strip_edges()
	if not places.has(place):
		if not SEED_FALLBACK.has(place):
			return
		places[place] = SEED_FALLBACK[place].duplicate(true)
	var now: float = _now() - 86400.0 * maxf(1.0, float(12 - data["trips"].size()))
	var season := seed_season if seed_season in ["spring", "summer", "autumn", "winter"] else current_season()
	var short := is_short_trip(place)
	var t := {"place": place, "left": now, "back": now + (6000.0 if short else 36000.0),
		"postcard_at": now + (6000.0 if short else 18000.0),
		"message": Settings.travel_message, "season": season, "postcard": not short,
		"home": false, "photo": "", "souvenir": ""}
	if short:
		t["short_trip"] = true
	if seed_comp != "":
		t["companion"] = seed_comp
	t["weather"] = trip_weather(t)
	var cleaned := "" if short else clean_to(to_raw)
	if cleaned != "":
		t["to"] = cleaned
	data["trips"].append(t)
	_come_home(t)


func _now() -> float:
	return Time.get_unix_time_from_system()


func store() -> void:
	_store()


func _store() -> void:
	if not Settings.travel_save:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, " "))


static func day_text(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system()["bias"] * 60))
	return "%d月%d日" % [d["month"], d["day"]]
