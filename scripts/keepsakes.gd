class_name Keepsakes
extends Node2D
## What her trips leave in the house: postcards pinned on her wall (click a card to open that destination's
## group in the album; expands from 8 to 12 slots at 10+ trips), Dali's tie-dye cloth hung on the wall,
## souvenirs on the 28-slot cabinet (retaining a warm "已送给XX" memory slot when gifted away), pinned favorite
## travel photos on the photo-corner wall, a 20-trip footprint map, interactive table props, and click effects.

var world: World
var travel: Travel
var notes: Notes
var companion: Companion
var _cards := {}                     # texture name -> small framed thumbnail
var _labels := []                    # [Rect2, text_or_callable]
var _card_hits := []                 # [Rect2, trip_dict] (postcards & pinned photos)
var _souvenir_hits := []             # [Rect2, place_id]
var _gifted_hits := []               # [Rect2, group_dict]
var _souvenir_nodes := {}            # place_id -> {sprite, base_pos, base_rot, base_scale, top}
var _fx_node := Node2D.new()
var _fx_place := ""
var _fx_t := 0.0
var _fx_dur := 4.0
var _tea_t := 0.0                    # >0: steaming Longjing teacup on coffee table
var _porcelain_tea_t := 0.0          # >0: Jingdezhen blue-and-white teacup on coffee table
var _snack := ""                     # "suichang" / "xianghu" / "changbaishan"
var _snack_t := 0.0                  # >0: snack dish on dining table
var _snow_lamp := false              # Xuexiang snow cottage warm light toggled on
var _ice_lamp := false               # Harbin ice castle fairy-tale glow toggled on
var _lighthouse_lamp := false        # Huaniao Island mini lighthouse warm beacon toggled on
var _peony_lamp := false             # Luoyang peony palace lantern warm glow toggled on
var _fest_lantern_override := -1     # -1 = auto on festivals, 1 = manually lit, 0 = manually off
var _snowman_built := false          # built via winter activity 堆小雪人
var _fest_food := ""                 # "tangyuan" / "jiaozi" / "mooncake"
var _fest_food_t := 0.0              # >0: freshly cooked festive dish
var _anim_clock := 0.0

const TAG := Color(0.97, 0.93, 0.82)
const TAG_INK := Color(0.45, 0.36, 0.3, 0.7)
const GIFT_TAG := Color(0.98, 0.84, 0.82)
const GIFT_INK := Color(0.76, 0.32, 0.34, 0.85)
const PORCH_LANTERNS := [Vector2(224, 68), Vector2(304, 68)]
const SNOWMAN_AT := Vector2(168, 150)
const WINDOW_FLOWERS := [Vector2(104, 617), Vector2(404, 617)]
const DOOR_FU_AT := Vector2(256, 612)
const FEST_DISH_AT := Vector2(358, 566)
const STOVE_AT := Vector2(406, 481)
const BOOK_HALO_AT := Vector2(46, 472)

# Relative (0..1) coordinates on the indoor footprint mini-map for all 28 long-trip destinations.
const MAP_POINTS := {
	"altay": [0.19, 0.11],
	"sailimu": [0.14, 0.24],
	"dunhuang": [0.28, 0.34],
	"lhasa": [0.18, 0.65],
	"mohe": [0.76, 0.09],
	"harbin": [0.80, 0.21],
	"xuexiang": [0.84, 0.25],
	"changbaishan": [0.81, 0.31],
	"otaru": [0.93, 0.22],
	"kyoto": [0.91, 0.45],
	"beijing": [0.64, 0.36],
	"qingdao": [0.71, 0.44],
	"xian": [0.51, 0.49],
	"luoyang": [0.58, 0.48],
	"chengdu": [0.41, 0.61],
	"chongqing": [0.46, 0.64],
	"dali": [0.33, 0.76],
	"guilin": [0.53, 0.77],
	"sanya": [0.53, 0.94],
	"jingdezhen": [0.64, 0.64],
	"huangshan": [0.67, 0.60],
	"suzhou": [0.73, 0.56],
	"shanghai": [0.77, 0.56],
	"hangzhou": [0.72, 0.61],
	"xianghu": [0.74, 0.63],
	"huaniaodao": [0.81, 0.61],
	"suichang": [0.69, 0.67],
	"xiamen": [0.68, 0.79],
}


func setup(w: World, t: Travel, n: Notes, c: Companion = null) -> void:
	world = w
	travel = t
	notes = n
	companion = c
	z_index = -7
	travel.changed.connect(_rebuild)
	notes.changed.connect(_rebuild)


func label_at(p: Vector2) -> String:
	for l in _labels:
		if l[0].has_point(p):
			return l[1] if l[1] is String else l[1].call()
	return ""


## Which individual wall postcard or pinned travel photo is under a world point (or {}).
func card_at(p: Vector2) -> Dictionary:
	for c in _card_hits:
		if (c[0] as Rect2).has_point(p):
			return c[1]
	return {}


## Which individual active souvenir is under a world point (or "").
func souvenir_at(p: Vector2) -> String:
	for h in _souvenir_hits:
		if (h[0] as Rect2).has_point(p):
			return str(h[1])
	return ""


## Which gifted-away souvenir memory slot is under a world point (or {}).
func gifted_at(p: Vector2) -> Dictionary:
	for g in _gifted_hits:
		if (g[0] as Rect2).has_point(p):
			return g[1]
	return {}


func _ready() -> void:
	_fx_node.z_index = 2
	add_child(_fx_node)
	_rebuild()


func info() -> Dictionary:
	return world.data.get("keepsakes", {})


## Which keepsake area (wall, shelf, table, photo_wall, map_wall, pack, wardrobe, world_box) is at a world point, or "".
func hit(p: Vector2) -> String:
	for k in ["world_box", "pack", "wall", "shelf", "table", "photo_wall", "map_wall", "wardrobe"]:
		var a: Array = info().get(k + "_rect", [])
		if a.size() == 4 and Rect2(a[0], a[1], a[2], a[3]).has_point(p):
			if k == "world_box" and travel.world_keepsakes().is_empty():
				continue
			if k == "map_wall" and travel.completed_long_trips() < 20:
				continue
			if k == "photo_wall" and travel.pinned_photo_trips().is_empty():
				continue
			if k == "wardrobe" and travel.unlocked_accessories().is_empty():
				continue
			return k
	return ""


## Triggers a visual interaction on an owned souvenir (and table props for tea / snacks).
func trigger(place_id: String) -> void:
	_fx_place = place_id
	_fx_dur = 6.4 if place_id == "xiamen" else (4.6 if place_id in ["mohe", "qingdao", "huaniaodao"] else (3.4 if place_id in ["dunhuang", "otaru"] else 3.0))
	_fx_t = _fx_dur
	match place_id:
		"hangzhou":
			_tea_t = 180.0
			_porcelain_tea_t = 0.0
		"jingdezhen":
			_porcelain_tea_t = 180.0
			_tea_t = 0.0
		"suichang", "xianghu", "changbaishan":
			_snack = place_id
			_snack_t = 180.0
		"xuexiang":
			_snow_lamp = not _snow_lamp
			_rebuild()
		"harbin":
			_ice_lamp = not _ice_lamp
			_rebuild()
		"huaniaodao":
			_lighthouse_lamp = not _lighthouse_lamp
			_rebuild()
		"luoyang":
			_peony_lamp = not _peony_lamp
			_rebuild()


func is_snow_lamp_on() -> bool:
	return _snow_lamp


func is_ice_lamp_on() -> bool:
	return _ice_lamp


func is_lighthouse_on() -> bool:
	return _lighthouse_lamp


func is_peony_lamp_on() -> bool:
	return _peony_lamp


func _fest_kind() -> String:
	return str(Almanac.festival().get("kind", ""))


func are_fest_lanterns_on() -> bool:
	if _fest_lantern_override >= 0:
		return _fest_lantern_override == 1
	return _fest_kind() in ["dongzhi", "newyear", "xiaonian", "chuxi", "spring_festival", "yuanxiao", "zhongqiu", "anniversary", "winter_warm"]


func toggle_fest_lanterns() -> bool:
	var next_on := not are_fest_lanterns_on()
	_fest_lantern_override = 1 if next_on else 0
	_rebuild()
	return next_on


func _has_snowman() -> bool:
	if world == null or world.season != "winter":
		return false
	if _snowman_built or world.weather.kind == Weather.Kind.SNOW or world.weather.cover > 0.12:
		return true
	return _fest_kind() in ["dongzhi", "newyear", "xiaonian", "chuxi", "spring_festival", "yuanxiao", "winter_warm"]


func _active_fest_food() -> String:
	if _fest_food_t > 0.0 and _fest_food != "":
		return _fest_food
	var fk := _fest_kind()
	if fk in ["dongzhi", "yuanxiao"]:
		return "tangyuan"
	if fk in ["xiaonian", "chuxi", "spring_festival"]:
		return "jiaozi"
	if fk == "laba":
		return "laba"
	if fk == "zhongqiu":
		return "mooncake"
	return ""


func trigger_festive(action: String) -> void:
	match action:
		"tangyuan", "jiaozi", "mooncake":
			_fest_food = action
			_fest_food_t = 240.0
			_rebuild()
		"snowman":
			_snowman_built = true
			_rebuild()
		"lantern":
			_fest_lantern_override = 1
			_rebuild()


func fest_hit(p: Vector2) -> String:
	if are_fest_lanterns_on() or _fest_kind() != "":
		for lp in PORCH_LANTERNS:
			if Rect2(lp - Vector2(6, 5), Vector2(12, 16)).has_point(p):
				return "porch_lantern"
	if _has_snowman() and Rect2(SNOWMAN_AT - Vector2(8, 12), Vector2(16, 17)).has_point(p):
		return "snowman"
	return ""


func _process(delta: float) -> void:
	var dirty := false
	_anim_clock += delta
	if _fx_t > 0.0:
		_fx_t = maxf(_fx_t - delta, 0.0)
		dirty = true
		if _souvenir_nodes.has(_fx_place):
			var d: Dictionary = _souvenir_nodes[_fx_place]
			var sp: Sprite2D = d["sprite"]
			if is_instance_valid(sp):
				if _fx_t > 0.0:
					var w := sin(_anim_clock * 9.0) * minf(_fx_t, 1.0)
					var deg := 11.5 if _fx_place == "kyoto" else (4.5 if _fx_place in ["dali", "qingdao", "huaniaodao"] else 7.0)
					sp.rotation_degrees = float(d["base_rot"]) + w * deg
					var pulse := 1.0 + maxf(0.0, sin(_anim_clock * 7.0)) * 0.07 * minf(_fx_t, 1.0)
					sp.scale = (d["base_scale"] as Vector2) * pulse
				else:
					sp.rotation_degrees = float(d["base_rot"])
					sp.scale = d["base_scale"]
	if _tea_t > 0.0:
		_tea_t = maxf(_tea_t - delta, 0.0)
		dirty = true
	if _porcelain_tea_t > 0.0:
		_porcelain_tea_t = maxf(_porcelain_tea_t - delta, 0.0)
		dirty = true
	if _snack_t > 0.0:
		_snack_t = maxf(_snack_t - delta, 0.0)
		dirty = true
	if _fest_food_t > 0.0:
		_fest_food_t = maxf(_fest_food_t - delta, 0.0)
		dirty = true
	if not travel.active_table_gift().is_empty():
		dirty = true
	var cooking := companion != null and companion.visible and companion.at_spot == "cook" and not companion.is_busy_walking()
	var reading := companion != null and companion.visible and companion.at_spot == "books" and not companion.is_busy_walking()
	var stove_warm := not travel.active_stove_warm().is_empty()
	if are_fest_lanterns_on() or _active_fest_food() != "" or cooking or reading or stove_warm:
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var k := info()
	var tgift := travel.active_table_gift()
	var gplace := str(tgift.get("place", ""))

	# 0a) Corkboard backing behind pinned favorite travel photos ("墙上的照片角")
	if not travel.pinned_photo_trips().is_empty():
		var pa: Array = k.get("photo_wall_rect", [141, 609, 56, 27])
		if pa.size() == 4:
			var pr := Rect2(float(pa[0]) - 1.5, float(pa[1]) - 1.0, float(pa[2]) + 3.0, float(pa[3]) + 3.0)
			draw_rect(Rect2(pr.position + Vector2(1.0, 1.2), pr.size), Color(0.18, 0.12, 0.08, 0.26))
			draw_rect(pr, Color(0.55, 0.37, 0.23))
			draw_rect(pr.grow(-1.5), Color(0.84, 0.72, 0.54))

	# 0b) 20-trip milestone: "去过的地方" footprint mini-map on the wall
	if travel.completed_long_trips() >= 20:
		var ma: Array = k.get("map_wall_rect", [318, 610, 48, 25])
		if ma.size() == 4:
			_draw_footprint_map(Rect2(float(ma[0]), float(ma[1]), float(ma[2]), float(ma[3])))

	# 0c) Hallway travel pack rattan basket ("门口玄关小行囊") + packed gear in Dafeiyu's blue-grey + warm-orange palette
	var pack_at: Array = k.get("pack_at", [185, 590])
	if pack_at.size() == 2:
		_draw_pack_basket(Vector2(float(pack_at[0]), float(pack_at[1])))

	# 0d) Destination-unlocked travel accessories displayed on/by the bedroom wardrobe
	_draw_wardrobe_accessories(k)

	# 0d2) Study-desk wooden letterbox ("远方信匣") when Little World keepsake cards have arrived
	if not travel.world_keepsakes().is_empty():
		_draw_world_letterbox(k)

	# 0e) Year-end winter & traditional festival atmosphere + indoor living micro-details
	_draw_festival_and_life(k, gplace)

	# 1) Steaming West Lake Longjing or Jingdezhen blue-and-white teacup on the coffee table
	if _tea_t > 0.0 or _porcelain_tea_t > 0.0 or gplace == "hangzhou":
		var ta: Array = k.get("tea_at", [167, 535])
		var tc := Vector2(float(ta[0]), float(ta[1]))
		var is_blue_white := _porcelain_tea_t > 0.0 and gplace != "hangzhou"
		draw_circle(tc + Vector2(0, 1.2), 3.6, Color(0.2, 0.15, 0.1, 0.25))
		draw_circle(tc + Vector2(0, 0.6), 3.3, Color(0.74, 0.56, 0.36) if is_blue_white else Color(0.95, 0.96, 0.94))
		draw_circle(tc + Vector2(0, -0.6), 2.5, Color(0.96, 0.98, 1.0) if is_blue_white else Color(0.98, 0.99, 0.96))
		if is_blue_white:
			draw_arc(tc + Vector2(0, -0.5), 2.15, 0.2, PI - 0.2, 12, Color(0.22, 0.46, 0.82, 0.88), 0.75)
		draw_circle(tc + Vector2(0, -0.8), 1.7, Color(0.56, 0.74, 0.42))
		if gplace == "hangzhou":
			_draw_gift_slip(tc + Vector2(4.6, 0.8))
		for i in 3:
			var ph := fmod(_anim_clock * 0.7 + i * 0.33, 1.0)
			var wy := tc.y - 2.8 - ph * 6.5
			var wx := tc.x + sin(_anim_clock * 2.6 + i * 2.1) * 1.4
			draw_circle(Vector2(wx, wy), 0.85 * (1.0 - ph * 0.5), Color(1, 1, 1, (1.0 - ph) * 0.55))

	# 2) Dining table snack dish (Suichang zongzi / Xianghu radish / Changbaishan hot-spring eggs)
	var show_snack := _snack if _snack_t > 0.0 else (gplace if gplace in ["suichang", "xianghu", "changbaishan"] else "")
	if show_snack != "":
		var sa: Array = k.get("snack_at", [368, 565])
		var sc := Vector2(float(sa[0]), float(sa[1]))
		draw_circle(sc + Vector2(0, 1.0), 4.2, Color(0.2, 0.15, 0.1, 0.22))
		if show_snack == "suichang":
			draw_circle(sc, 3.8, Color(0.84, 0.72, 0.48))
			draw_line(sc + Vector2(-2.2, 0.3), sc + Vector2(2.2, -0.7), Color(0.32, 0.56, 0.28), 2.2)
			draw_line(sc + Vector2(-0.2, -1.6), sc + Vector2(0.2, 1.0), Color(0.88, 0.78, 0.52), 0.7)
		elif show_snack == "changbaishan":
			draw_circle(sc, 3.9, Color(0.82, 0.68, 0.44))
			draw_circle(sc + Vector2(-1.2, -0.3), 1.45, Color(0.98, 0.97, 0.94))
			draw_circle(sc + Vector2(1.3, 0.4), 1.45, Color(0.98, 0.97, 0.94))
			draw_circle(sc + Vector2(1.3, 0.3), 0.72, Color(0.98, 0.74, 0.24))
			for i in 2:
				var eph := fmod(_anim_clock * 0.65 + i * 0.5, 1.0)
				draw_circle(sc + Vector2(sin(_anim_clock * 2.3 + i) * 1.1, -2.5 - eph * 5.2),
					0.75 * (1.0 - eph * 0.4), Color(1, 1, 1, (1.0 - eph) * 0.5))
		else:
			draw_circle(sc, 3.6, Color(0.95, 0.94, 0.90))
			for j in 5:
				var off := Vector2(cos(j * 1.25) * 1.4, sin(j * 1.25) * 1.1 - 0.3)
				draw_circle(sc + off, 0.95, Color(0.76, 0.52, 0.26))
		if gplace == show_snack:
			_draw_gift_slip(sc + Vector2(4.8, 0.8))

	# 3) Floating particles above whichever souvenir was just interacted with
	if _fx_t > 0.0 and _souvenir_nodes.has(_fx_place):
		var top: Vector2 = _souvenir_nodes[_fx_place]["top"]
		var fade := clampf(_fx_t / 0.8, 0.0, 1.0)
		match _fx_place:
			"xiamen":
				for i in 3:
					var ph := fmod(_anim_clock * 0.55 + i * 0.33, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.4 + i * 2.0) * 3.5 + (i - 1) * 3.2, -1.5 - ph * 10.0)
					var a := (1.0 - ph) * fade
					_draw_music_note(pos, i % 2 == 1, a)
			"dunhuang":
				for i in 6:
					var ph := fmod(_anim_clock * 0.65 + i * 0.17, 1.0)
					var pos := top + Vector2((i - 2.5) * 2.2 + sin(_anim_clock * 3.0 + i) * 1.8, 3.0 - ph * 7.0)
					draw_circle(pos, 0.75, Color(0.98, 0.84, 0.45, (1.0 - ph) * fade * 0.9))
			"shanghai":
				for i in 6:
					var ang := _anim_clock * 2.8 + i * TAU / 6.0
					var pos := top + Vector2(cos(ang) * 4.2, 4.0 + sin(ang * 1.3) * 3.2 - (1.0 - _fx_t / _fx_dur) * 3.0)
					draw_circle(pos, 0.7, Color(1.0, 0.88, 0.96, fade * 0.9))
			"mohe":
				for b in 2:
					var pts := PackedVector2Array()
					for s in 9:
						var u := (float(s) / 8.0 - 0.5) * 11.0
						var y := -2.5 - b * 2.2 + sin(_anim_clock * 3.2 + s * 0.7 + b) * 1.6
						pts.append(top + Vector2(u, y))
					var acol := Color(0.32, 0.98, 0.72, 0.72 * fade) if b == 0 else Color(0.72, 0.48, 1.0, 0.65 * fade)
					draw_polyline(pts, acol, 1.4, true)
			"harbin":
				for i in 6:
					var ang := _anim_clock * 2.4 + i * TAU / 6.0
					var pos := top + Vector2(cos(ang) * 4.4, 2.0 + sin(ang * 1.2) * 2.8)
					var icol := Color(0.58, 0.92, 1.0, fade * 0.9) if i % 2 == 0 else Color(1.0, 0.68, 0.90, fade * 0.85)
					draw_circle(pos, 0.75, icol)
			"qingdao":
				for i in 5:
					var ph := fmod(_anim_clock * 0.6 + i * 0.2, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.8 + i * 1.5) * 4.2 + (i - 2) * 1.4, 1.0 - ph * 8.0)
					var scol := Color(0.62, 0.88, 1.0, (1.0 - ph) * fade * 0.9) if i % 2 == 0 else Color(1.0, 0.94, 0.86, (1.0 - ph) * fade * 0.9)
					draw_circle(pos, 0.72, scol)
			"sailimu":
				for i in 5:
					var ph := fmod(_anim_clock * 0.55 + i * 0.2, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.2 + i * 1.4) * 3.8, 1.5 - ph * 7.0)
					var lcol := Color(0.42, 0.78, 1.0, (1.0 - ph) * fade * 0.9) if i % 2 == 0 else Color(1.0, 0.98, 0.92, (1.0 - ph) * fade * 0.9)
					draw_circle(pos, 0.72, lcol)
			"huaniaodao":
				var sweep := sin(_anim_clock * 2.4) * 6.0
				draw_line(top + Vector2(0, 1.8), top + Vector2(sweep - 3.5, -5.5), Color(1.0, 0.90, 0.52, 0.55 * fade), 2.2, true)
				draw_line(top + Vector2(0, 1.8), top + Vector2(sweep + 3.5, -5.5), Color(1.0, 0.94, 0.68, 0.45 * fade), 1.6, true)
			"otaru":
				for i in 6:
					var ang := _anim_clock * 2.5 + i * TAU / 6.0
					var pos := top + Vector2(cos(ang) * 4.0, 2.2 + sin(ang * 1.3) * 2.6)
					var gcol := Color(0.66, 0.92, 1.0, fade * 0.92) if i % 2 == 0 else Color(1.0, 0.78, 0.44, fade * 0.88)
					draw_circle(pos, 0.74, gcol)
			"chengdu":
				var ph := 1.0 - (_fx_t / _fx_dur)
				var pos := top + Vector2(sin(_anim_clock * 3.0) * 1.5, -ph * 8.0)
				draw_circle(pos + Vector2(-0.9, 0), 1.1, Color(0.98, 0.45, 0.58, fade))
				draw_circle(pos + Vector2(0.9, 0), 1.1, Color(0.98, 0.45, 0.58, fade))
				draw_polygon(PackedVector2Array([pos + Vector2(-1.9, 0.3), pos + Vector2(1.9, 0.3), pos + Vector2(0, 2.5)]),
					PackedColorArray([Color(0.98, 0.45, 0.58, fade), Color(0.98, 0.45, 0.58, fade), Color(0.98, 0.45, 0.58, fade)]))
			"huangshan":
				for i in 5:
					var ph := fmod(_anim_clock * 0.9 + i * 0.2, 1.0)
					var pos := top + Vector2((i - 2) * 1.8, -2.0 + ph * 5.0)
					draw_circle(pos, 0.65, Color(0.72, 0.92, 1.0, (1.0 - ph) * fade * 0.85))
			"lhasa":
				for i in 5:
					var ph := fmod(_anim_clock * 0.65 + i * 0.2, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.6 + i * 1.5) * 3.8, 1.2 - ph * 7.5)
					var tcol := Color(0.28, 0.82, 0.78, (1.0 - ph) * fade * 0.92) if i % 2 == 0 else Color(1.0, 0.84, 0.36, (1.0 - ph) * fade * 0.92)
					draw_circle(pos, 0.74, tcol)
			"chongqing":
				for i in 4:
					var ph := fmod(_anim_clock * 0.75 + i * 0.25, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 3.1 + i * 1.7) * 2.2 + (i - 1.5) * 1.2, 0.5 - ph * 8.2)
					var hcol := Color(1.0, 0.58, 0.28, (1.0 - ph) * fade * 0.82) if i == 0 else Color(1.0, 0.96, 0.90, (1.0 - ph) * fade * 0.68)
					draw_circle(pos, 0.82 * (1.0 - ph * 0.35), hcol)
			"sanya":
				for i in 5:
					var ph := fmod(_anim_clock * 0.7 + i * 0.2, 1.0)
					var pos := top + Vector2((i - 2) * 2.0 + sin(_anim_clock * 2.8 + i) * 1.4, 1.2 - sin(ph * PI) * 6.5)
					var wcol := Color(0.32, 0.86, 0.92, (1.0 - ph) * fade * 0.92) if i % 2 == 0 else Color(1.0, 0.98, 0.94, (1.0 - ph) * fade * 0.88)
					draw_circle(pos, 0.72, wcol)
			"kyoto":
				for i in 4:
					var ph := fmod(_anim_clock * 0.6 + i * 0.25, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.5 + i * 1.9) * 4.2, -3.5 + ph * 8.0)
					var mcol := Color(0.94, 0.34, 0.24, (1.0 - ph * 0.7) * fade * 0.92) if i % 2 == 0 else Color(0.98, 0.68, 0.22, (1.0 - ph * 0.7) * fade * 0.88)
					draw_circle(pos, 0.78, mcol)
			"altay":
				for i in 6:
					var ph := fmod(_anim_clock * 0.65 + i * 0.17, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.7 + i * 1.4) * 4.2 + (i - 2.5) * 1.2, 1.5 - ph * 8.2)
					var scol2 := Color(0.92, 0.97, 1.0, (1.0 - ph) * fade * 0.95) if i % 2 == 0 else Color(1.0, 0.86, 0.48, (1.0 - ph) * fade * 0.9)
					draw_circle(pos, 0.76, scol2)
			"luoyang":
				for i in 5:
					var ph := fmod(_anim_clock * 0.58 + i * 0.2, 1.0)
					var pos := top + Vector2(sin(_anim_clock * 2.3 + i * 1.6) * 4.0, 1.8 - ph * 8.0)
					var pcol := Color(0.98, 0.48, 0.64, (1.0 - ph * 0.6) * fade * 0.92) if i % 2 == 0 else Color(1.0, 0.84, 0.40, (1.0 - ph * 0.6) * fade * 0.90)
					draw_circle(pos, 0.82, pcol)
			_:
				for i in 3:
					var ang := _anim_clock * 2.2 + i * TAU / 3.0
					var pos := top + Vector2(cos(ang) * 3.5, 2.0 + sin(ang) * 2.0)
					draw_circle(pos, 0.7, Color(1.0, 0.95, 0.72, fade * 0.85))


func _draw_footprint_map(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(1.0, 1.2), r.size), Color(0.18, 0.12, 0.08, 0.28))
	draw_rect(r, Color(0.56, 0.38, 0.24))                                  # warm wooden frame
	var inner := r.grow(-1.6)
	draw_rect(inner, Color(0.84, 0.91, 0.94))                              # soft sea mist background
	# Hand-drawn watercolor mainland silhouette + Hokkaido island
	var land_uv := [
		Vector2(0.04, 0.26), Vector2(0.24, 0.18), Vector2(0.48, 0.22), Vector2(0.68, 0.06),
		Vector2(0.84, 0.14), Vector2(0.78, 0.34), Vector2(0.83, 0.58), Vector2(0.76, 0.82),
		Vector2(0.54, 0.92), Vector2(0.32, 0.86), Vector2(0.18, 0.64), Vector2(0.06, 0.48),
	]
	var land_pts := PackedVector2Array()
	for uv in land_uv:
		land_pts.append(inner.position + Vector2(uv.x * inner.size.x, uv.y * inner.size.y))
	draw_colored_polygon(land_pts, Color(0.95, 0.91, 0.80))
	draw_polyline(land_pts, Color(0.72, 0.63, 0.49, 0.55), 0.6, true)
	# Small Hokkaido, Honshu (Kyoto) & Hainan (Sanya) island silhouettes in the sea
	var hok_center := inner.position + Vector2(inner.size.x * 0.91, inner.size.y * 0.20)
	draw_circle(hok_center, 2.2, Color(0.95, 0.91, 0.80))
	var hon_center := inner.position + Vector2(inner.size.x * 0.90, inner.size.y * 0.45)
	draw_circle(hon_center, 2.0, Color(0.95, 0.91, 0.80))
	var hai_center := inner.position + Vector2(inner.size.x * 0.53, inner.size.y * 0.94)
	draw_circle(hai_center, 1.6, Color(0.95, 0.91, 0.80))
	# Brass corner tacks
	draw_circle(inner.position + Vector2(1.6, 1.6), 0.7, Color(0.84, 0.68, 0.32))
	draw_circle(inner.position + Vector2(inner.size.x - 1.6, 1.6), 0.7, Color(0.84, 0.68, 0.32))
	var visited := travel.visited_place_ids()
	var prev_pt := Vector2(-1, -1)
	for pid in MAP_POINTS:
		var uv: Array = MAP_POINTS[pid]
		var pt := inner.position + Vector2(2.5 + float(uv[0]) * (inner.size.x - 5.0), 2.5 + float(uv[1]) * (inner.size.y - 5.0))
		if visited.has(pid):
			if prev_pt.x > 0 and prev_pt.distance_to(pt) < 12.0:
				draw_line(prev_pt, pt, Color(0.82, 0.48, 0.34, 0.28), 0.55)
			prev_pt = pt
	for pid in MAP_POINTS:
		var uv: Array = MAP_POINTS[pid]
		var pt := inner.position + Vector2(2.5 + float(uv[0]) * (inner.size.x - 5.0), 2.5 + float(uv[1]) * (inner.size.y - 5.0))
		if visited.has(pid):
			draw_circle(pt, 1.35, Color(1.0, 0.84, 0.36, 0.62))
			draw_circle(pt, 0.82, Color(0.90, 0.34, 0.28))
		else:
			draw_circle(pt, 0.55, Color(0.55, 0.50, 0.44, 0.45))


func _pack_caption() -> String:
	if travel.is_away():
		var a := travel.away()
		var g: Array = a.get("gear", []) if a.get("gear") is Array else []
		if not g.is_empty():
			var names := PackedStringArray()
			for id in g:
				names.append(str(Travel.PACK_ITEMS.get(str(id), {}).get("short", id)))
			return "门口玄关的小行囊篮（她把%s背在身上出门啦）" % "、".join(names)
		return "门口玄关的小行囊篮（她正在外面旅行）"
	var items := travel.pack_items()
	if items.is_empty():
		return "门口玄关的小行囊篮（空着 · 点一下替她备好出门随身装备）"
	var parts := PackedStringArray()
	for it in items:
		parts.append(str(it.get("name", "")))
	return "玄关小行囊已备好：%s · 点一下调整" % "、".join(parts)


func _draw_pack_basket(at: Vector2) -> void:
	var away_now := travel.is_away()
	var ids := [] if away_now else travel.pack_ids()
	# Soft warm woven mat + rattan basket shadow
	draw_circle(at + Vector2(0, 2.2), 7.2, Color(0.20, 0.14, 0.09, 0.22))
	draw_rect(Rect2(at + Vector2(-8.2, -1.2), Vector2(16.4, 6.2)), Color(0.46, 0.56, 0.68, 0.42))   # blue-grey welcome mat trim
	# Packed items peeking out of the rattan basket (up to 2 items)
	for i in ids.size():
		var id := str(ids[i])
		var ix := at.x + (-2.8 if ids.size() > 1 and i == 0 else (2.8 if ids.size() > 1 else 0.0))
		var iy := at.y - 3.6
		var ip := Vector2(ix, iy)
		match id:
			"satchel":
				# Blue-grey canvas satchel + warm-orange flap buckle
				draw_rect(Rect2(ip + Vector2(-3.0, -2.2), Vector2(6.0, 4.6)), Color(0.36, 0.47, 0.60))
				draw_rect(Rect2(ip + Vector2(-2.6, -2.0), Vector2(5.2, 2.1)), Color(0.48, 0.60, 0.73))
				draw_circle(ip + Vector2(0, -0.1), 0.85, Color(0.95, 0.56, 0.24))
			"flask":
				# Warm-orange thermos bottle + silver cap
				draw_rect(Rect2(ip + Vector2(-1.8, -3.4), Vector2(3.6, 5.6)), Color(0.93, 0.52, 0.22))
				draw_line(ip + Vector2(-1.8, -1.2), ip + Vector2(1.8, -1.2), Color(0.36, 0.47, 0.60), 0.9)
				draw_rect(Rect2(ip + Vector2(-1.3, -4.6), Vector2(2.6, 1.3)), Color(0.86, 0.89, 0.93))
			"umbrella":
				# Folded sky-blue-grey umbrella + curved wooden handle
				draw_line(ip + Vector2(-1.8, 1.4), ip + Vector2(1.6, -3.6), Color(0.40, 0.56, 0.72), 2.3)
				draw_line(ip + Vector2(-0.4, -0.8), ip + Vector2(0.8, -0.2), Color(0.95, 0.58, 0.26), 0.9)
				draw_arc(ip + Vector2(2.1, -4.0), 1.0, PI * 0.9, TAU * 0.95, 8, Color(0.58, 0.38, 0.22), 0.9)
			"lantern":
				# Glowing warm-orange mini travel lantern with blue-grey cap
				draw_circle(ip + Vector2(0, -1.2), 3.2, Color(1.0, 0.78, 0.34, 0.35))
				draw_rect(Rect2(ip + Vector2(-1.9, -2.8), Vector2(3.8, 3.8)), Color(0.98, 0.66, 0.24))
				draw_circle(ip + Vector2(0, -0.9), 1.2, Color(1.0, 0.95, 0.74))
				draw_line(ip + Vector2(-2.3, -2.9), ip + Vector2(2.3, -2.9), Color(0.34, 0.43, 0.54), 1.1)
	# Woven rattan basket body (drawn in front of lower item bases so items sit inside it!)
	var body_pts := PackedVector2Array([
		at + Vector2(-6.6, -2.2), at + Vector2(6.6, -2.2),
		at + Vector2(5.4, 3.4), at + Vector2(-5.4, 3.4),
	])
	draw_colored_polygon(body_pts, Color(0.79, 0.61, 0.38))
	draw_line(at + Vector2(-6.8, -2.2), at + Vector2(6.8, -2.2), Color(0.62, 0.44, 0.25), 1.2)
	draw_line(at + Vector2(-5.9, 0.5), at + Vector2(5.9, 0.5), Color(0.66, 0.48, 0.28, 0.75), 0.7)
	# Cute little blue-grey + warm-orange ribbon tag on basket front
	draw_rect(Rect2(at + Vector2(-1.8, -1.1), Vector2(3.6, 2.2)), Color(0.36, 0.47, 0.60))
	draw_circle(at + Vector2(0, 0.0), 0.65, Color(0.95, 0.56, 0.24))


func _draw_wardrobe_accessories(k: Dictionary) -> void:
	var unlocked := travel.unlocked_accessories()
	if unlocked.is_empty():
		return
	var ids := {}
	for u in unlocked:
		ids[str(u.get("id", ""))] = true

	# 1) sea_hat: seaside straw hat with warm-orange ribbon on top center of wardrobe
	if ids.has("sea_hat"):
		var ha: Array = k.get("wardrobe_hat_at", [148, 349])
		var hc := Vector2(float(ha[0]), float(ha[1]))
		draw_line(hc + Vector2(-5.2, 1.0), hc + Vector2(5.2, 1.0), Color(0.24, 0.16, 0.10, 0.26), 1.5)
		draw_line(hc + Vector2(-5.0, 0.4), hc + Vector2(5.0, 0.4), Color(0.93, 0.82, 0.55), 1.8)
		draw_circle(hc + Vector2(0, -1.0), 2.8, Color(0.95, 0.85, 0.58))
		draw_line(hc + Vector2(-2.7, -0.2), hc + Vector2(2.7, -0.2), Color(0.94, 0.52, 0.24), 1.0)
		draw_line(hc + Vector2(2.2, 0.1), hc + Vector2(3.8, 2.2), Color(0.94, 0.52, 0.24), 0.85)

	# 2) rain_charm: Jiangnan celadon-bamboo tassel charm on left wardrobe knob
	if ids.has("rain_charm"):
		var ra: Array = k.get("wardrobe_rain_at", [145, 384])
		var rc := Vector2(float(ra[0]), float(ra[1]))
		draw_line(rc, rc + Vector2(0, 3.2), Color(0.35, 0.55, 0.48), 0.7)
		draw_circle(rc + Vector2(0, 3.8), 1.35, Color(0.46, 0.78, 0.66))
		draw_line(rc + Vector2(-0.5, 5.0), rc + Vector2(-0.8, 7.2), Color(0.38, 0.64, 0.56), 0.65)
		draw_line(rc + Vector2(0.5, 5.0), rc + Vector2(0.8, 7.2), Color(0.38, 0.64, 0.56), 0.65)

	# 3) wind_cape: frontier warm-orange brass clasp & tassel on right wardrobe knob
	if ids.has("wind_cape"):
		var wa: Array = k.get("wardrobe_wind_at", [153, 384])
		var wc := Vector2(float(wa[0]), float(wa[1]))
		draw_line(wc, wc + Vector2(0, 3.0), Color(0.72, 0.44, 0.22), 0.7)
		draw_circle(wc + Vector2(0, 3.7), 1.4, Color(0.95, 0.56, 0.22))
		draw_circle(wc + Vector2(0, 3.7), 0.65, Color(1.0, 0.86, 0.48))
		draw_line(wc + Vector2(0, 5.0), wc + Vector2(0, 7.4), Color(0.92, 0.48, 0.20), 0.85)

	# 4) snow_boots: cozy pair of blue-grey fleece-cuffed snow boots + folded scarf at wardrobe base
	if ids.has("snow_boots"):
		var ba: Array = k.get("wardrobe_boots_at", [148, 417])
		var bc := Vector2(float(ba[0]), float(ba[1]))
		draw_circle(bc + Vector2(0, 1.3), 4.6, Color(0.18, 0.13, 0.09, 0.22))
		for dx in [-2.1, 2.1]:
			var bp := bc + Vector2(dx, 0)
			draw_rect(Rect2(bp + Vector2(-1.5, -2.6), Vector2(3.0, 3.4)), Color(0.38, 0.49, 0.62))
			draw_rect(Rect2(bp + Vector2(-1.7, -3.3), Vector2(3.4, 1.2)), Color(0.97, 0.96, 0.93))
			draw_line(bp + Vector2(-1.5, 0.9), bp + Vector2(1.7, 0.9), Color(0.92, 0.55, 0.25), 0.8)


func _draw_world_letterbox(k: Dictionary) -> void:
	var ba: Array = k.get("world_box_at", [418, 399])
	if ba.size() < 2:
		return
	var at := Vector2(float(ba[0]), float(ba[1]))
	var cnt := mini(travel.world_keepsakes().size(), 3)
	# Warm cedarwood letterbox shadow & base on the study desk
	draw_circle(at + Vector2(0, 1.8), 6.2, Color(0.18, 0.12, 0.08, 0.24))
	draw_rect(Rect2(at + Vector2(-6.2, -1.6), Vector2(12.4, 5.2)), Color(0.58, 0.39, 0.23))
	draw_rect(Rect2(at + Vector2(-5.6, -2.6), Vector2(11.2, 2.0)), Color(0.46, 0.30, 0.18))
	# Cream index cards peeking out of the box slot (1..3 stacked edges)
	for i in cnt:
		var off_x := (i - (cnt - 1) * 0.5) * 2.2
		var card_pos := at + Vector2(off_x - 2.6, -4.5 + i * 0.35)
		draw_rect(Rect2(card_pos, Vector2(5.2, 3.4)), Color(0.99, 0.97, 0.91))
		draw_line(card_pos + Vector2(0.8, 1.1), card_pos + Vector2(4.2, 1.1), Color(0.42, 0.50, 0.62, 0.65), 0.55)
	# Front wood lip + warm brass clasp + tiny coral wax seal
	draw_rect(Rect2(at + Vector2(-6.2, -0.8), Vector2(12.4, 4.2)), Color(0.68, 0.47, 0.28))
	draw_line(at + Vector2(-6.2, -0.8), at + Vector2(6.2, -0.8), Color(0.84, 0.64, 0.40), 0.75)
	draw_rect(Rect2(at + Vector2(-1.3, 0.2), Vector2(2.6, 1.8)), Color(0.94, 0.76, 0.36))
	draw_circle(at + Vector2(3.6, -2.8), 0.95, Color(0.86, 0.34, 0.30))


func _draw_festival_and_life(k: Dictionary, gplace: String) -> void:
	var fkind := _fest_kind()

	# A) Porch festive red lanterns under the eaves (swaying gently in the breeze)
	if are_fest_lanterns_on():
		for idx in PORCH_LANTERNS.size():
			var lp: Vector2 = PORCH_LANTERNS[idx]
			var sway := sin(_anim_clock * 1.9 + idx * 1.7) * 0.85
			var body := lp + Vector2(sway, 3.4)
			var pulse := 0.24 + 0.08 * sin(_anim_clock * 3.1 + idx)
			draw_circle(body, 6.2, Color(1.0, 0.56, 0.28, pulse))
			draw_line(lp + Vector2(0, -1.6), body + Vector2(0, -3.2), Color(0.76, 0.56, 0.22), 0.8)
			# Plump crimson silk lantern + warm glowing core + gold caps + silk tassel
			draw_circle(body + Vector2(-0.9, 0), 3.1, Color(0.86, 0.16, 0.16))
			draw_circle(body + Vector2(0.9, 0), 3.1, Color(0.86, 0.16, 0.16))
			draw_circle(body, 2.8, Color(0.96, 0.24, 0.18))
			draw_circle(body, 1.45, Color(1.0, 0.84, 0.42, 0.85))
			draw_rect(Rect2(body + Vector2(-2.1, -3.5), Vector2(4.2, 1.0)), Color(0.92, 0.74, 0.28))
			draw_rect(Rect2(body + Vector2(-1.9, 2.6), Vector2(3.8, 0.9)), Color(0.92, 0.74, 0.28))
			var tail_x := sway * 1.45
			draw_line(body + Vector2(0, 3.5), body + Vector2(tail_x, 6.8), Color(0.95, 0.76, 0.28), 0.9)
			draw_line(body + Vector2(-0.5, 4.2), body + Vector2(tail_x - 0.8, 6.5), Color(0.90, 0.22, 0.18), 0.7)
			draw_line(body + Vector2(0.5, 4.2), body + Vector2(tail_x + 0.8, 6.5), Color(0.90, 0.22, 0.18), 0.7)

	# B) Winter yard cute snowman (wearing Dafeiyu's blue-grey knit hat & warm-orange scarf!)
	if _has_snowman():
		var sp := SNOWMAN_AT
		draw_circle(sp + Vector2(0, 2.6), 5.8, Color(0.18, 0.22, 0.30, 0.22))
		# Twig arms
		draw_line(sp + Vector2(-3.8, -1.8), sp + Vector2(-6.8, -4.2), Color(0.45, 0.31, 0.20), 0.85)
		draw_line(sp + Vector2(3.8, -1.8), sp + Vector2(6.8, -4.0), Color(0.45, 0.31, 0.20), 0.85)
		# Lower & upper snowballs with soft blue-white snow shading
		draw_circle(sp + Vector2(0, 0.4), 4.7, Color(0.86, 0.92, 0.98))
		draw_circle(sp + Vector2(-0.4, 0.0), 4.3, Color(0.98, 0.99, 1.0))
		draw_circle(sp + Vector2(0, -5.0), 3.4, Color(0.88, 0.93, 0.99))
		draw_circle(sp + Vector2(-0.3, -5.3), 3.1, Color(0.99, 1.0, 1.0))
		# Blue-grey knit beanie + cream pom-pom
		draw_arc(sp + Vector2(0, -7.2), 2.9, PI, TAU, 10, Color(0.38, 0.49, 0.62), 2.4)
		draw_line(sp + Vector2(-3.2, -7.0), sp + Vector2(3.2, -7.0), Color(0.48, 0.60, 0.73), 1.3)
		draw_circle(sp + Vector2(0.2, -9.8), 1.15, Color(0.98, 0.96, 0.90))
		# Warm-orange scarf + trailing tail
		draw_line(sp + Vector2(-3.0, -2.5), sp + Vector2(3.0, -2.5), Color(0.95, 0.54, 0.22), 1.7)
		draw_line(sp + Vector2(1.4, -2.2), sp + Vector2(2.3, 1.2), Color(0.95, 0.54, 0.22), 1.4)
		# Coal eyes, rosy cheeks & tiny carrot nose
		draw_circle(sp + Vector2(-1.1, -5.5), 0.48, Color(0.20, 0.18, 0.22))
		draw_circle(sp + Vector2(1.1, -5.5), 0.48, Color(0.20, 0.18, 0.22))
		draw_line(sp + Vector2(0.1, -4.8), sp + Vector2(1.9, -4.5), Color(0.96, 0.48, 0.18), 0.95)
		draw_circle(sp + Vector2(0, -0.4), 0.48, Color(0.36, 0.46, 0.58))
		draw_circle(sp + Vector2(0, 1.4), 0.48, Color(0.36, 0.46, 0.58))

	# C) Indoor red paper-cut window flowers (红窗花) & tilted diamond Fu (小福字)
	if fkind in ["dongzhi", "newyear", "xiaonian", "chuxi", "spring_festival", "yuanxiao"]:
		for wf in WINDOW_FLOWERS:
			var c := Color(0.88, 0.18, 0.20, 0.88)
			var pts := PackedVector2Array([
				wf + Vector2(0, -3.6), wf + Vector2(3.6, 0),
				wf + Vector2(0, 3.6), wf + Vector2(-3.6, 0),
			])
			draw_colored_polygon(pts, c)
			draw_circle(wf, 1.2, Color(0.98, 0.88, 0.72, 0.82))
			for a in 4:
				var ang := a * PI * 0.5 + PI * 0.25
				draw_circle(wf + Vector2(cos(ang), sin(ang)) * 1.9, 0.65, c)
	if fkind in ["newyear", "xiaonian", "chuxi", "spring_festival"]:
		var df := DOOR_FU_AT
		var fu_pts := PackedVector2Array([
			df + Vector2(0, -3.8), df + Vector2(3.8, 0),
			df + Vector2(0, 3.8), df + Vector2(-3.8, 0),
		])
		draw_colored_polygon(fu_pts, Color(0.86, 0.15, 0.16))
		draw_line(df + Vector2(-1.3, -0.8), df + Vector2(1.3, -0.8), Color(0.98, 0.84, 0.36), 0.8)
		draw_line(df + Vector2(0, -1.6), df + Vector2(0, 1.6), Color(0.98, 0.84, 0.36), 0.8)
		draw_line(df + Vector2(-1.1, 0.7), df + Vector2(1.1, 0.7), Color(0.98, 0.84, 0.36), 0.7)

	# D) Festive delicacy on dining / coffee table (when no travel snack overrides it)
	var travel_snack_active := _snack_t > 0.0 or gplace in ["suichang", "xianghu", "changbaishan"]
	var ffood := _active_fest_food()
	if ffood != "" and not travel_snack_active:
		if ffood == "mooncake":
			var mc := Vector2(154, 536)
			draw_circle(mc + Vector2(0, 0.9), 3.6, Color(0.20, 0.15, 0.10, 0.22))
			draw_circle(mc, 3.3, Color(0.96, 0.94, 0.88))
			draw_circle(mc + Vector2(-0.9, -0.2), 1.35, Color(0.86, 0.56, 0.20))
			draw_circle(mc + Vector2(1.1, 0.4), 1.25, Color(0.90, 0.62, 0.24))
		else:
			var sc := FEST_DISH_AT
			draw_circle(sc + Vector2(0, 1.1), 4.4, Color(0.20, 0.15, 0.10, 0.24))
			if ffood == "tangyuan":
				# Celadon bowl with plump white tangyuan & golden osmanthus
				draw_circle(sc, 4.0, Color(0.76, 0.88, 0.86))
				draw_circle(sc + Vector2(0, -0.3), 3.2, Color(0.98, 0.96, 0.90))
				for off in [Vector2(-1.1, -0.6), Vector2(1.1, -0.5), Vector2(-0.3, 0.9), Vector2(1.2, 0.8)]:
					draw_circle(sc + off, 1.05, Color(1.0, 1.0, 0.99))
				draw_circle(sc + Vector2(0.1, -0.2), 0.45, Color(0.96, 0.74, 0.20))
			elif ffood == "jiaozi":
				# Warm plate of plump crescent dumplings + soy-vinegar dipping saucer
				draw_circle(sc, 4.2, Color(0.97, 0.95, 0.90))
				draw_arc(sc, 3.6, 0.0, TAU, 14, Color(0.82, 0.34, 0.28, 0.65), 0.6)
				for off in [Vector2(-1.4, -0.8), Vector2(1.1, -0.8), Vector2(-1.2, 0.9), Vector2(1.2, 0.9), Vector2(0.0, 0.0)]:
					draw_circle(sc + off, 1.05, Color(0.99, 0.97, 0.91))
					draw_circle(sc + off + Vector2(0, -0.2), 0.65, Color(1.0, 0.99, 0.95))
				draw_circle(sc + Vector2(5.0, 0.6), 1.6, Color(0.95, 0.94, 0.90))
				draw_circle(sc + Vector2(5.0, 0.6), 1.0, Color(0.42, 0.22, 0.14))
			elif ffood == "laba":
				# Warm clay bowl of red-bean & jujube Laba porridge
				draw_circle(sc, 3.9, Color(0.62, 0.38, 0.24))
				draw_circle(sc + Vector2(0, -0.3), 3.0, Color(0.68, 0.26, 0.24))
				draw_circle(sc + Vector2(-0.9, -0.4), 0.65, Color(0.96, 0.88, 0.74))
				draw_circle(sc + Vector2(1.0, 0.3), 0.65, Color(0.92, 0.68, 0.28))
			for i in 3:
				var ph := fmod(_anim_clock * 0.68 + i * 0.33, 1.0)
				var spos := sc + Vector2(sin(_anim_clock * 2.4 + i * 1.9) * 1.5, -2.8 - ph * 6.0)
				draw_circle(spos, 0.82 * (1.0 - ph * 0.45), Color(1, 1, 1, (1.0 - ph) * 0.56))

	# E) Indoor living micro-details when she is actively cooking, reading, or left a warm pot on the stove!
	var actively_cooking := companion != null and companion.visible and not companion.is_busy_walking() and companion.at_spot == "cook"
	var warm_pot := travel.active_stove_warm()
	if not actively_cooking and not warm_pot.is_empty():
		var st_w := STOVE_AT
		draw_circle(st_w + Vector2(0, 1.2), 3.8, Color(0.20, 0.14, 0.10, 0.20))
		draw_rect(Rect2(st_w + Vector2(-2.8, -2.2), Vector2(5.6, 3.3)), Color(0.92, 0.56, 0.30))
		draw_line(st_w + Vector2(-3.5, -1.3), st_w + Vector2(3.5, -1.3), Color(0.42, 0.46, 0.54), 0.85)
		draw_arc(st_w + Vector2(0, -2.2), 2.6, PI, TAU, 10, Color(0.97, 0.94, 0.86), 1.1)
		draw_circle(st_w + Vector2(0, -3.4), 0.65, Color(0.90, 0.48, 0.22))
		for i in 2:
			var wph := fmod(_anim_clock * 0.52 + i * 0.5, 1.0)
			var wpos := st_w + Vector2(sin(_anim_clock * 2.0 + i * 2.2) * 1.3, -4.2 - wph * 5.6)
			draw_circle(wpos, 0.78 * (1.0 - wph * 0.45), Color(1.0, 0.99, 0.96, (1.0 - wph) * 0.42))
	if companion != null and companion.visible and not companion.is_busy_walking():
		if companion.at_spot == "cook":
			var st := STOVE_AT
			var flicker := 0.55 + 0.25 * sin(_anim_clock * 7.5)
			draw_circle(st + Vector2(0, 1.4), 4.6, Color(1.0, 0.52, 0.18, 0.35 * flicker))
			draw_arc(st + Vector2(0, 1.2), 2.9, 0.1, PI - 0.1, 10, Color(1.0, 0.62, 0.20, 0.85 * flicker), 1.0)
			# Warm cream-orange simmering pot on stove burner
			draw_rect(Rect2(st + Vector2(-3.0, -2.4), Vector2(6.0, 3.6)), Color(0.93, 0.56, 0.28))
			draw_line(st + Vector2(-3.8, -1.4), st + Vector2(3.8, -1.4), Color(0.42, 0.46, 0.54), 0.9)
			draw_arc(st + Vector2(0, -2.4), 2.8, PI, TAU, 10, Color(0.97, 0.94, 0.86), 1.2)
			draw_circle(st + Vector2(0, -3.7), 0.7, Color(0.92, 0.48, 0.22))
			for i in 3:
				var cph := fmod(_anim_clock * 0.85 + i * 0.33, 1.0)
				var cpos := st + Vector2(sin(_anim_clock * 3.0 + i * 2.0) * 1.8, -4.6 - cph * 7.5)
				draw_circle(cpos, 0.95 * (1.0 - cph * 0.4), Color(1.0, 0.99, 0.96, (1.0 - cph) * 0.62))
		elif companion.at_spot == "books":
			var bh := BOOK_HALO_AT
			var pulse := 0.20 + 0.06 * sin(_anim_clock * 2.2)
			draw_circle(bh, 9.5, Color(1.0, 0.86, 0.52, pulse))
			for i in 2:
				var rph := fmod(_anim_clock * 0.45 + i * 0.5, 1.0)
				var mpos := bh + Vector2(sin(_anim_clock * 1.8 + i * 2.5) * 3.2, 2.0 - rph * 7.0)
				draw_circle(mpos, 0.65, Color(1.0, 0.92, 0.62, (1.0 - rph) * 0.72))


func _draw_gift_slip(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(2.2, 1.5), Vector2(4.4, 3.0)), Color(1.0, 0.94, 0.88))
	draw_line(at + Vector2(-1.3, -0.3), at + Vector2(1.3, -0.3), Color(0.86, 0.44, 0.48, 0.85), 0.7)


func _rebuild() -> void:
	for c in get_children():
		if c != _fx_node:
			c.queue_free()
	_labels.clear()
	_card_hits.clear()
	_souvenir_hits.clear()
	_gifted_hits.clear()
	_souvenir_nodes.clear()
	var k := info()
	if k.is_empty():
		return

	# 1) Postcards kept for home: newest first; at 10+ completed trips, expands to 12-slot wide postcard wall
	var base_slots: Array = k.get("wall_slots", [])
	var wide_slots: Array = k.get("wide_wall_slots", [])
	var cards := travel.wall_trips()
	cards.reverse()
	var use_wide := travel.completed_long_trips() >= 10 and not wide_slots.is_empty() and cards.size() > base_slots.size()
	var slots: Array = wide_slots if use_wide else base_slots
	var size: Array = k.get("wide_card_size", [15.5, 11]) if use_wide else k.get("card_size", [20, 14])
	for i in mini(cards.size(), slots.size()):
		var tex := _thumb(travel.postcard_tex_name(cards[i]))
		if tex:
			var at := Vector2(slots[i][0], slots[i][1])
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = true
			s.scale = Vector2(float(size[0]) / tex.get_width(), float(size[1]) / tex.get_height())
			s.position = at
			s.rotation_degrees = [-4.0, 3.0, -2.0, 5.0, -3.0, 2.0][i % 6]
			add_child(s)
			_tag(at + Vector2(float(size[0]) * 0.5 - 4.5, float(size[1]) * 0.5 - 1.2), -s.rotation_degrees * 1.5)
			var crect := Rect2(at - Vector2(size[0], size[1]) * 0.5, Vector2(size[0], float(size[1]) + 2.0))
			_card_hits.append([crect, cards[i]])
			var comp := str(cards[i].get("companion", "")).strip_edges()
			var cnote := (" · 与" + comp + "同行") if comp != "" else ""
			_labels.append([crect, travel.trip_label(cards[i], "postcard_at") + cnote + " · 点开看这里的明信片"])

	# 2) Souvenirs on the 28-slot cabinet (plus Dali on the wall); gifted-away items keep their slot with 已送给XX
	var shelf: Array = k.get("shelf_slots", [])
	var groups := travel.souvenir_groups()
	var shelf_text := travel.shelf_labels()
	var shelf_idx := 0
	for idx in groups.size():
		var g: Dictionary = groups[idx]
		var pid := str(g["place"])
		var cnt := int(g["count"])
		var gto: Array = g["gifted_to"]
		var who_str := "、".join(PackedStringArray(gto)) if not gto.is_empty() else "家人"
		var name: String = travel.places.get(pid, {}).get("souvenir_tex", "")
		var base_lbl: String = shelf_text[idx] if idx < shelf_text.size() else str(g["name"])
		var label_str := (base_lbl + " · 以后再去还能带回新的") if cnt == 0 else (base_lbl + " · 点一下试试")

		if pid == "dali":
			var wa: Array = k.get("wall_art_at", [395, 389])
			var wsize := float(k.get("wall_art_size", 13))
			var at := Vector2(float(wa[0]), float(wa[1]))
			var s: Sprite2D = null
			var rw := wsize
			var rh := wsize
			if name != "" and ResourceLoader.exists(Travel.DIR + name):
				s = Sprite2D.new()
				s.texture = load(Travel.DIR + name)
				var sc := wsize / maxf(float(s.texture.get_width()), float(s.texture.get_height()))
				s.scale = Vector2.ONE * sc
				s.centered = true
				s.position = at
				add_child(s)
				rw = s.texture.get_width() * sc
				rh = s.texture.get_height() * sc
			else:
				s = _make_tiedye_fallback(at, wsize)
			var rect := Rect2(at.x - rw * 0.5 - 2.0, at.y - rh * 0.5 - 2.0, rw + 4.0, rh + 4.0)
			_labels.append([rect, label_str])
			if cnt == 0:
				s.modulate = Color(1.0, 0.95, 0.90, 0.36)
				_gift_tag(at + Vector2(rw * 0.3, rh * 0.35), -5.0)
				_gifted_hits.append([rect, {"name": str(g["name"]), "who": who_str}])
			else:
				_souvenir_hits.append([rect, pid])
				_souvenir_nodes[pid] = {"sprite": s, "base_pos": at, "base_rot": 0.0, "base_scale": s.scale,
					"top": at + Vector2(0, -rh * 0.5)}
			continue

		if shelf_idx >= shelf.size():
			continue
		if name != "" and ResourceLoader.exists(Travel.DIR + name):
			var s := Sprite2D.new()
			s.texture = load(Travel.DIR + name)
			var big := float(k.get("souvenir_h", 10.2))
			s.scale = Vector2.ONE * (big / sqrt(float(s.texture.get_width() * s.texture.get_height())))
			s.centered = false
			s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height())
			var at := Vector2(float(shelf[shelf_idx][0]), float(shelf[shelf_idx][1]))
			s.position = at
			add_child(s)
			var w := s.texture.get_width() * s.scale.x
			var h := s.texture.get_height() * s.scale.y
			var rect := Rect2(at.x - maxf(w * 0.5, 5.5), at.y - maxf(h, 9.5), maxf(w, 11.0), maxf(h, 9.5) + 3.0)
			_labels.append([rect, label_str])
			if cnt == 0:
				s.modulate = Color(1.0, 0.95, 0.90, 0.35)
				_gift_tag(at + Vector2(3.2, -1.0), 6.0)
				_gifted_hits.append([rect, {"name": str(g["name"]), "who": who_str}])
			else:
				if pid == "xuexiang" and _snow_lamp and ResourceLoader.exists("res://assets/generated/glow_warm.png"):
					_add_glow(at + Vector2(0, -big * 0.45), 22.0, Color(1.0, 0.82, 0.42, 0.75))
				if pid == "harbin" and _ice_lamp and ResourceLoader.exists("res://assets/generated/glow_warm.png"):
					_add_glow(at + Vector2(0, -big * 0.48), 23.0, Color(0.45, 0.88, 1.0, 0.78))
					_add_glow(at + Vector2(2.2, -big * 0.62), 14.0, Color(1.0, 0.58, 0.86, 0.48))
				if pid == "huaniaodao" and _lighthouse_lamp and ResourceLoader.exists("res://assets/generated/glow_warm.png"):
					_add_glow(at + Vector2(0, -big * 0.72), 21.0, Color(1.0, 0.88, 0.46, 0.82))
				if pid == "luoyang" and _peony_lamp and ResourceLoader.exists("res://assets/generated/glow_warm.png"):
					_add_glow(at + Vector2(0, -big * 0.55), 23.0, Color(1.0, 0.68, 0.54, 0.82))
					_add_glow(at + Vector2(0, -big * 0.55), 13.0, Color(1.0, 0.90, 0.50, 0.65))
				_tag(at + Vector2(3.2, -1.0), 6.0)
				_souvenir_hits.append([rect, pid])
				_souvenir_nodes[pid] = {"sprite": s, "base_pos": at, "base_rot": 0.0, "base_scale": s.scale,
					"top": at + Vector2(0, -h)}
			shelf_idx += 1

	# 2b) Pinned favorite travel photos ("墙上的照片角", up to 6 framed photos)
	var pslots: Array = k.get("photo_slots", [])
	var psize: Array = k.get("photo_size", [15, 10.5])
	var pinned := travel.pinned_photo_trips()
	for pi in mini(pinned.size(), pslots.size()):
		var ptrip: Dictionary = pinned[pi]
		var ptex := _thumb(str(ptrip.get("photo", "")))
		if ptex:
			var pat := Vector2(float(pslots[pi][0]), float(pslots[pi][1]))
			var rot: float = [-2.5, 2.0, -1.5, 2.5, -2.0, 1.5][pi % 6]
			var holder := Node2D.new()
			holder.position = pat
			holder.rotation_degrees = rot
			var border := ColorRect.new()
			border.color = Color(0.99, 0.98, 0.95)
			border.size = Vector2(float(psize[0]) + 1.6, float(psize[1]) + 2.2)
			border.position = -Vector2(border.size.x * 0.5, border.size.y * 0.46)
			holder.add_child(border)
			var ps := Sprite2D.new()
			ps.texture = ptex
			ps.centered = true
			ps.scale = Vector2(float(psize[0]) / ptex.get_width(), float(psize[1]) / ptex.get_height())
			holder.add_child(ps)
			var tack := ColorRect.new()
			tack.color = [Color(0.90, 0.36, 0.34), Color(0.32, 0.64, 0.88), Color(0.94, 0.74, 0.28)][pi % 3]
			tack.size = Vector2(1.6, 1.6)
			tack.position = Vector2(-0.8, -float(psize[1]) * 0.5 - 0.5)
			holder.add_child(tack)
			add_child(holder)
			var prect := Rect2(pat - Vector2(float(psize[0]), float(psize[1])) * 0.5, Vector2(float(psize[0]), float(psize[1])))
			_card_hits.append([prect, ptrip])
			var pname := str(travel.places.get(ptrip["place"], {}).get("name", ptrip["place"]))
			var pcomp := str(ptrip.get("companion", "")).strip_edges()
			var pcomp_txt := (" · 与" + pcomp + "同行") if pcomp != "" else ""
			_labels.append([prect, "墙上的照片角 · 第 %d 趟 %s%s · 点开看大图" % [travel.trip_no_of(ptrip), pname, pcomp_txt]])

	# 2c) 20-trip milestone footprint map hover tooltip
	if travel.completed_long_trips() >= 20:
		var ma: Array = k.get("map_wall_rect", [318, 610, 48, 25])
		if ma.size() == 4:
			var mrect := Rect2(float(ma[0]), float(ma[1]), float(ma[2]), float(ma[3]))
			var total_long := 0
			for pid in travel.places:
				if not travel.is_short_trip(str(pid)) and travel.can_go(str(pid)):
					total_long += 1
			var vcnt := travel.visited_place_ids().size()
			_labels.append([mrect, "「去过的地方」足迹小地图（已点亮 %d/%d 处）· 点开看旅行相册" % [vcnt, maxi(total_long, vcnt)]])

	# 3) Steaming tea / dining snack / gifted table serving hover labels
	var tgift := travel.active_table_gift()
	var gplace := str(tgift.get("place", ""))
	if _tea_t > 0.0 or _porcelain_tea_t > 0.0 or gplace == "hangzhou":
		var ta: Array = k.get("tea_at", [167, 535])
		var tlabel := _gift_table_label(tgift) if gplace == "hangzhou" else (
			"手绘青花小茶杯里刚斟了热茶" if _porcelain_tea_t > 0.0 else "刚泡好的西湖龙井，还冒着热气")
		_labels.append([Rect2(float(ta[0]) - 6.0, float(ta[1]) - 6.0, 14.0, 11.0), tlabel])
	var show_snack := _snack if _snack_t > 0.0 else (gplace if gplace in ["suichang", "xianghu", "changbaishan"] else "")
	if show_snack != "":
		var sa: Array = k.get("snack_at", [368, 565])
		var sname := "剥开的遂昌长粽" if show_snack == "suichang" else ("刚剥好的长白山温泉蛋，还冒着热气" if show_snack == "changbaishan" else "一碟萧山萝卜干")
		if gplace == show_snack:
			sname = _gift_table_label(tgift)
		_labels.append([Rect2(float(sa[0]) - 6.0, float(sa[1]) - 6.0, 14.0, 11.0), sname])

	# 4) Coffee-table note
	if notes.on_table:
		var at: Array = k.get("table_at", [0, 0])
		var paper := Vector2(at[0] + 14, at[1] - 3)
		_note(paper)
		_labels.append([Rect2(paper - Vector2(5, 4), Vector2(10, 8)), notes.caption])

	# 4b) Hallway travel pack basket glow (if mini lantern packed) + hover label
	var pack_ids := travel.pack_ids()
	var pack_at_arr: Array = k.get("pack_at", [185, 590])
	if pack_at_arr.size() == 2:
		var pat := Vector2(float(pack_at_arr[0]), float(pack_at_arr[1]))
		if pack_ids.has("lantern") and not travel.is_away() and ResourceLoader.exists("res://assets/generated/glow_warm.png"):
			_add_glow(pat + Vector2(3.0, -4.0), 20.0, Color(1.0, 0.78, 0.36, 0.72))
		var prect_arr: Array = k.get("pack_rect", [173, 579, 24, 19])
		var prect := Rect2(float(prect_arr[0]), float(prect_arr[1]), float(prect_arr[2]), float(prect_arr[3]))
		_labels.append([prect, _pack_caption()])

	# 4b2) Study-desk Little World keepsake letterbox + lingering stove warmth hover labels
	var wcards := travel.world_keepsakes()
	if not wcards.is_empty():
		var wba: Array = k.get("world_box_rect", [409, 391, 18, 15])
		if wba.size() == 4:
			var latest_card: Dictionary = wcards[0]
			var wbrect := Rect2(float(wba[0]), float(wba[1]), float(wba[2]), float(wba[3]))
			_labels.append([wbrect, "书桌「远方信匣」（收着 %d 张小世界字卡 · 最新：%s「%s」）· 点开翻看" % [
				wcards.size(), str(latest_card.get("place", "小世界")), str(latest_card.get("title", ""))]])
	var swarm := travel.active_stove_warm()
	if not swarm.is_empty():
		_labels.append([Rect2(STOVE_AT - Vector2(6.0, 6.0), Vector2(12.0, 10.0)),
			"厨房灶台上还温着刚做好的%s，锅沿暖乎乎的" % str(swarm.get("dish", "家常热菜"))])

	# 4c) Wardrobe unlocked travel accessories hover label
	var unlocked := travel.unlocked_accessories()
	if not unlocked.is_empty():
		var wrect_arr: Array = k.get("wardrobe_rect", [128, 344, 42, 82])
		if wrect_arr.size() == 4:
			var wrect := Rect2(float(wrect_arr[0]), float(wrect_arr[1]), float(wrect_arr[2]), float(wrect_arr[3]))
			var parts := PackedStringArray()
			for u in unlocked:
				parts.append("%s（%s）" % [str(u.get("short", u.get("name", ""))), str(u.get("place_name", ""))])
			_labels.append([wrect, "衣柜旅途小配饰（%d/4）：%s" % [unlocked.size(), "、".join(parts)]])

	# 4d) Festival lanterns, winter snowman, window paper-cuts & festive food glows + hover labels
	var fest := Almanac.festival()
	var fname := str(fest.get("name", ""))
	var fkind := str(fest.get("kind", ""))
	if are_fest_lanterns_on():
		var has_glow := ResourceLoader.exists("res://assets/generated/glow_warm.png")
		for lp in PORCH_LANTERNS:
			if has_glow:
				_add_glow(lp + Vector2(0, 3.0), 26.0, Color(1.0, 0.56, 0.34, 0.72))
			var prefix := (fname + " · ") if fname != "" else ""
			_labels.append([Rect2(lp - Vector2(6, 4), Vector2(12, 15)), prefix + "门廊节日红灯笼暖融融地亮着 · 点一下开关"])
	elif fname != "":
		for lp in PORCH_LANTERNS:
			_labels.append([Rect2(lp - Vector2(6, 4), Vector2(12, 15)), fname + " · 点一下挂起门廊红灯笼"])
	if _has_snowman():
		_labels.append([Rect2(SNOWMAN_AT - Vector2(8, 12), Vector2(16, 17)), "院子里堆的小雪人，戴着蓝灰毛线帽、围着暖橙小围巾"])
	if fkind in ["dongzhi", "newyear", "xiaonian", "chuxi", "spring_festival", "yuanxiao"]:
		for wf in WINDOW_FLOWERS:
			_labels.append([Rect2(wf - Vector2(6, 6), Vector2(12, 12)), (fname if fname != "" else "冬日") + "贴上的喜庆红窗花"])
	if fkind in ["newyear", "xiaonian", "chuxi", "spring_festival"]:
		_labels.append([Rect2(DOOR_FU_AT - Vector2(5, 5), Vector2(10, 10)), "门上倒贴的小福字，迎福进小家"])
	var ffood := _active_fest_food()
	if ffood != "" and show_snack == "":
		if ffood == "mooncake":
			var mpos := Vector2(154, 536)
			_labels.append([Rect2(mpos - Vector2(5, 5), Vector2(10, 10)), "茶几上的中秋小月饼，配桂花热茶正好"])
		else:
			var ftext := "热腾腾的桂花甜汤圆，冒着暖白水汽" if ffood == "tangyuan" else (
				"热乎乎的红枣腊八粥" if ffood == "laba" else "刚出锅的热腾腾水饺，配好了香醋小碟")
			_labels.append([Rect2(FEST_DISH_AT - Vector2(6.0, 6.0), Vector2(14.0, 11.0)), ftext])

	# 5) Coffee-table magazine
	var m: String = travel.data["magazine"]
	if m != "":
		var name: String = travel.places.get(m, {}).get("magazine_tex", "")
		var at: Array = k.get("table_at", [0, 0])
		if name != "" and ResourceLoader.exists(Travel.DIR + name):
			var s := Sprite2D.new()
			s.texture = load(Travel.DIR + name)
			s.scale = Vector2.ONE * (float(k.get("magazine_w", 20)) / s.texture.get_width())
			s.position = Vector2(at[0], at[1])
			s.rotation_degrees = -8.0
			add_child(s)
		else:
			var r := ColorRect.new()
			r.color = Color(0.85, 0.4, 0.35)
			r.size = Vector2(16, 11)
			r.position = Vector2(at[0] - 8, at[1] - 6)
			r.rotation_degrees = -8.0
			add_child(r)
	queue_redraw()


func _add_glow(pos: Vector2, diameter: float, col: Color) -> void:
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/generated/glow_warm.png")
	var gmat := CanvasItemMaterial.new()
	gmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = gmat
	glow.modulate = col
	glow.scale = Vector2.ONE * (diameter / float(glow.texture.get_width()))
	glow.position = pos
	add_child(glow)


func _gift_table_label(tgift: Dictionary) -> String:
	var to_who := str(tgift.get("to", "")).strip_edges()
	var item := str(tgift.get("item", "")).strip_edges()
	var msg := str(tgift.get("message", "")).strip_edges()
	return "给%s留的%s%s" % [to_who, item, ("：「" + msg + "」") if msg != "" else ""]


func _draw_music_note(p: Vector2, beamed: bool, alpha: float) -> void:
	var dark := Color(0.22, 0.16, 0.26, alpha * 0.75)
	var gold := Color(1.0, 0.92, 0.52, alpha)
	draw_circle(p, 1.35, dark)
	draw_circle(p, 0.95, gold)
	draw_line(p + Vector2(0.8, 0), p + Vector2(0.8, -3.6), dark, 1.2)
	draw_line(p + Vector2(0.8, 0), p + Vector2(0.8, -3.6), gold, 0.7)
	if beamed:
		var p2 := p + Vector2(2.6, 0.5)
		draw_circle(p2, 1.35, dark)
		draw_circle(p2, 0.95, gold)
		draw_line(p2 + Vector2(0.8, 0), p2 + Vector2(0.8, -3.5), dark, 1.2)
		draw_line(p2 + Vector2(0.8, 0), p2 + Vector2(0.8, -3.5), gold, 0.7)
		draw_line(p + Vector2(0.6, -3.5), p2 + Vector2(1.0, -3.4), gold, 0.9)
	else:
		draw_line(p + Vector2(0.8, -3.6), p + Vector2(2.3, -2.3), gold, 0.85)


func _make_tiedye_fallback(at: Vector2, wsize: float) -> Sprite2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			if y < 3:
				img.set_pixel(x, y, Color(0.68, 0.50, 0.32))
			elif x >= 2 and x < 30 and y >= 3 and y < 30:
				var d := Vector2(x - 15.5, y - 16.5).length()
				var ring := absf(d - 7.5) < 1.8 or absf(d - 2.0) < 1.6
				img.set_pixel(x, y, Color(0.96, 0.97, 0.99) if ring else Color(0.16, 0.32, 0.62))
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = true
	s.scale = Vector2.ONE * (wsize / 32.0)
	s.position = at
	add_child(s)
	return s


func _tag(at: Vector2, degrees: float) -> void:
	var tag := Node2D.new()
	tag.position = at
	tag.rotation_degrees = degrees
	var r := ColorRect.new()
	r.color = TAG
	r.size = Vector2(7, 3)
	r.position = Vector2(-3.5, -1.5)
	tag.add_child(r)
	var ink := ColorRect.new()
	ink.color = TAG_INK
	ink.size = Vector2(5, 1)
	ink.position = Vector2(-2.5, -0.5)
	tag.add_child(ink)
	add_child(tag)


func _gift_tag(at: Vector2, degrees: float) -> void:
	var tag := Node2D.new()
	tag.position = at
	tag.rotation_degrees = degrees
	var r := ColorRect.new()
	r.color = GIFT_TAG
	r.size = Vector2(8, 3.4)
	r.position = Vector2(-4.0, -1.7)
	tag.add_child(r)
	var ink := ColorRect.new()
	ink.color = GIFT_INK
	ink.size = Vector2(5.6, 1.1)
	ink.position = Vector2(-2.8, -0.55)
	tag.add_child(ink)
	add_child(tag)


func _note(at: Vector2) -> void:
	var n := Node2D.new()
	n.position = at
	n.rotation_degrees = 12.0
	var shade := ColorRect.new()
	shade.color = Color(0.2, 0.15, 0.1, 0.25)
	shade.size = Vector2(5.5, 4)
	shade.position = Vector2(-2.25, -1.5)
	n.add_child(shade)
	var paper := ColorRect.new()
	paper.color = Color(0.99, 0.97, 0.9)
	paper.size = Vector2(5.5, 4)
	paper.position = Vector2(-2.75, -2)
	n.add_child(paper)
	for y in [-0.75, 0.75]:
		var line := ColorRect.new()
		line.color = Color(0.35, 0.45, 0.7, 0.7)
		line.size = Vector2(3.5 if y < 0.0 else 2.5, 0.6)
		line.position = Vector2(-1.75, y - 0.3)
		n.add_child(line)
	add_child(n)


func _thumb(name: String) -> Texture2D:
	if name == "" or not ResourceLoader.exists(Travel.DIR + name):
		return null
	if not _cards.has(name):
		var img := (load(Travel.DIR + name) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(96, 64, Image.INTERPOLATE_LANCZOS)
		var framed := Image.create(104, 72, false, Image.FORMAT_RGBA8)
		framed.fill(Color(0.98, 0.96, 0.9))
		framed.blit_rect(img, Rect2i(0, 0, 96, 64), Vector2i(4, 4))
		_cards[name] = ImageTexture.create_from_image(framed)
	return _cards[name]
