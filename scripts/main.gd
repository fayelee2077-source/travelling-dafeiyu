extends Node2D
## P1 frame app: pixel world + companion, driven by the DSH plugin's state stream.
## Chats from other channels only show as actions (phone, typing bubble), never text.

const LONG_PRESS := 1.5
const DOUBLE_TAP := 0.35
const ZOOM_SPEED := 3.0
# the screen is laid out for this; a window of another shape gets more room on one side (the map fills it,
# cropped, and follows her), the album and panels stay in the middle
const BASE := Vector2(1280, 800)
# states that pull the camera in close to the companion
const CLOSE_UP_STATES := ["chatting", "waiting"]

const WORK_ICONS := {"searching": "search", "editing": "edit", "testing": "test", "commanding": "command", "tool": "tool"}
const CHAT_BUBBLES := {"reading": "dots", "replying": "dots_fast", "busy": "tool"}
# spot, anim, weight
const IDLE_LIFE := [
	["window", "stand", 2], ["bookshelf", "stand", 2], ["flowers", "water", 3], ["garden", "crouch", 2],
	["pond", "fish", 3], ["bench", "sit", 2], ["sofa", "sit", 2],
]
# rain: stay in (watch the rain from the window); snow: in, or out at the door to look at it
const IDLE_RAIN := [["window", "stand", 3], ["bookshelf", "stand", 2], ["sofa", "sit", 3]]
const IDLE_SNOW := [["window", "stand", 3], ["bookshelf", "stand", 2], ["sofa", "sit", 3], ["front", "stand", 2]]
const SOUVENIR_META := {
	"hangzhou": {"spot": "sofa", "sfx": "tea_pour", "toast": "泡了一杯热乎乎的西湖龙井放在茶几上"},
	"suzhou": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "苏绣团扇轻轻晃了晃，扇坠穗子摆了两下"},
	"huangshan": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "给迎客松小盆景喷了一层细细的水雾"},
	"xiamen": {"spot": "souvenirs", "sfx": "music_box", "toast": "钢琴音乐盒叮叮咚咚响了起来"},
	"xuexiang": {"spot": "souvenirs", "sfx": "chime_soft", "toast_on": "雪屋小摆件的暖黄小窗灯亮起来了", "toast_off": "把雪屋小摆件的小窗灯轻轻关上了"},
	"shanghai": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "东方明珠水晶球里的亮片雪花飘起来了"},
	"suichang": {"spot": "dining", "sfx": "chime_soft", "toast": "剥开一只遂昌长粽放在餐桌上，竹叶香飘出来了"},
	"xianghu": {"spot": "dining", "sfx": "chime_soft", "toast": "盛了一小碟脆生生的萧山萝卜干放在餐桌上"},
	"beijing": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "泥塑兔儿爷神气地晃了晃耳朵"},
	"xian": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "小陶马稳稳立在柜子上，像刚从古城墙下跑回来"},
	"guilin": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "摸了摸温润光滑的漓江花纹鹅卵石"},
	"dali": {"spot": "postcards", "sfx": "chime_soft", "toast": "墙上的蓝白扎染挂布在屋里轻轻摆了摆"},
	"chengdu": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "软乎乎的熊猫玩偶轻轻歪了歪脑袋"},
	"dunhuang": {"spot": "souvenirs", "sfx": "camel_bell", "toast": "铜驼铃轻轻响了两声，像风吹过鸣沙山"},
	"harbin": {"spot": "souvenirs", "sfx": "chime_soft", "toast_on": "冰灯城堡摆件亮起了冰蓝与彩色的童话灯光", "toast_off": "把冰灯城堡摆件的小彩灯轻轻关上了"},
	"changbaishan": {"spot": "dining", "sfx": "chime_soft", "toast": "剥开两颗热乎乎的长白山温泉蛋放在餐桌上"},
	"mohe": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "极光水晶球里飘起了绿紫色的极光光带"},
	"qingdao": {"spot": "souvenirs", "sfx": "wind_chime", "toast": "海螺风铃随风叮铃响了起来，像青岛栈桥边的海浪声"},
	"sailimu": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "摸了摸温润的小天鹅木雕，像赛里木湖上的清风"},
	"huaniaodao": {"spot": "souvenirs", "sfx": "chime_soft", "toast_on": "迷你小灯塔亮起了暖黄色的海岛灯光", "toast_off": "把迷你小灯塔的暖灯轻轻关上了"},
	"otaru": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "小樽玻璃小企鹅透着晶莹的冰蓝光"},
	"jingdezhen": {"spot": "sofa", "sfx": "tea_pour", "toast": "用手绘青花小茶杯斟了一盏清透的热茶放在茶几上"},
	"lhasa": {"spot": "souvenirs", "sfx": "camel_bell", "toast": "摸了摸彩绘小牦牛，高原小铜铃清脆地叮当响了两声"},
	"chongqing": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "迷你鸳鸯小铜锅红白分明，仿佛飘出一缕山城暖香"},
	"sanya": {"spot": "souvenirs", "sfx": "wind_chime", "toast": "椰壳小海豚在海浪木座上轻快地跃了一下"},
	"kyoto": {"spot": "souvenirs", "sfx": "chime_soft", "toast": "轻轻推了一下京都红叶不倒翁，它晃晃悠悠又稳稳站好啦"},
	"altay": {"spot": "souvenirs", "sfx": "camel_bell", "toast": "白桦木小雪橇轻轻晃了晃，雪铃清脆地响了两声"},
	"luoyang": {"spot": "souvenirs", "sfx": "chime_soft", "toast_on": "洛阳牡丹小宫灯亮起了暖融融的金粉灯光", "toast_off": "把洛阳牡丹小宫灯的暖灯轻轻关上了"},
}

var world := World.new()
var companion := Companion.new()
var link := FrameLink.new()
var camera := Camera2D.new()

var _ui := CanvasLayer.new()
var _dot := TextureRect.new()
var _toast := Label.new()
var _toast_t := 0.0
var _debug := Label.new()
var _panel: SettingsPanel

var _state := {"state": "idle", "activity": null}
var _forced := false
var _frozen := false
var _idle_spot := ""
var _idle_until := 0.0
var _clock := 0.0
var _press_at := -1.0
var _press_pos := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _near := false               # the user's choice (double tap); chat / waiting also pull in
var _zoom := 1.0
var _last_tap := -10.0
var _last_tap_pos := Vector2.ZERO
var _shot_done := false
var _shots := 0
var _area := "?"                 # which map the camera is on
var _room := ""                  # indoors: the room the close-up frames
var _fade := ColorRect.new()     # black while going through the door
var _marker := Sprite2D.new()    # bobbing arrow over the companion in the whole-map view
var _photo := PhotoMaker.new()
var _photo_busy := false         # taking a photo: close up first, then a shot without the UI
var _photo_taken := false
var _souvenir_tested := false
var _sound := Soundscape.new()
var travel := Travel.new()
var keepsakes := Keepsakes.new()
var notes := Notes.new()
var _hover := Label.new()        # under the mouse: which trip a postcard / souvenir came from, the notes
var _album := AlbumPanel.new()
var _album_btn := Button.new()
var _magazines := PanelContainer.new()
var _pack_panel := PanelContainer.new()
var _pack_btns := {}
var _leaving_home := false       # she decided to leave the little home: walking out of the gate
var _chosen := {}                # what she chose to do (her DSH tool): {spot, name, until (unix seconds), reason}
var _had_home := false           # this run has had the plugin's record (clothes in it change at the wardrobe)


func _ready() -> void:
	var single := SingleInstance.new()
	add_child(single)
	if not single.claim():
		Settings.log_line("main: 《旅行的大肥鱼》 is already open, showing that window instead")
		process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().quit()
		return
	DisplayServer.screen_set_keep_on(true)
	_rng.randomize()
	add_child(world)

	add_child(travel)
	travel.postcard_arrived.connect(_on_postcard)
	travel.came_back.connect(_on_came_back)
	travel.set_out.connect(_on_set_out)
	travel.went_out.connect(func(): _leaving_home = companion.visible)
	travel.tell_plugin.connect(func(msg): link.send(msg))
	var start: Array = world.data.get("start", [8, 7])
	if not travel.is_inside() and world.spots.has("gate"):
		start = world.spots["gate"]["cell"]          # out or away: she will come in through the gate
	companion.setup(world, Vector2i(int(start[0]), int(start[1])))
	world.sort_root.add_child(companion)
	companion.wear(Settings.wear if Settings.wear != "" else str(travel.data.get("outfit", "maid")), true)
	notes.setup(travel)
	add_child(notes)
	keepsakes.setup(world, travel, notes, companion)
	world.add_child(keepsakes)
	var ambient := Ambient.new()
	ambient.setup(world, companion)
	world.add_child(ambient)
	_sound.setup(world, companion, ambient)
	world.add_child(_sound)

	_near = Settings.start_near
	_zoom = _target_zoom()
	camera.zoom = Vector2.ONE * _zoom
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 2.5
	add_child(camera)
	camera.make_current()
	_follow_area()

	add_child(link)
	link.linked.connect(_on_linked)
	link.unlinked.connect(_on_unlinked)
	link.message.connect(_on_message)

	_build_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	add_child(_photo)

	if Settings.force_state != "":
		var p := Settings.force_state.split(":")
		_state = {"state": p[0], "activity": p[1] if p.size() > 1 else null}
		_forced = true
	if Settings.open_settings:
		_open_panel()


func _build_ui() -> void:
	_ui.layer = 10
	add_child(_ui)

	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 14:
			var d := Vector2(x - 6.5, y - 6.5).length()
			if d <= 6.5:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(6.5 - d, 0.0, 1.0)))
	_dot.texture = ImageTexture.create_from_image(img)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.visible = not Settings.clean
	_ui.add_child(_dot)

	for l in [_toast, _debug]:
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 6)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(l)
	_toast.visible = false
	_hover.add_theme_font_size_override("font_size", 20)
	_hover.add_theme_color_override("font_color", Color8(80, 62, 52))
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color(0.98, 0.95, 0.86, 0.96)
	tag.border_color = Color8(150, 120, 96)
	tag.set_border_width_all(1)
	tag.set_corner_radius_all(4)
	tag.set_content_margin_all(6)
	_hover.add_theme_stylebox_override("normal", tag)
	_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover.visible = false
	_ui.add_child(_hover)
	_debug.position = Vector2(16, 10)
	_debug.visible = Settings.debug

	_marker.texture = _marker_texture()
	_marker.scale = Vector2.ONE * 4.0
	_marker.visible = false
	_ui.add_child(_marker)
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_ui.add_child(_fade)

	_album_btn.position = Vector2(16, 16)
	_album_btn.add_theme_font_size_override("font_size", 20)
	_album_btn.focus_mode = Control.FOCUS_NONE
	_album_btn.visible = not Settings.clean
	_album_btn.pressed.connect(func(): _album.open())
	_ui.add_child(_album_btn)
	_update_album_btn()
	travel.changed.connect(_update_album_btn)
	_album.travel = travel
	_album.visible = false
	_ui.add_child(_album)
	_build_magazines()
	_build_pack_panel()

	_panel = SettingsPanel.new()
	_panel.visible = false
	_panel.saved.connect(_on_settings_saved)
	_ui.add_child(_panel)


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size


## Window size changed (or first frame): things at the edges go to the edges, the rest stays in the middle.
func _layout() -> void:
	var vis := _view()
	var mid := ((vis - BASE) / 2.0).floor()
	_dot.position = vis - Vector2(26, 26)
	_toast.position = Vector2(20, vis.y - 40)
	_fade.size = vis
	_magazines.position = Vector2(440, 170) + mid
	_pack_panel.position = Vector2(410, 210) + mid
	_album.fit(vis)


func _update_album_btn() -> void:
	var n: int = travel.data["unseen"]
	_album_btn.text = "旅行相册" + ("（新 %d）" % n if n > 0 else "")


## Put a travel magazine on the coffee table (or take it away). She only learns of it by looking (her DSH
## tools show what is in the house) or because the user tells her; going or not is up to her.
func _build_magazines() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_magazines.add_child(box)
	var title := Label.new()
	title.text = "在茶几上放一本旅行杂志"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for id in travel.places:
		if not travel.can_go(id) or travel.is_short_trip(id):
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(148, 0)
		b.text = "《%s》" % travel.places[id].get("short", id)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func():
			travel.set_magazine(id)
			_magazines.visible = false
			_show_toast("《%s》放在茶几上了。可以跟她提一句哦" % travel.places[id].get("short", id), 5.0))
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for pair in [["收起来", true], ["算了", false]]:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = pair[0]
		b.add_theme_font_size_override("font_size", 20)
		var take: bool = pair[1]
		b.pressed.connect(func():
			if take:
				travel.set_magazine("")
			_magazines.visible = false)
		row.add_child(b)
	_magazines.visible = false
	_ui.add_child(_magazines)


func _build_pack_panel() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_pack_panel.add_child(box)
	var title := Label.new()
	title.text = "门口玄关的小行囊（最多替她备好 2 样，下次出门自动背走）"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for id in Travel.PACK_ORDER:
		var info: Dictionary = Travel.PACK_ITEMS[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(220, 48)
		b.add_theme_font_size_override("font_size", 17)
		b.tooltip_text = str(info.get("effect", ""))
		var item_id := str(id)
		b.pressed.connect(func():
			if travel.is_away():
				_show_toast("她正在外面旅行呢，等她回家再整理小行囊吧", 3.5)
				return
			var added := travel.toggle_pack_item(item_id)
			_sound.play_sfx("chime_soft")
			_refresh_pack_panel()
			_show_toast(("已把「%s」装进玄关小行囊（%s）" % [info["name"], info["effect"]]) if added else ("已把「%s」放回原处" % info["name"]), 4.0))
		grid.add_child(b)
		_pack_btns[item_id] = b
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var clear_btn := Button.new()
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.text = "清空小行囊"
	clear_btn.add_theme_font_size_override("font_size", 18)
	clear_btn.pressed.connect(func():
		travel.set_pack([])
		_refresh_pack_panel()
		_show_toast("玄关小行囊已经清空放回原位啦", 3.5))
	row.add_child(clear_btn)
	var close_btn := Button.new()
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.text = "装好啦"
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(func(): _pack_panel.visible = false)
	row.add_child(close_btn)
	_pack_panel.visible = false
	travel.changed.connect(_refresh_pack_panel)
	_refresh_pack_panel()
	_ui.add_child(_pack_panel)


func _refresh_pack_panel() -> void:
	var cur := travel.pack_ids()
	for id in Travel.PACK_ORDER:
		if _pack_btns.has(id):
			var info: Dictionary = Travel.PACK_ITEMS[id]
			var on := cur.has(id)
			var btn: Button = _pack_btns[id]
			btn.text = ("%s ✓ 已装" if on else "%s") % str(info["name"])


func _on_postcard(trip: Dictionary) -> void:
	var p: Dictionary = travel.places.get(trip["place"], {})
	var who := str(trip.get("to", "")).strip_edges()
	var comp := str(trip.get("companion", "")).strip_edges()
	var ctxt := ("（与" + comp + "同行）") if comp != "" else ""
	if who != "":
		_show_toast("收到一张从%s寄给%s的明信片%s！点左上角「旅行相册」看看" % [p.get("short", ""), who, ctxt], 8.0)
	else:
		_show_toast("收到一张从%s寄来的明信片%s！点左上角「旅行相册」看看" % [p.get("short", ""), ctxt], 8.0)


func _use_souvenir(pid: String, quiet_toast := false) -> void:
	if pid == "":
		return
	keepsakes.trigger(pid)
	var meta: Dictionary = SOUVENIR_META.get(pid, {})
	_sound.play_sfx(str(meta.get("sfx", "chime_soft")))
	if quiet_toast:
		return
	var msg := ""
	if pid == "xuexiang":
		msg = str(meta.get("toast_on" if keepsakes.is_snow_lamp_on() else "toast_off", ""))
	elif pid == "harbin":
		msg = str(meta.get("toast_on" if keepsakes.is_ice_lamp_on() else "toast_off", ""))
	elif pid == "huaniaodao":
		msg = str(meta.get("toast_on" if keepsakes.is_lighthouse_on() else "toast_off", ""))
	elif pid == "luoyang":
		msg = str(meta.get("toast_on" if keepsakes.is_peony_lamp_on() else "toast_off", ""))
	else:
		msg = str(meta.get("toast", ""))
	if msg != "":
		_show_toast(msg, 4.0)


func _on_came_back(trip: Dictionary) -> void:
	var p: Dictionary = travel.places.get(trip["place"], {})
	companion.visible = true
	var comp := str(trip.get("companion", "")).strip_edges()
	var with_txt := ("和" + comp + "一起") if comp != "" else ""
	if bool(trip.get("short_trip", false)):
		var find_item := str(trip.get("find", ""))
		var ftxt := ("，捡回了" + find_item) if find_item != "" else ""
		_show_toast("她%s从%s散步回来了%s" % [with_txt, p.get("name", "附近公园"), ftxt], 8.0)
		return
	var got: String = ("，带回了" + trip["souvenir"]) if trip["souvenir"] != "" else ""
	_show_toast("她%s从%s回来了%s" % [with_txt, p.get("short", ""), got], 8.0)


## Remote: she decided to go (her tool, kept by the plugin); if she is in sight she walks out of the gate first.
func _on_set_out(trip: Dictionary) -> void:
	_chosen = {}
	if companion.visible:
		travel.leaving = trip["place"]

func _show_toast(text: String, seconds := 3.0) -> void:
	if Settings.clean:
		return
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_t = seconds


# ------------------------------------------------------------------ link

func _on_linked(host_name: String) -> void:
	_set_frozen(false)
	_show_toast("已连上电脑 %s" % host_name)
	if link.welcome.get("keeper", false):
		# what can be done here and how many postcards the wall holds, for the plugin that keeps the home
		link.send({"t": "world", "activities": _activities().map(_activity_name),
			"wall_slots": keepsakes.info().get("wall_slots", []).size()})
		# a plugin with no record yet gets the one this window kept (once; a copy stays here)
		if link.welcome.get("fresh", false) and Settings.travel_save and not travel.remote \
				and not OS.has_feature("web") and not travel.data["trips"].is_empty():
			Settings.log_line("travel: handing the record over to the plugin (%d trips)" % travel.data["trips"].size())
			travel.quiet_next = 2
			link.send({"t": "seed", "data": travel.data})


func _on_unlinked(graceful: bool, reason: String) -> void:
	if _forced:
		return
	if Settings.on_disconnect == "freeze":
		_set_frozen(true)
	else:
		_state = {"state": "idle", "activity": null}
	_show_toast("和电脑断开了（%s）" % ("电脑退出" if graceful else "连接中断"))
	Settings.log_line("main: unlinked %s, %s" % [reason, "frozen" if _frozen else "living on"])


func _on_message(msg: Dictionary) -> void:
	if _forced:
		return
	match msg.get("t"):
		"state":
			_state = {"state": str(msg.get("state", "idle")), "activity": msg.get("activity")}
			if Settings.debug:
				Settings.log_line("main: state %s %s" % [_state["state"], _state["activity"]])
		"chat":
			if msg.get("dir") == "out" and not _frozen:
				companion.pop_heart()
		"photo":
			take_photo()
		"home":
			if msg.get("data") is Dictionary:
				var first := not _had_home
				_had_home = true
				travel.apply_remote(msg["data"])
				_apply_chosen(msg["data"].get("chosen"))
				companion.wear(str(travel.data.get("outfit", "maid")), first)
		"cmd":
			if msg.get("op") == "photo":
				_reply_photo(msg)
				return
			if msg.get("op") == "facts":
				link.send({"t": "reply", "id": msg.get("id"), "ok": true, "facts": _facts()})
				return
			var why := _do_cmd(str(msg.get("op", "")), msg)
			link.send({"t": "reply", "id": msg.get("id"), "ok": why == "", "why": why, "world": _world_report()})


## Her photo tool: the window as it is now (without the buttons and notes), for her to see herself. Away on a
## trip nobody is home, so she gets the scenic view on the road (or her postcard once halfway).
func _reply_photo(msg: Dictionary) -> void:
	var why := ""
	var image := ""
	var kind := "window"
	var a := travel.away()
	if not a.is_empty():
		var card: String = travel.postcard_tex_name(a)
		if card == "" or not ResourceLoader.exists(Travel.DIR + card):
			why = "no_postcard_yet"
		else:
			kind = "stroll" if bool(a.get("short_trip", false)) else ("postcard" if a["postcard"] else "on_road")
			image = Marshalls.raw_to_base64((load(Travel.DIR + card) as Texture2D).get_image().save_jpg_to_buffer(0.85))
	else:
		_ui.visible = false
		# a minimized window is not drawn: draw this one frame anyway, just for the photo
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
			RenderingServer.force_draw(false)
		else:
			await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		_ui.visible = true
		if shot == null or shot.is_empty() or shot.get_width() < 64:
			why = "minimized"
		else:
			var k := 1280.0 / maxi(shot.get_width(), shot.get_height())     # a tall window gives a tall shot
			if k < 1.0:
				shot.resize(roundi(shot.get_width() * k), roundi(shot.get_height() * k), Image.INTERPOLATE_LANCZOS)
			image = Marshalls.raw_to_base64(shot.save_jpg_to_buffer(0.85))
	var reply := {"t": "reply", "id": msg.get("id"), "ok": why == "", "why": why, "image": image, "mime": "image/jpeg",
		"kind": kind, "facts": _facts()}
	if not travel.remote:
		reply["world"] = _world_report()          # an old plugin words the window's own report
	link.send(reply)


## Remote: what she chose to do, from the plugin ({name, until, reason} or null).
func _apply_chosen(c) -> void:
	if not (c is Dictionary):
		_chosen = {}
		return
	var res := _resolve_activity(str(c.get("name", "")))
	if res.is_empty():
		_chosen = {}
		return
	var until := float(c.get("until", 0))
	var same := str(_chosen.get("name", "")) == str(c.get("name", res["name"])) \
		and absf(float(_chosen.get("until", 0)) - until) < 1.0
	_chosen = {"spot": res["spot"], "name": str(c.get("name", res["name"])), "until": until,
		"reason": str(c.get("reason", "")), "souvenir": res["souvenir"], "festive": str(res.get("festive", "")),
		"triggered": bool(_chosen.get("triggered", false)) if same else false}


## What only this window knows, for the plugin's report: the weather, where she is standing, whether she got
## to what she chose.
func _facts() -> Dictionary:
	var label: String = world.spots.get(companion.at_spot, {}).get("label", "")
	return {"hour": snappedf(Settings.hour_now(), 0.01), "weather": world.weather.name_now(), "season": world.season,
		"at": label.get_slice("：", label.get_slice_count("：") - 1) if travel.is_inside() and companion.visible else "",
		"arrived": not _chosen.is_empty() and companion.at_spot == _chosen["spot"] and not companion.is_busy_walking()}


## Her own decisions through her DSH tools (supplement 4): nothing here happens unless she calls one.
## Returns "" when done, else why not.
func _do_cmd(op: String, msg: Dictionary) -> String:
	var busy := "away" if travel.is_away() else ("leaving" if travel.leaving != "" or _leaving_home else "")
	match op:
		"look":
			return ""
		"do":
			if busy != "":
				return busy
			if not travel.is_inside():
				return "outside"
			var res := _resolve_activity(str(msg.get("activity", "")))
			if res.is_empty():
				return "unknown_activity"
			var minutes := clampf(float(msg.get("minutes", 20)), 1.0, 240.0)
			var now_u := Time.get_unix_time_from_system()
			_chosen = {"spot": res["spot"], "name": res["name"], "until": now_u + minutes * 60.0,
				"reason": str(msg.get("reason", "")).left(100), "souvenir": res["souvenir"],
				"festive": str(res.get("festive", "")), "triggered": false}
			var rname := str(res["name"])
			if not travel.remote and (rname.contains("做饭") or rname.contains("汤圆") or rname.contains("饺子")):
				var dname := "桂花甜汤圆" if rname.contains("汤圆") else ("热腾腾水饺" if rname.contains("饺子") else "家常热菜")
				travel.data["stoveWarm"] = {"dish": dname, "at": now_u, "until": now_u + maxf(minutes * 60.0, 7200.0)}
			Settings.log_line("home: she chose %s (%s) for %d min" % [res["name"], res["spot"], int(minutes)])
			return ""
		"enter":
			if busy != "":
				return busy
			if travel.is_inside():
				return "already_inside"
			travel.set_inside(true)
			return ""
		"leave":
			if busy != "":
				return busy
			if not travel.is_inside():
				return "not_inside"
			_leaving_home = true
			_chosen = {}
			return ""
		"stroll":
			if busy != "":
				return busy
			var sp := str(msg.get("place", "park"))
			if sp == "":
				sp = "park"
			if not travel.can_go(sp):
				return "unknown_place"
			travel.go(sp, str(msg.get("message", "")), 0.0, "")
			_chosen = {}
			return ""
		"travel":
			if busy != "":
				return busy
			var tp := str(msg.get("place", ""))
			if not travel.can_go(tp):
				return "unknown_place"
			if not travel.in_season(tp):
				return "wrong_season"
			travel.go(tp, str(msg.get("message", "")), 0.0, str(msg.get("to", "")))
			_chosen = {}
			return ""
		"come_back":
			if not travel.is_away():
				return "not_away"
			travel.come_back_early(str(msg.get("keep", "photo")))
			return ""
		"postcard":
			if not travel.is_away():
				return "not_away"
			if bool(travel.away().get("short_trip", false)):
				return "short_trip_no_postcard"
			if travel.away()["postcard"]:
				return "postcard_sent"
			travel.write_postcard(str(msg.get("text", "")), msg.get("to", null))
			return ""
		"gift":
			if busy != "":
				return busy
			if not travel.is_inside():
				return "outside"
			return travel.gift_souvenir(str(msg.get("item", "")), str(msg.get("to", "")), str(msg.get("message", "")))
		"pack":
			if busy != "":
				return busy
			if str(msg.get("action", "pack")) == "clear":
				travel.set_pack([])
			elif msg.get("items") is Array:
				travel.set_pack(msg["items"])
			return ""
		"note":
			if busy != "":
				return busy
			if not travel.is_inside():
				return "outside"
			var words := str(msg.get("text", "")).strip_edges().left(Notes.MAX_CHARS)
			if words == "":
				return "empty_note"
			return "" if notes.write(words, str(msg.get("to", ""))) else "note_failed"
	return "unknown_op"


## Spots she can choose to spend time at (not doors and gates).
func _activities() -> Array:
	return world.spots.keys().filter(func(k):
		var s: Dictionary = world.spots[k]
		return not s.get("hidden", false) and not k in ["door", "gate", "door_in"] and s.has("label"))


func _activity_name(spot: String) -> String:
	var s: Dictionary = world.spots.get(spot, {})
	var label: String = s.get("label", spot)
	return s.get("do", label.get_slice("：", label.get_slice_count("：") - 1))


func _souvenir_spot(pid: String) -> String:
	var want := str(SOUVENIR_META.get(pid, {}).get("spot", "souvenirs"))
	return want if world.spots.has(want) else ("souvenirs" if world.spots.has("souvenirs") else "")


func _all_activity_names() -> Array:
	var out := _activities().map(_activity_name)
	var fk := str(Almanac.festival().get("kind", ""))
	if world.season == "winter" or fk in ["dongzhi", "yuanxiao", "newyear", "spring_festival", "winter_warm", "laba"]:
		if not out.has("煮甜汤圆"):
			out.append("煮甜汤圆")
	if world.season == "winter" or fk in ["dongzhi", "xiaonian", "chuxi", "spring_festival"]:
		if not out.has("包热饺子"):
			out.append("包热饺子")
	if world.season == "winter" and (world.weather.kind == Weather.Kind.SNOW or world.weather.cover > 0.12 or fk != ""):
		if not out.has("堆小雪人"):
			out.append("堆小雪人")
	if fk in ["dongzhi", "newyear", "xiaonian", "chuxi", "spring_festival", "yuanxiao", "zhongqiu", "anniversary", "winter_warm"]:
		if not out.has("点亮门廊红灯笼"):
			out.append("点亮门廊红灯笼")
	if fk == "zhongqiu" and not out.has("赏月吃月饼"):
		out.append("赏月吃月饼")
	for pid in travel.souvenirs():
		var act := travel.souvenir_action(str(pid))
		if act != "" and not out.has(act):
			out.append(act)
	return out


func _resolve_activity(text: String) -> Dictionary:
	text = text.strip_edges()
	if text == "":
		return {}
	if (text.contains("看雨") or text.contains("听雨")) and world.spots.has("sofa"):
		return {"spot": "sofa", "name": "在窗边看雨", "souvenir": "", "festive": ""}
	if text.contains("汤圆") and world.spots.has("cook"):
		return {"spot": "cook", "name": "煮甜汤圆", "souvenir": "", "festive": "tangyuan"}
	if text.contains("饺子") and world.spots.has("cook"):
		return {"spot": "cook", "name": "包热饺子", "souvenir": "", "festive": "jiaozi"}
	if text.contains("雪人") and world.spots.has("front"):
		return {"spot": "front", "name": "堆小雪人", "souvenir": "", "festive": "snowman"}
	if (text.contains("红灯笼") or text.contains("门廊灯笼")) and world.spots.has("front"):
		return {"spot": "front", "name": "点亮门廊红灯笼", "souvenir": "", "festive": "lantern"}
	if (text.contains("月饼") or text.contains("赏月")) and world.spots.has("bench"):
		return {"spot": "bench", "name": "赏月吃月饼", "souvenir": "", "festive": "mooncake"}
	for k in _activities():
		var n := _activity_name(k)
		if n == text:
			return {"spot": k, "name": n, "souvenir": ""}
	for pid in travel.souvenirs():
		var act := travel.souvenir_action(str(pid))
		var spot := _souvenir_spot(str(pid))
		if act != "" and act == text and spot != "":
			return {"spot": spot, "name": act, "souvenir": str(pid)}
	for k in _activities():
		var n := _activity_name(k)
		if n.contains(text) or text.contains(n):
			return {"spot": k, "name": n, "souvenir": ""}
	for pid in travel.souvenirs():
		var act := travel.souvenir_action(str(pid))
		var sname := str(travel.places.get(pid, {}).get("souvenir", ""))
		var spot := _souvenir_spot(str(pid))
		if spot != "" and act != "" and (act.contains(text) or text.contains(act)
				or (sname != "" and (sname.contains(text) or text.contains(sname)))):
			return {"spot": spot, "name": act, "souvenir": str(pid)}
	return {}


func _find_activity(text: String) -> String:
	var res := _resolve_activity(text)
	return str(res.get("spot", ""))


func _chosen_active() -> bool:
	if _chosen.is_empty():
		return false
	if Time.get_unix_time_from_system() < float(_chosen["until"]) and world.spots.has(_chosen["spot"]):
		return true
	_chosen = {}
	return false


## What she sees when she looks at the little home (facts only; the plugin words them).
func _world_report() -> Dictionary:
	var a := travel.away()
	var places := []
	for id in travel.places:
		if travel.can_go(id):
			places.append({"id": id, "name": travel.places[id].get("name", id)})
	var label: String = world.spots.get(companion.at_spot, {}).get("label", "")
	var r := {
		"inside": travel.is_inside(), "leaving": travel.leaving != "" or _leaving_home,
		"hour": snappedf(Settings.hour_now(), 0.01), "weather": world.weather.name_now(), "season": world.season,
		"at": label.get_slice("：", label.get_slice_count("：") - 1) if travel.is_inside() and companion.visible else "",
		"places": places, "trips": travel.data["trips"].filter(func(t): return t["home"]).size(),
		"postcards": travel.trips_with_postcards().size(),
		"wall_postcards": travel.wall_trips().size(),
		"sent_to": travel.sent_to_labels(),
		"souvenirs": travel.souvenirs().map(func(p): return travel.places.get(p, {}).get("souvenir", p)),
		"wall": travel.wall_labels(keepsakes.info().get("wall_slots", []).size()), "shelf": travel.shelf_labels(),
		"away": null, "magazine": null, "doing": null, "activities": _all_activity_names(),
	}
	if _chosen_active() and travel.is_inside():
		r["doing"] = {"name": _chosen["name"], "reason": _chosen["reason"],
			"arrived": companion.at_spot == _chosen["spot"] and not companion.is_busy_walking(),
			"minutes_left": ceili((float(_chosen["until"]) - Time.get_unix_time_from_system()) / 60.0)}
	if not a.is_empty():
		r["away"] = {"place": a["place"], "name": travel.places.get(a["place"], {}).get("name", a["place"]),
			"left": a["left"], "back": a["back"], "postcard": a["postcard"], "wrote": a["message"] != "",
			"to": str(a.get("to", "")), "scenic": travel.scenic_note(a)}
	var mag: String = travel.data["magazine"]
	if mag != "":
		r["magazine"] = {"id": mag, "name": travel.places.get(mag, {}).get("short", mag), "new": travel.take_magazine_news()}
	# notes on the coffee table: read to her only when she is in the little home
	r["notes"] = notes.take() if travel.is_inside() else []
	r["notes_waiting"] = notes.unread_count()
	return r


func _set_frozen(on: bool) -> void:
	_frozen = on
	world.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


# ------------------------------------------------------------------ what to do

func _decide() -> Dictionary:
	var a = _state.get("activity")
	var st: String = _state.get("state", "idle")
	var at: String = world.data.get("state_spots", {}).get(st, "front" if st == "waiting" else "desk")
	match st:
		"waiting":
			return {"spot": at, "anim": "wait", "bubble": "alert", "urgent": true}
		"error":
			return {"spot": at, "anim": "error", "bubble": "error"}
		"chatting":
			# a world may name a seat to chat on (state_spots.chatting); otherwise right here. Doing something
			# she chose, she looks at her phone right there (on the swing, by the pond), not in bed though.
			var seat: String = world.data.get("state_spots", {}).get("chatting", "")
			if _chosen_active() and world.spots[_chosen["spot"]].get("anim", "") != "sleep":
				seat = _chosen["spot"]
			return {"spot": seat, "anim": "phone", "bubble": CHAT_BUBBLES.get(a, "dots"), "sit_ok": true}
		"working":
			return {"spot": at, "anim": "type", "bubble": WORK_ICONS.get(a, "tool")}
		"thinking":
			return {"spot": at, "anim": "think", "bubble": "think"}
		"done":
			return {"spot": "", "anim": "cheer", "bubble": "note"}
	if _chosen_active():
		_idle_spot = ""
		return _activity(_chosen["spot"])
	if Settings.force_spot != "" and world.spots.has(Settings.force_spot):
		return _activity(Settings.force_spot)
	if not Settings.tour.is_empty():
		return _activity(Settings.tour[int(_clock / Settings.tour_every) % Settings.tour.size()])
	if Settings.is_night():
		_idle_spot = ""
		return {"spot": "sleep" if world.spots.has("sleep") else "bed", "anim": "sleep", "bubble": "sleep"}
	# the day's routine (meals, bath) from the world data; not in a calm world, where she picks meals herself
	var h := Settings.hour_now()
	for r in (world.data.get("routine", []) if not world.data.has("calm_life") else []):
		if h >= float(r[0]) and h < float(r[1]) and world.spots.has(r[2]):
			_idle_spot = ""
			return _activity(r[2])
	return _idle_life()


## An activity at a spot, with the animation and bubble the spot asks for.
func _activity(spot: String) -> Dictionary:
	var s: Dictionary = world.spots.get(spot, {})
	return {"spot": spot, "anim": s.get("anim", "stand"), "bubble": s.get("bubble", ""), "stroll": true}


## [spot, anim, weight] lists: from the world data when it has them ([spot, weight]), else the built-in ones.
func _life(key: String, fallback: Array) -> Array:
	if not world.data.has(key):
		return fallback
	var out := []
	for e in world.data[key]:
		if world.spots.has(e[0]):
			out.append([e[0], world.spots[e[0]].get("anim", "stand"), int(e[1])])
	return out


func _idle_life() -> Dictionary:
	var life: Array = _life("idle_life", IDLE_LIFE)
	match world.weather.kind:
		Weather.Kind.RAIN: life = _life("idle_rain", IDLE_RAIN)
		Weather.Kind.SNOW: life = _life("idle_snow", IDLE_SNOW)
	var calm := world.data.has("calm_life")
	if calm:
		# free version: on her own only small things (sitting, standing at the door), long stays; in rain or
		# snow indoors when there is an inside
		life = _life("calm_life", [])
		if world.weather.keeps_indoors() and world.indoor.size.x > 0.0:
			var inside := life.filter(func(e):
				var c: Array = world.spots[e[0]]["cell"]
				return world.indoor.has_point(world.feet(Vector2i(int(c[0]), int(c[1])))))
			life = inside if not inside.is_empty() else life
	var allowed := life.any(func(e): return e[0] == _idle_spot)
	if _idle_spot == "" or _clock > _idle_until or not allowed:
		var total := 0
		for e in life:
			if e[0] != _idle_spot:
				total += e[2]
		var pick := _rng.randi_range(1, total)
		for e in life:
			if e[0] == _idle_spot:
				continue
			pick -= e[2]
			if pick <= 0:
				_idle_spot = e[0]
				break
		_idle_until = _clock + (_rng.randf_range(300.0, 600.0) if calm else _rng.randf_range(30.0, 60.0))
	for e in life:
		if e[0] == _idle_spot:
			return {"spot": e[0], "anim": e[1], "bubble": world.spots[e[0]].get("bubble", ""), "stroll": true}
	return {"spot": "", "anim": "stand", "bubble": "", "stroll": true}


# ------------------------------------------------------------------ frame loop

func _process(delta: float) -> void:
	_clock += delta
	if not _frozen:
		if travel.leaving != "" or _leaving_home:
			# off on a trip or just out: through the gate, then the home is empty until she comes back in
			companion.perform({"spot": "gate", "anim": "stand"})
			if companion.at_spot == "gate" and not companion.is_busy_walking():
				if travel.leaving != "":
					travel.set_off()
				else:
					_leaving_home = false
					travel.set_inside(false)
				companion.visible = false
		elif not travel.is_inside():
			companion.visible = false
		else:
			companion.visible = true
			companion.perform(_decide())
			if _chosen_active() and not bool(_chosen.get("triggered", false)) \
					and companion.at_spot == _chosen["spot"] and not companion.is_busy_walking():
				if str(_chosen.get("souvenir", "")) != "":
					_chosen["triggered"] = true
					_use_souvenir(str(_chosen["souvenir"]))
				elif str(_chosen.get("festive", "")) != "":
					_chosen["triggered"] = true
					var fa := str(_chosen["festive"])
					keepsakes.trigger_festive(fa)
					_sound.play_sfx("chime_soft")
		world.nobody_home = not companion.visible
		world.occupied_room = world.room_at(companion.position)
		# she fades out passing through the door
		var p := companion.position
		var in_door := world.doorway.has_point(p) and p.y > world.indoor.end.y and p.y < world.doorway.end.y - 4.0
		companion.modulate.a = move_toward(companion.modulate.a, 0.0 if in_door else 1.0, delta * 6.0)
		_fade.modulate.a = companion.warp_fade()
		_follow_area()
		var target := _target_zoom()
		_zoom = lerpf(_zoom, target, minf(delta * ZOOM_SPEED, 1.0))
		if absf(_zoom - target) < 0.01:
			_zoom = target
		camera.zoom = Vector2.ONE * _zoom
		var near_t := clampf((_zoom - _far_zoom()) / maxf(_near_zoom() - _far_zoom(), 0.01), 0.0, 1.0)
		if Settings.camera_at.x >= 0.0:
			camera.position = Settings.camera_at
		else:
			# far view looks at the whole map; close up follows the companion (indoors: frames its room)
			camera.position = _far_point().lerp(_near_point(), near_t)
		_update_marker(1.0 - near_t)

	match link.status:
		FrameLink.Status.LINKED:
			_dot.modulate = Color(0.4, 0.9, 0.5, maxf(_dot.modulate.a - delta * 0.25, 0.0))
		FrameLink.Status.DENIED:
			_dot.modulate = Color(0.95, 0.35, 0.3, 0.8)
		FrameLink.Status.NO_CODE:
			_dot.modulate = Color(0.95, 0.75, 0.3, 0.6)
		_:
			_dot.modulate = Color(0.7, 0.7, 0.75, 0.45)

	_update_hover()

	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t < 1.0:
			_toast.modulate.a = maxf(_toast_t, 0.0)
		if _toast_t <= 0.0:
			_toast.visible = false

	if _debug.visible:
		_debug.text = "%s %s | %s %s | %s | %s | %02d:%02d | %s %s 月%.2f 雪%.2f | %d fps 贴图%dMB 内存%dMB%s" % [
			_state["state"], _state["activity"] if _state["activity"] != null else "", _area, _room,
			world.spots.get(companion.at_spot, {}).get("label", companion.at_spot), link.status_text(), int(Settings.hour_now()), int(fmod(Settings.hour_now(), 1.0) * 60.0),
			world.season, world.weather.name_now(), Almanac.moon_phase(), world.weather.cover,
			Engine.get_frames_per_second(), _mb(Performance.RENDER_TEXTURE_MEM_USED), _mb(Performance.MEMORY_STATIC),
			" | 定格" if _frozen else ""]
	if Settings.perf_every > 0.0:
		_perf_log(delta)

	if _press_at >= 0.0 and _clock - _press_at > LONG_PRESS and not _panel.visible:
		_press_at = -1.0
		_open_panel()
	if _panel.visible:
		_panel.set_status(link.status_text())

	if Settings.screenshot_path != "" and not _shot_done and _clock > Settings.screenshot_after * (_shots + 1):
		# a path containing %d keeps taking numbered shots every screenshot_after seconds
		var many := Settings.screenshot_path.contains("%")
		var path := Settings.screenshot_path % _shots if many else Settings.screenshot_path
		get_viewport().get_texture().get_image().save_png(path)
		_shots += 1
		_shot_done = not many
		Settings.log_line("screenshot: %s" % path)
	if Settings.test_souvenir != "" and not _souvenir_tested and _clock > 0.8 and (_area == "house" or _clock > 6.0):
		_souvenir_tested = true
		for pid in Settings.test_souvenir.split(",", false):
			_use_souvenir(pid.strip_edges())
	if Settings.album_after > 0.0 and _clock > Settings.album_after:
		Settings.album_after = 0.0
		var af := "*" if Settings.album_filter in ["", "*"] else ("" if Settings.album_filter == "home" else Settings.album_filter)
		_album.open({}, af, Settings.album_place if Settings.album_place != "" else "*")
		if Settings.album_world:
			_album.set_world_mode(true)
		elif Settings.album_journal:
			_album.set_journal_mode(true)
		elif Settings.album_back:
			_album.turn_card()
	if Settings.photo_after > 0.0 and _clock > Settings.photo_after and not _photo_taken:
		_photo_taken = true
		take_photo()
	if Settings.minimize_after > 0.0 and _clock > Settings.minimize_after:
		Settings.minimize_after = 0.0
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		Settings.log_line("test: window minimized")
	if Settings.quit_after > 0.0 and _clock > Settings.quit_after:
		get_tree().quit()


## Zoom where the map the companion is on fills the window (all of it in a 1280 x 800 window; in a window
## of another shape the map is cropped and the camera follows her).
func _far_zoom() -> float:
	var s := world.area_rect(companion.position).size
	var v := _view()
	return maxf(v.x / s.x, v.y / s.y)


## The whole-map view looks at her (the camera limits keep it on the map; when the map just fits, that is the
## middle); with nobody to look at, the middle of the map.
func _far_point() -> Vector2:
	if not companion.visible:
		return world.area_rect(companion.position).get_center()
	return companion.position + Vector2(0, -companion.height() * 0.5)


## Close-up zoom: indoors the largest whole zoom that still shows the companion's room with its walls;
## outdoors the zoom from the settings. Never less than the map filling the window.
func _near_zoom() -> float:
	var r := _room_frame()
	if r.size.x <= 0.0:
		return maxf(float(Settings.zoom), _far_zoom())
	var v := _view()
	return maxf(minf(minf(floorf(minf(v.x / r.size.x, v.y / r.size.y)), Settings.zoom), 6.0), _far_zoom())


func _near_point() -> Vector2:
	var r := _room_frame()
	if r.size.x > 0.0:
		return r.get_center()
	return companion.position + Vector2(0, -companion.height() * 0.5)


func _room_frame() -> Rect2:
	if _room == "" or not world.rooms.has(_room):
		return Rect2()
	return (world.rooms[_room] as Rect2).grow(world.tile)


## Keeps the camera on the companion's map, and notes which room it is in (kept while in a doorway).
func _follow_area() -> void:
	var p := companion.position
	var a := world.area_at(p)
	if a != _area:
		_area = a
		_room = ""
		var r := world.area_rect(p)
		camera.limit_left = int(r.position.x)
		camera.limit_top = int(r.position.y)
		camera.limit_right = int(r.end.x)
		camera.limit_bottom = int(r.end.y)
		_room = world.room_at(p)
		_zoom = _target_zoom()
		camera.zoom = Vector2.ONE * _zoom
		camera.position = _near_point() if _zoom > _far_zoom() else _far_point()
		camera.reset_smoothing()
	var room := world.room_at(p)
	if room != "":
		_room = room


## A photo of what the companion is doing (way A: no AI), saved under user://photos/.
func take_photo() -> void:
	if _photo_busy or _frozen:
		return
	_photo_busy = true
	var t := 0.0
	while t < 4.0 and (t < 1.6 or absf(_zoom - _target_zoom()) > 0.02 or companion.warp_fade() > 0.0):
		await get_tree().process_frame
		t += get_process_delta_time()
	_ui.visible = false
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	_ui.visible = true
	var focus := get_viewport().get_canvas_transform() * (companion.position + Vector2(0, -companion.height() * 0.5))
	var label: String = world.spots.get(companion.at_spot, {}).get("label", "")
	var when := Time.get_datetime_dict_from_system()
	var caption := "%d.%02d.%02d  %02d:%02d   %s" % [when["year"], when["month"], when["day"], int(Settings.hour_now()),
		int(fmod(Settings.hour_now(), 1.0) * 60.0), label.get_slice("：", label.get_slice_count("：") - 1)]
	var k := shot.get_width() / get_viewport().get_visible_rect().size.x     # window may be bigger than 1280 x 800
	await _photo.make(shot, focus * k, _zoom * k, caption)
	_show_toast("拍了一张照片")
	_photo_busy = false


func _target_zoom() -> float:
	var close: bool = _near or _photo_busy or (not _forced_far() and _state.get("state", "") in CLOSE_UP_STATES)
	return _near_zoom() if close else _far_zoom()


func _marker_texture() -> Texture2D:
	var rows := ["#######", "#yyyyy#", "##yyy##", " ##y## ", "  ###  ", "   #   "]
	var img := Image.create(7, 6, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 7:
			match rows[y][x]:
				"#": img.set_pixel(x, y, Color8(63, 38, 49))
				"y": img.set_pixel(x, y, Color8(255, 214, 90))
	return ImageTexture.create_from_image(img)


## The arrow over the companion's head in the whole-map view: same size on screen at any zoom.
func _update_marker(far_t: float) -> void:
	# no arrow while she is drawn into the furniture (it would sit on her face)
	_marker.visible = far_t > 0.05 and companion.warp_fade() < 0.05 and not world.scene_on and companion.visible
	if not _marker.visible:
		return
	var head := companion.position + Vector2(0, -companion.height() - 22.0)
	var at := get_viewport().get_canvas_transform() * head
	_marker.position = (at + Vector2(0, -absf(sin(_clock * 3.0)) * 10.0)).round()
	_marker.modulate.a = clampf(far_t * 1.5, 0.0, 1.0)


## The mouse on a postcard, souvenir or note: a little tag with its words ("11月12日·杭州").
func _update_hover() -> void:
	var screen := get_viewport().get_mouse_position()
	var p := get_viewport().get_canvas_transform().affine_inverse() * screen
	if Settings.hover_at.x >= 0.0:
		p = Settings.hover_at
		screen = get_viewport().get_canvas_transform() * p
	var text := "" if _panel.visible or _album.visible or _magazines.visible or _pack_panel.visible else keepsakes.label_at(p)
	_hover.visible = text != ""
	if text != "":
		_hover.text = text
		_hover.reset_size()
		_hover.position = (screen + Vector2(-_hover.size.x * 0.5, -_hover.size.y - 14.0)).clamp(
			Vector2(4, 4), _view() - Vector2(4, 4) - _hover.size)


func _mb(monitor: Performance.Monitor) -> int:
	return int(Performance.get_monitor(monitor) / 1048576.0)


## Tablet tests: every perf_every seconds, the slowest / average frame rate since the last line and memory.
var _perf_t := 0.0
var _perf_frames := 0
var _perf_worst := 0.0
func _perf_log(delta: float) -> void:
	if _clock < 3.0:
		return    # skip loading
	_perf_t += delta
	_perf_frames += 1
	_perf_worst = maxf(_perf_worst, delta)
	if _perf_t >= Settings.perf_every:
		Settings.log_line("perf: %s %s avg %.1f fps, slowest frame %.1f ms, textures %d MB, video %d MB, static %d MB" % [
			_area, "near" if _zoom > _far_zoom() + 0.01 else "far",
			_perf_frames / _perf_t, _perf_worst * 1000.0, _mb(Performance.RENDER_TEXTURE_MEM_USED),
			_mb(Performance.RENDER_VIDEO_MEM_USED), _mb(Performance.MEMORY_STATIC)])
		_perf_t = 0.0
		_perf_frames = 0
		_perf_worst = 0.0


func _forced_far() -> bool:
	return Settings.camera_at.x >= 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible or _album.visible or _magazines.visible or _pack_panel.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed and _press_at >= 0.0 and _clock - _press_at < 0.4:
			var world_p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var spid := keepsakes.souvenir_at(world_p)
			var gslot := keepsakes.gifted_at(world_p)
			var ctrip := keepsakes.card_at(world_p)
			var fhit := keepsakes.fest_hit(world_p)
			if spid != "":
				_use_souvenir(spid)
			elif fhit == "porch_lantern":
				var on := keepsakes.toggle_fest_lanterns()
				_sound.play_sfx("chime_soft")
				_show_toast("门廊挂起了暖融融的节日红灯笼" if on else "把门廊的节日红灯笼收起来了", 3.5)
			elif fhit == "snowman":
				_sound.play_sfx("chime_soft")
				_show_toast("院子里的小雪人戴着蓝灰毛线帽、围着暖橙小围巾，正冲你笑呢", 3.5)
			elif not gslot.is_empty():
				_show_toast("这件%s已经送给%s啦（以后再去还能带回新的）" % [str(gslot.get("name", "纪念品")), str(gslot.get("who", "家人"))], 4.0)
			elif not ctrip.is_empty():
				var pl_flt := "park" if bool(ctrip.get("short_trip", false)) else str(ctrip.get("place", "*"))
				_album.open(ctrip, "*", pl_flt)
			else:
				# a click on empty postcard wall / empty shelf opens the album, on the coffee table the magazines, on pack the pack panel
				var hit := keepsakes.hit(world_p)
				if hit == "world_box":
					_sound.play_sfx("chime_soft")
					_album.open()
					_album.set_world_mode(true)
				elif hit == "pack":
					_refresh_pack_panel()
					_pack_panel.visible = true
				elif hit == "wardrobe":
					var unlocked := travel.unlocked_accessories()
					if not unlocked.is_empty():
						_sound.play_sfx("chime_soft")
						var names := PackedStringArray()
						for u in unlocked:
							names.append("%s（%s）" % [str(u.get("name", "")), str(u.get("place_name", ""))])
						_show_toast("衣柜旅途小配饰：%s" % "、".join(names), 4.5)
				elif hit == "table":
					_magazines.visible = true
				elif hit != "":
					_album.open()
		if event.pressed:
			_press_at = _clock
			_press_pos = event.position
			if _clock - _last_tap < DOUBLE_TAP and event.position.distance_to(_last_tap_pos) < 80.0:
				_near = not _near
				_last_tap = -10.0
			else:
				_last_tap = _clock
				_last_tap_pos = event.position
		else:
			_press_at = -1.0
	elif event is InputEventMouseMotion and _press_at >= 0.0:
		if event.position.distance_to(_press_pos) > 40.0:
			_press_at = -1.0
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		_open_panel()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F2:
		take_photo()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_album.open()


func _open_panel() -> void:
	_panel.open(link.status_text())


func _on_settings_saved(link_changed: bool) -> void:
	_near = Settings.view == "near"
	if link_changed:
		link.restart()
	if _frozen and Settings.on_disconnect == "loop":
		_set_frozen(false)
		_state = {"state": "idle", "activity": null}
