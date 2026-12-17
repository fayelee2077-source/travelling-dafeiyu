class_name AlbumPanel
extends Control
## The travel album: one page per trip or nearby park stroll (newest first) — her postcard or stroll sketch
## (click to turn it over), the photo she brought back, the souvenir / small find, place-grouping tabs,
## recipient filter tabs, AND a full 《旅途手账》 recollection timeline filterable by companion & season.

const SEASON_WORDS := {"spring": "春", "summer": "夏", "autumn": "秋", "winter": "冬"}
const WEATHER_WORDS := {
	"clear": "晴", "cloudy": "阴", "rain": "细雨", "snow": "落雪",
	"storm": "大雨", "blizzard": "大雪", "aurora": "极光雪夜", "leaves": "秋风落叶",
}
const OUTFIT_WORDS := {"maid": "女仆裙", "winter": "冬装", "summer": "夏装", "rain": "雨衣"}

var travel: Travel
var _all_pages: Array = []
var _pages: Array = []
var _filter := "*"                   # "*" = all recipients, "" = kept for home, else recipient name
var _place_filter := "*"             # "*" = all places, "park" = nearby strolls, else place_id
var _i := 0
var _journal_mode := false           # true = 旅途手账时间轴
var _world_mode := false             # true = 远方字卡（小世界留念信匣）
var _j_comp := "*"                   # "*" = all, "__solo__" = solo, else companion name
var _j_season := "*"                 # "*" = all, or spring/summer/autumn/winter
var _w_kind := "*"                   # "*" = all kinds, or moment/dish/build/quote

var _card := PostcardView.new()
var _hint := Label.new()
var _mode_box := HBoxContainer.new()
var _btn_cards := Button.new()
var _btn_journal := Button.new()
var _btn_world := Button.new()
var _filter_box := HBoxContainer.new()
var _place_box := HFlowContainer.new()
var _photo := TextureRect.new()
var _photo_frame := ColorRect.new()
var _photo_note := Label.new()
var _title := Label.new()
var _info := Label.new()
var _souvenir := TextureRect.new()
var _prev := Button.new()
var _next := Button.new()
var _empty := Label.new()

var _journal_root := Control.new()
var _j_summary := Label.new()
var _j_filter_row := HFlowContainer.new()
var _j_scroll := ScrollContainer.new()
var _j_list := VBoxContainer.new()

var _tex_cache := {}
var _dim := ColorRect.new()


func _ready() -> void:
	size = Vector2(1280, 800)
	_dim.color = Color(0.12, 0.1, 0.14, 0.82)
	_dim.size = size
	add_child(_dim)
	var page := ColorRect.new()
	page.color = Color(0.93, 0.89, 0.8)
	page.position = Vector2(60, 50)
	page.size = Vector2(1160, 700)
	add_child(page)

	fit(get_viewport().get_visible_rect().size)

	_title.position = Vector2(100, 58)
	_label_style(_title, 30)
	add_child(_title)

	_filter_box.position = Vector2(436, 64)
	_filter_box.add_theme_constant_override("separation", 5)
	add_child(_filter_box)

	_mode_box.position = Vector2(692, 62)
	_mode_box.add_theme_constant_override("separation", 5)
	for pair in [[_btn_cards, "cards"], [_btn_journal, "journal"], [_btn_world, "world"]]:
		var b: Button = pair[0]
		var mkey: String = pair[1]
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			if mkey == "world":
				set_world_mode(true)
			elif mkey == "journal":
				set_journal_mode(true)
			else:
				set_journal_mode(false))
		_mode_box.add_child(b)
	add_child(_mode_box)

	_place_box.position = Vector2(100, 102)
	_place_box.size = Vector2(1080, 66)
	_place_box.add_theme_constant_override("h_separation", 6)
	_place_box.add_theme_constant_override("v_separation", 5)
	add_child(_place_box)

	_card.position = Vector2(100, 176)
	_card.size = Vector2(540, 344)
	_card.flipped.connect(_update_hint)
	add_child(_card)
	_hint.position = Vector2(100, 525)
	_label_style(_hint, 16)
	_hint.modulate.a = 0.72
	add_child(_hint)

	_photo_frame.color = Color.WHITE
	_photo_frame.position = Vector2(680, 176)
	_photo_frame.size = Vector2(500, 336)
	_photo_frame.rotation_degrees = 1.5
	add_child(_photo_frame)
	_photo.position = Vector2(14, 14)
	_photo.size = Vector2(472, 292)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo_frame.add_child(_photo)
	_photo_note.position = Vector2(14, 120)
	_photo_note.size = Vector2(472, 60)
	_photo_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_style(_photo_note, 22)
	_photo_frame.add_child(_photo_note)

	_info.position = Vector2(100, 554)
	_info.size = Vector2(930, 134)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_style(_info, 21)
	add_child(_info)
	_souvenir.position = Vector2(1060, 544)
	_souvenir.size = Vector2(120, 120)
	_souvenir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_souvenir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_souvenir)

	_empty.position = Vector2(100, 360)
	_empty.size = Vector2(1080, 80)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.text = "还没有旅行过。\n她想出门的时候，会自己出发的。"
	_label_style(_empty, 28)
	add_child(_empty)

	_build_journal_ui()

	for b in [_prev, _next]:
		b.add_theme_font_size_override("font_size", 24)
		add_child(b)
	_prev.text = "‹ 上一次"
	_prev.position = Vector2(100, 690)
	_prev.pressed.connect(func(): _turn(1))
	_next.text = "下一次 ›"
	_next.position = Vector2(1060, 690)
	_next.pressed.connect(func(): _turn(-1))
	var close := Button.new()
	close.text = "合上"
	close.add_theme_font_size_override("font_size", 24)
	close.position = Vector2(1120, 62)
	close.pressed.connect(func(): visible = false)
	add_child(close)


func _build_journal_ui() -> void:
	_journal_root.position = Vector2(100, 104)
	_journal_root.size = Vector2(1080, 626)
	_journal_root.visible = false
	add_child(_journal_root)

	_j_summary.position = Vector2(0, 0)
	_j_summary.size = Vector2(1080, 30)
	_label_style(_j_summary, 19)
	_j_summary.add_theme_color_override("font_color", Color(0.36, 0.28, 0.22))
	_journal_root.add_child(_j_summary)

	_j_filter_row.position = Vector2(0, 34)
	_j_filter_row.size = Vector2(1080, 40)
	_j_filter_row.add_theme_constant_override("h_separation", 6)
	_j_filter_row.add_theme_constant_override("v_separation", 5)
	_journal_root.add_child(_j_filter_row)

	_j_scroll.position = Vector2(0, 80)
	_j_scroll.size = Vector2(1080, 540)
	_j_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_journal_root.add_child(_j_scroll)

	_j_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_j_list.add_theme_constant_override("separation", 10)
	_j_scroll.add_child(_j_list)


func fit(vis: Vector2) -> void:
	position = ((vis - size) / 2.0).floor()
	_dim.position = -position
	_dim.size = vis


func _label_style(l: Label, s: int) -> void:
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", Color(0.25, 0.22, 0.28))


func open(trip: Dictionary = {}, initial_filter := "*", initial_place := "*") -> void:
	_all_pages = travel.album_entries()
	_all_pages.reverse()
	_filter = initial_filter
	_place_filter = initial_place if initial_place != "" else "*"
	if not trip.is_empty():
		_journal_mode = false
		_world_mode = false
	_rebuild_filters()
	_apply_filter(trip)
	travel.mark_seen()
	visible = true
	_show()


func set_journal_mode(on: bool) -> void:
	_journal_mode = on
	if on or _world_mode:
		_world_mode = false
	_rebuild_filters()
	_show()


func set_world_mode(on: bool) -> void:
	_world_mode = on
	if on:
		_journal_mode = false
	_rebuild_filters()
	_show()


func set_filter(who: String) -> void:
	_filter = who
	_rebuild_filters()
	_apply_filter({})
	_show()


func set_place_filter(pid: String) -> void:
	_place_filter = pid
	_rebuild_filters()
	_apply_filter({})
	_show()


func _update_mode_buttons() -> void:
	var cards_active := not _journal_mode and not _world_mode
	var wk_cnt := travel.world_keepsakes().size() if travel != null else 0
	var wk_suffix := (" %d" % wk_cnt) if wk_cnt > 0 else ""
	_btn_cards.text = ("• " if cards_active else "") + "明信片页"
	_btn_journal.text = ("• " if _journal_mode else "") + "✦ 旅途手账"
	_btn_world.text = ("• " if _world_mode else "") + "✦ 远方字卡" + wk_suffix


func _rebuild_filters() -> void:
	_update_mode_buttons()
	for c in _filter_box.get_children():
		c.queue_free()
	for c in _place_box.get_children():
		c.queue_free()
	if _world_mode:
		_filter_box.visible = false
		_place_box.visible = false
		_rebuild_world_filters()
		return
	if _journal_mode:
		_filter_box.visible = false
		_place_box.visible = false
		_rebuild_journal_filters()
		return

	# 1) Recipient tabs (top, when any postcard was addressed to someone)
	var recipients: Array[String] = []
	for t in _all_pages:
		if bool(t.get("short_trip", false)):
			continue
		var who := str(t.get("to", "")).strip_edges()
		if who != "" and not recipients.has(who):
			recipients.append(who)
	if recipients.is_empty():
		_filter = "*"
		_filter_box.visible = false
	else:
		_filter_box.visible = true
		var tabs := [["*", "全部收件"], ["", "留在家里的"]]
		for who in recipients:
			tabs.append([who, "寄给" + who])
		for pair in tabs:
			var key: String = pair[0]
			var b := Button.new()
			b.text = ("• " if _filter == key else "") + str(pair[1])
			b.add_theme_font_size_override("font_size", 15)
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func(): set_filter(key))
			_filter_box.add_child(b)

	# 2) Place-grouping tabs (under title, whenever there are visited places / strolls)
	var by_place := travel.postcards_by_place()
	var strolls := travel.park_trips()
	var valid_places := ["*"]
	for entry in by_place:
		valid_places.append(str(entry[0]))
	if not strolls.is_empty():
		valid_places.append("park")
	if not valid_places.has(_place_filter):
		_place_filter = "*"

	if by_place.size() + (1 if not strolls.is_empty() else 0) <= 1 and _place_filter == "*":
		_place_box.visible = false
		return
	_place_box.visible = true
	var ptabs := [["*", "全部地点"]]
	for entry in by_place:
		ptabs.append([str(entry[0]), "%s %d" % [str(entry[1]), int(entry[2])]])
	if not strolls.is_empty():
		ptabs.append(["park", "公园散步 %d" % strolls.size()])
	for pair in ptabs:
		var pkey: String = pair[0]
		var pb := Button.new()
		pb.text = ("• " if _place_filter == pkey else "") + str(pair[1])
		pb.add_theme_font_size_override("font_size", 15)
		pb.focus_mode = Control.FOCUS_NONE
		pb.pressed.connect(func(): set_place_filter(pkey))
		_place_box.add_child(pb)


func _rebuild_journal_filters() -> void:
	for c in _j_filter_row.get_children():
		c.queue_free()
	var all_trips: Array = travel.data.get("trips", [])
	var comps: Array[String] = []
	for t in all_trips:
		var cw := str(t.get("companion", "")).strip_edges()
		if cw != "" and not comps.has(cw):
			comps.append(cw)
	if _j_comp != "*" and _j_comp != "__solo__" and not comps.has(_j_comp):
		_j_comp = "*"

	var comp_tabs := [["*", "全部行程"], ["__solo__", "独自出发"]]
	for cw in comps:
		comp_tabs.append([cw, "与" + cw + "同行"])
	for pair in comp_tabs:
		var ckey: String = pair[0]
		var cb := Button.new()
		cb.text = ("• " if _j_comp == ckey else "") + str(pair[1])
		cb.add_theme_font_size_override("font_size", 15)
		cb.focus_mode = Control.FOCUS_NONE
		cb.pressed.connect(func():
			_j_comp = ckey
			_rebuild_journal_filters()
			_render_journal())
		_j_filter_row.add_child(cb)

	var sep := Label.new()
	sep.text = "  ｜  "
	_label_style(sep, 16)
	sep.modulate.a = 0.55
	_j_filter_row.add_child(sep)

	var season_tabs := [["*", "全部四季"], ["spring", "春"], ["summer", "夏"], ["autumn", "秋"], ["winter", "冬"]]
	for pair in season_tabs:
		var skey: String = pair[0]
		var sb := Button.new()
		sb.text = ("• " if _j_season == skey else "") + str(pair[1])
		sb.add_theme_font_size_override("font_size", 15)
		sb.focus_mode = Control.FOCUS_NONE
		sb.pressed.connect(func():
			_j_season = skey
			_rebuild_journal_filters()
			_render_journal())
		_j_filter_row.add_child(sb)


func _apply_filter(trip: Dictionary) -> void:
	_pages = _all_pages.filter(func(t):
		var short := bool(t.get("short_trip", false))
		if _place_filter != "*":
			if _place_filter == "park":
				if not short:
					return false
			elif short or str(t.get("place", "")) != _place_filter:
				return false
		if _filter != "*":
			if short:
				return _filter == ""
			if str(t.get("to", "")).strip_edges() != _filter:
				return false
		return true)
	_i = maxi(_pages.find(trip), 0) if not trip.is_empty() else 0


func turn_card() -> void:
	_card.back = not _card.back
	_card.queue_redraw()
	_update_hint()


func _update_hint() -> void:
	var is_stroll := not _pages.is_empty() and bool(_pages[_i].get("short_trip", false))
	if is_stroll:
		_hint.text = "散步随记 · 点卡片翻回正面" if _card.back else "散步风景 · 点卡片翻到背面看随记"
	else:
		_hint.text = "背面留言 · 点明信片翻回正面风景" if _card.back else "正面风景 · 点明信片翻到背面看字"


func _turn(d: int) -> void:
	_i = clampi(_i + d, 0, _pages.size() - 1)
	_show()


func _tex(name: String) -> Texture2D:
	if name == "" or not ResourceLoader.exists(Travel.DIR + name):
		return null
	if not _tex_cache.has(name):
		_tex_cache[name] = load(Travel.DIR + name)
	return _tex_cache[name]


func _show() -> void:
	_update_mode_buttons()
	if _world_mode:
		for n in [_card, _hint, _photo_frame, _info, _souvenir, _prev, _next, _empty, _filter_box, _place_box]:
			n.visible = false
		_title.visible = true
		_title.text = "书桌「远方信匣」 · 小世界字卡"
		_journal_root.visible = true
		_render_world_cards()
		return
	if _journal_mode:
		for n in [_card, _hint, _photo_frame, _info, _souvenir, _prev, _next, _empty, _filter_box, _place_box]:
			n.visible = false
		_title.visible = true
		_title.text = "《旅途手账》 · 回忆时间轴"
		_journal_root.visible = true
		_render_journal()
		return

	_journal_root.visible = false
	var has := not _pages.is_empty()
	for n in [_card, _hint, _photo_frame, _info, _souvenir, _title]:
		n.visible = has
	_empty.visible = not has
	if not has:
		_title.visible = true
		_title.text = "旅行相册"
		_empty.text = "还没有旅行过。\n她想出门的时候，会自己出发的。" if _all_pages.is_empty() else "这一栏里还没有记录。"
	_prev.visible = has and _i < _pages.size() - 1
	_next.visible = has and _i > 0
	if not has:
		return
	var t: Dictionary = _pages[_i]
	var p: Dictionary = travel.places.get(t["place"], {})
	var is_stroll := bool(t.get("short_trip", false))
	var tno := travel.trip_no_of(t)
	if is_stroll:
		_title.text = "%s　第 %d 趟行程（散步）" % [p.get("name", "附近公园"), tno]
	else:
		_title.text = "%s　第 %d 趟行程" % [p.get("name", t["place"]), tno]
	var t_view := t.duplicate()
	t_view["weather"] = travel.trip_weather(t)
	_card.show_trip(p, t_view, _tex(travel.postcard_tex_name(t)), travel.scenic_note(t))
	_update_hint()
	var photo := _tex(str(t.get("photo", "")))
	_photo.texture = photo
	_photo_note.text = "" if photo else ("她还在路上，照片回来再看" if not t["home"] else "这次没有带照片回来")
	var lines := ["%s 出发" % Travel.day_text(float(t["left"]))]
	lines.append("%s 回家" % Travel.day_text(float(t["back"])) if t["home"] else "还在旅行中，明信片先寄到了")
	if is_stroll:
		var find_item := str(t.get("find", ""))
		if find_item != "":
			var all_finds := travel.drawer_items()
			lines.append("收进小抽屉：%s（抽屉共 %d 样）" % [find_item, maxi(all_finds.size(), 1)])
		_souvenir.texture = null
	else:
		var to_who := str(t.get("to", "")).strip_edges()
		lines.append("寄给：" + (to_who if to_who != "" else "家里的你"))
		var g_raw = t.get("gifted", "")
		var gifted_to := str(g_raw.get("to", "")).strip_edges() if g_raw is Dictionary else str(g_raw).strip_edges()
		var s_raw = t.get("souvenir", "")
		var souv_name := ""
		if s_raw is bool:
			souv_name = str(p.get("souvenir", "")) if s_raw else ""
		else:
			souv_name = str(s_raw).strip_edges()
			if souv_name == "true":
				souv_name = str(p.get("souvenir", ""))
			elif souv_name == "false":
				souv_name = ""
		if t["home"] and souv_name != "":
			if gifted_to != "":
				lines.append("当次纪念品：" + souv_name + "（已送给" + gifted_to + "）")
			else:
				var cnt := travel.souvenir_count(str(t["place"]))
				var cnt_note := ("（柜中共 %d 件）" % cnt) if cnt > 1 else ("（已挂墙上）" if str(t["place"]) == "dali" else "")
				lines.append("当次带回：" + souv_name + cnt_note)
		_souvenir.texture = _tex(p.get("souvenir_tex", "")) if t["home"] and souv_name != "" and gifted_to == "" else null
	var comp := str(t.get("companion", "")).strip_edges()
	if comp != "":
		lines.append("同行：与%s一起" % comp)
	if bool(t.get("photoPinned", false)):
		lines.append("★ 已挂在墙上照片角")
	if bool(t.get("wishFulfilled", false)):
		lines.append("♥ 心愿单圆梦之旅")
	var road_n := str(t.get("roadNote", "")).strip_edges()
	if road_n != "":
		lines.append("路上：" + road_n)
	var rep = t.get("reply")
	if rep is Dictionary and str(rep.get("text", "")).strip_edges() != "":
		lines.append("%s回信：「%s」" % [str(rep.get("from", "家人")), str(rep["text"]).strip_edges()])
	_info.text = "　".join(lines)


func _render_journal() -> void:
	for c in _j_list.get_children():
		c.queue_free()

	var all_trips: Array = travel.data.get("trips", [])
	var long_cnt := travel.completed_long_trips()
	var stroll_cnt := travel.park_trips().size()
	var visited_cnt := travel.visited_place_ids().size()
	var total_long := 0
	for pid in travel.places:
		if not travel.is_short_trip(str(pid)) and travel.can_go(str(pid)):
			total_long += 1
	var drawer_cnt := travel.drawer_items().size()
	var comps: Array[String] = []
	for t in all_trips:
		var cw := str(t.get("companion", "")).strip_edges()
		if cw != "" and not comps.has(cw):
			comps.append(cw)
	var comp_note := (" · 曾与%s结伴同行" % "、".join(PackedStringArray(comps))) if not comps.is_empty() else ""
	_j_summary.text = "累计远行 %d 趟 · 点亮 %d/%d 处远方 · 公园散步 %d 次 · 小拾物抽屉 %d 样%s" % [
		long_cnt, visited_cnt, maxi(total_long, visited_cnt), stroll_cnt, drawer_cnt, comp_note]

	var matched: Array = []
	for idx in range(all_trips.size() - 1, -1, -1):
		var t: Dictionary = all_trips[idx]
		var cw := str(t.get("companion", "")).strip_edges()
		if _j_comp == "__solo__" and cw != "":
			continue
		if _j_comp != "*" and _j_comp != "__solo__" and cw != _j_comp:
			continue
		var ts := travel.trip_season(t)
		if _j_season != "*" and ts != _j_season:
			continue
		matched.append(t)

	if matched.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.custom_minimum_size = Vector2(1060, 180)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.text = "手账本还是空白的，等她第一次出门后就会记下第一页。" if all_trips.is_empty() else "这一组筛选条件下还没有旅途记录。"
		_label_style(empty_lbl, 22)
		_j_list.add_child(empty_lbl)
		return

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.985, 0.968, 0.925)
	card_style.border_color = Color(0.80, 0.72, 0.60)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(6)
	card_style.content_margin_left = 12
	card_style.content_margin_right = 12
	card_style.content_margin_top = 10
	card_style.content_margin_bottom = 10

	for t in matched:
		var p: Dictionary = travel.places.get(t["place"], {})
		var is_stroll := bool(t.get("short_trip", false))
		var is_home := bool(t.get("home", false))
		var tno := travel.trip_no_of(t)
		var ts := travel.trip_season(t)
		var tw := travel.trip_weather(t)
		var cw := str(t.get("companion", "")).strip_edges()

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", card_style)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		panel.add_child(row)

		# 1) Framed thumbnail (photo if home & present, else postcard)
		var frame := ColorRect.new()
		frame.color = Color.WHITE
		frame.custom_minimum_size = Vector2(132, 88)
		var thumb := TextureRect.new()
		thumb.position = Vector2(4, 4)
		thumb.size = Vector2(124, 80)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var ptex_name := str(t.get("photo", "")) if is_home and str(t.get("photo", "")) != "" else travel.postcard_tex_name(t)
		thumb.texture = _tex(ptex_name)
		frame.add_child(thumb)
		row.add_child(frame)

		# 2) Rich journal lines
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		var badges := PackedStringArray()
		badges.append("%s·%s" % [SEASON_WORDS.get(ts, ts), WEATHER_WORDS.get(tw, tw)])
		badges.append(("与" + cw + "同行") if cw != "" else "独自出发")
		if is_stroll:
			badges.append("公园散步")
		if not is_home:
			badges.append("旅途中")
		if bool(t.get("photoPinned", false)):
			badges.append("★照片上墙")
		if bool(t.get("wishFulfilled", false)):
			badges.append("♥心愿圆梦")
		var head := Label.new()
		head.text = "第 #%d 趟 · %s · %s　[%s]" % [
			tno, Travel.day_text(float(t.get("left", 0.0))),
			str(p.get("name", t["place"])), " / ".join(badges)]
		head.add_theme_font_size_override("font_size", 19)
		head.add_theme_color_override("font_color", Color(0.23, 0.18, 0.22))
		col.add_child(head)

		var meta_parts := PackedStringArray()
		var ofit := str(t.get("outfit", ""))
		if OUTFIT_WORDS.has(ofit):
			meta_parts.append("穿搭：" + OUTFIT_WORDS[ofit])
		var gear_arr: Array = t.get("gear", []) if t.get("gear") is Array else []
		if not gear_arr.is_empty():
			var gnames := PackedStringArray()
			for gid in gear_arr:
				gnames.append(str(Travel.PACK_ITEMS.get(str(gid), {}).get("short", gid)))
			meta_parts.append("行囊：" + "、".join(gnames))
		var to_who := str(t.get("to", "")).strip_edges()
		if not is_stroll and to_who != "":
			meta_parts.append("明信片寄给：" + to_who)
		if is_home:
			if is_stroll:
				var fitem := str(t.get("find", ""))
				var bf := str(t.get("bonusFind", ""))
				if fitem != "":
					meta_parts.append("捡回：" + fitem + (("、" + bf) if bf != "" else ""))
			else:
				var sname := str(t.get("souvenir", "")).strip_edges()
				if sname == "true":
					sname = str(p.get("souvenir", ""))
				elif sname == "false":
					sname = ""
				if sname != "":
					var g_raw = t.get("gifted", "")
					var g_who := str(g_raw.get("to", "")).strip_edges() if g_raw is Dictionary else str(g_raw).strip_edges()
					var bonus_txt := "×2" if bool(t.get("bonusSouvenir", false)) else ""
					var g_txt := ("（已送给" + g_who + "）") if g_who != "" else ""
					meta_parts.append("带回：" + sname + bonus_txt + g_txt)
		if not meta_parts.is_empty():
			var meta_lbl := Label.new()
			meta_lbl.text = " ｜ ".join(meta_parts)
			meta_lbl.add_theme_font_size_override("font_size", 15)
			meta_lbl.add_theme_color_override("font_color", Color(0.45, 0.37, 0.31))
			col.add_child(meta_lbl)

		var note_parts := PackedStringArray()
		var msg := str(t.get("message", "")).strip_edges()
		var rnote := str(t.get("roadNote", "")).strip_edges()
		if msg != "":
			note_parts.append("手写寄语：「%s」" % msg)
		elif rnote != "":
			note_parts.append("路上随记：「%s」" % rnote)
		else:
			var sc := travel.scenic_note(t)
			if sc != "":
				note_parts.append("风物印记：「%s」" % sc)
		var rep = t.get("reply")
		if rep is Dictionary and str(rep.get("text", "")).strip_edges() != "":
			note_parts.append("%s回信：「%s」" % [str(rep.get("from", "家人")), str(rep["text"]).strip_edges()])
		if not note_parts.is_empty():
			var body_lbl := Label.new()
			body_lbl.text = "　".join(note_parts)
			body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body_lbl.add_theme_font_size_override("font_size", 16)
			body_lbl.add_theme_color_override("font_color", Color(0.32, 0.26, 0.24))
			col.add_child(body_lbl)

		# 3) Jump button to open that exact page in 明信片页
		var can_open := (not is_stroll and bool(t.get("postcard", false))) or (is_stroll and is_home)
		if can_open:
			var jbtn := Button.new()
			jbtn.text = "看这页 ›"
			jbtn.custom_minimum_size = Vector2(92, 38)
			jbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			jbtn.add_theme_font_size_override("font_size", 16)
			jbtn.focus_mode = Control.FOCUS_NONE
			var target_trip: Dictionary = t
			jbtn.pressed.connect(func():
				_journal_mode = false
				_world_mode = false
				_filter = "*"
				_place_filter = "*"
				_rebuild_filters()
				_apply_filter(target_trip)
				_show())
			row.add_child(jbtn)

		_j_list.add_child(panel)


func _rebuild_world_filters() -> void:
	for c in _j_filter_row.get_children():
		c.queue_free()
	var tabs := [
		["*", "全部字卡"],
		["moment", "日常片刻"],
		["dish", "炉火食味"],
		["build", "慢速共筑"],
		["quote", "书屋摘句"],
	]
	for pair in tabs:
		var kkey: String = pair[0]
		var b := Button.new()
		b.text = ("• " if _w_kind == kkey else "") + str(pair[1])
		b.add_theme_font_size_override("font_size", 15)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			_w_kind = kkey
			_rebuild_world_filters()
			_render_world_cards())
		_j_filter_row.add_child(b)


func _render_world_cards() -> void:
	for c in _j_list.get_children():
		c.queue_free()
	var all_cards: Array = travel.world_keepsakes()
	_j_summary.text = "从小世界单向邮筒寄回小家书桌信匣的留念字卡 · 共 %d 张（只读珍藏，不反向惊扰小世界）" % all_cards.size()

	var matched: Array = []
	for item in all_cards:
		if not (item is Dictionary):
			continue
		if _w_kind != "*" and str(item.get("kind", "moment")) != _w_kind:
			continue
		matched.append(item)

	if matched.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.custom_minimum_size = Vector2(1060, 180)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.text = "书桌上的「远方信匣」目前安安静静的。\n等她在小世界里偶遇想留念的片刻，寄回来的字卡会收在这里。" if all_cards.is_empty() else "这一类里还没有寄回的字卡。"
		_label_style(empty_lbl, 21)
		_j_list.add_child(empty_lbl)
		return

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.992, 0.978, 0.938)
	card_style.border_color = Color(0.76, 0.65, 0.50)
	card_style.set_border_width_all(1)
	card_style.border_width_left = 4
	card_style.set_corner_radius_all(6)
	card_style.content_margin_left = 16
	card_style.content_margin_right = 16
	card_style.content_margin_top = 12
	card_style.content_margin_bottom = 12

	for c in matched:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", card_style)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		panel.add_child(col)

		var kind_key := str(c.get("kind", "moment"))
		var kind_lbl := str(c.get("kindLabel", Travel.WORLD_CARD_KINDS.get(kind_key, "日常片刻")))
		var head := Label.new()
		head.text = "✦ %s　｜　%s · 小世界·%s · [%s]" % [
			str(c.get("title", "远方小记")),
			str(c.get("date", "")),
			str(c.get("place", "小世界")),
			kind_lbl,
		]
		head.add_theme_font_size_override("font_size", 19)
		head.add_theme_color_override("font_color", Color(0.26, 0.19, 0.16))
		col.add_child(head)

		var body := Label.new()
		body.text = str(c.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 17)
		body.add_theme_color_override("font_color", Color(0.32, 0.27, 0.24))
		col.add_child(body)

		_j_list.add_child(panel)
