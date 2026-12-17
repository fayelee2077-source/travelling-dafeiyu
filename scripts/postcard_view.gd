class_name PostcardView
extends Control
## A postcard drawn by the program around a picture: front = the picture, subtle seasonal weather (snow / rain /
## autumn leaves / Mohe aurora), the place, a stamp of our own (not a real one) and a postmark with the date;
## back = her own words (only if she wrote some), a printed seasonal scenic footer, and who it is addressed to.
## Short park strolls render as a clean sketch-note card without postal stamps. Click to turn over.

signal flipped

var picture: Texture2D
var place := {}                      # {name, en, short}
var trip := {}                       # {postcard_at, left, back, message, to?, short_trip?, weather?, find?}
var scenic := ""
var back := false
var _anim_t := 0.0

const PAPER := Color(0.98, 0.96, 0.9)
const INK := Color(0.25, 0.3, 0.45)
const MARK := Color(0.35, 0.45, 0.62, 0.75)
const WEATHER_BADGE := {
	"snow": "落雪",
	"rain": "细雨",
	"leaves": "秋叶",
	"aurora": "极光",
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_trip(p: Dictionary, t: Dictionary, tex: Texture2D, scenic_line := "") -> void:
	place = p
	trip = t
	picture = tex
	scenic = scenic_line
	back = false
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or back:
		return
	var w := str(trip.get("weather", ""))
	if w in ["snow", "rain", "leaves", "aurora"]:
		_anim_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		back = not back
		queue_redraw()
		flipped.emit()
		accept_event()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.25))
	draw_rect(r, PAPER)
	var is_stroll := bool(trip.get("short_trip", false))
	var stamp := Rect2(size.x - 104, 18, 78, 96)
	if not back:
		var inner := r.grow(-14)
		if picture:
			draw_texture_rect(picture, inner, false)
		var w := str(trip.get("weather", ""))
		if w != "" and w != "clear":
			_draw_weather(inner, w)
		var name: String = place.get("name", "")
		var comp_front := str(trip.get("companion", "")).strip_edges()
		var sub := "散步小记 · " + Travel.day_text(float(trip.get("back", trip.get("left", 0)))) if is_stroll else str(place.get("en", ""))
		if not is_stroll and WEATHER_BADGE.has(w):
			sub += ("  ·  " if sub != "" else "") + str(WEATHER_BADGE[w])
		if comp_front != "":
			sub += ("  ·  " if sub != "" else "") + "与" + comp_front + "同行"
		var name_w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 30.0
		var sub_w := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 30.0
		var strip := Rect2(inner.position.x, inner.end.y - 66, maxf(180.0, maxf(name_w, sub_w)), 54)
		draw_rect(strip, Color(PAPER, 0.84))
		draw_string(font, strip.position + Vector2(14, 32), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		draw_string(font, strip.position + Vector2(15, 48), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		if is_stroll:
			var find_item := str(trip.get("find", ""))
			if find_item != "":
				var badge_txt := "捡回：" + find_item
				var bw := 26.0 + 16.0 * badge_txt.length()
				var brect := Rect2(inner.end.x - bw - 10.0, inner.position.y + 10.0, bw, 32.0)
				draw_rect(brect, Color(PAPER, 0.88))
				draw_string(font, brect.position + Vector2(12, 22), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		else:
			_stamp(stamp, font)
			_postmark(stamp.position + Vector2(-22, 70), font)
		return

	# back: her words on the left, printed seasonal scenic note below, recipient / sender / stamp on the right
	var mid := size.x * 0.58
	draw_line(Vector2(mid, 30), Vector2(mid, size.y - 30), Color(INK, 0.35), 2.0)
	var words: String = str(trip.get("message", ""))
	var brk := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var max_h := size.y - (168.0 if scenic != "" else 130.0)
	if words != "":
		var fs := 24
		while fs > 14 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, mid - 64, fs, -1, brk).y > max_h:
			fs -= 2
		draw_multiline_string(font, Vector2(34, 42 + fs), words, HORIZONTAL_ALIGNMENT_LEFT, mid - 64, fs, -1, INK, brk)
	else:
		var fallback_line := "（去附近公园散步透了透气，沿着小路慢慢走了一圈）" if is_stroll else "（她没有写字，只寄来了风景）"
		draw_multiline_string(font, Vector2(34, 68), fallback_line, HORIZONTAL_ALIGNMENT_LEFT, mid - 64, 16, -1,
			Color(INK, 0.55), brk)
	if scenic != "":
		draw_line(Vector2(34, size.y - 98), Vector2(mid - 26, size.y - 98), Color(INK, 0.18), 1.0)
		draw_multiline_string(font, Vector2(34, size.y - 78), "风物小注：" + scenic, HORIZONTAL_ALIGNMENT_LEFT,
			mid - 52, 12, 2, Color(0.42, 0.36, 0.32, 0.75), brk)
	var date_val := float(trip.get("back" if is_stroll else "postcard_at", trip.get("left", 0)))
	draw_string(font, Vector2(34, size.y - 26), Travel.day_text(date_val) + " · " + str(place.get("short", "")),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, 0.8))
	for i in 3:
		var y := 200.0 + i * 52.0
		draw_line(Vector2(mid + 24, y), Vector2(size.x - 30, y), Color(INK, 0.3), 1.5)
	var comp := str(trip.get("companion", "")).strip_edges()
	var sig := ("大肥鱼 & " + comp) if comp != "" else "大肥鱼"
	if is_stroll:
		var find_str := str(trip.get("find", "一片落叶"))
		draw_string(font, Vector2(mid + 28, 86), "散步小记", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(INK, 0.85))
		draw_string(font, Vector2(mid + 28, 192), "去处：" + str(place.get("name", "附近公园")), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
		draw_string(font, Vector2(mid + 28, 244), "拾回：" + find_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
		draw_string(font, Vector2(mid + 28, 296), sig, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
	else:
		var to_who := str(trip.get("to", "")).strip_edges()
		draw_string(font, Vector2(mid + 28, 192), "寄给：" + (to_who if to_who != "" else "家里的你"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		draw_string(font, Vector2(mid + 28, 244), "寄自：" + str(place.get("short", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		draw_string(font, Vector2(mid + 28, 296), sig, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		var rep = trip.get("reply")
		if rep is Dictionary and str(rep.get("text", "")).strip_edges() != "":
			var rline := "%s回：%s" % [str(rep.get("from", "家人")), str(rep["text"]).strip_edges().left(16)]
			draw_string(font, Vector2(mid + 28, 332), rline, HORIZONTAL_ALIGNMENT_LEFT, size.x - mid - 38, 13, Color(0.58, 0.34, 0.22, 0.9))
		_stamp(stamp, font)
		_postmark(stamp.position + Vector2(-22, 70), font)


func _draw_weather(inner: Rect2, w: String) -> void:
	match w:
		"aurora":
			for band in 2:
				var pts := PackedVector2Array()
				var steps := 24
				for s in range(steps + 1):
					var u := float(s) / float(steps)
					var px := inner.position.x + 8.0 + u * (inner.size.x - 16.0)
					var py := inner.position.y + 34.0 + band * 24.0 \
						+ sin(u * 5.2 + _anim_t * 0.9 + band * 1.4) * 14.0 \
						+ cos(u * 9.0 - _anim_t * 0.6) * 5.0
					pts.append(Vector2(px, py))
				var col := Color(0.32, 0.96, 0.72, 0.24) if band == 0 else Color(0.68, 0.46, 1.0, 0.20)
				draw_polyline(pts, col, 18.0, true)
				draw_polyline(pts, Color(col.r, col.g, col.b, col.a * 1.35), 7.0, true)
			for i in 14:
				var sx := inner.position.x + fposmod(i * 79.3 + 22.0, inner.size.x - 24.0) + 12.0
				var sy := inner.position.y + fposmod(i * 41.7 + 14.0, inner.size.y * 0.42) + 10.0
				var tw := 0.35 + 0.55 * (0.5 + 0.5 * sin(_anim_t * 2.4 + i * 1.7))
				draw_circle(Vector2(sx, sy), 1.6, Color(0.92, 1.0, 0.96, tw))
		"snow":
			for i in 28:
				var sp := 18.0 + float(i % 5) * 5.5
				var u := fposmod(float(i) * 43.7 + sin(_anim_t * 0.9 + i) * 11.0, inner.size.x - 16.0)
				var v := fposmod(float(i) * 61.3 + _anim_t * sp, inner.size.y - 16.0)
				var p := inner.position + Vector2(8.0 + u, 8.0 + v)
				var rad := 2.1 + float(i % 3) * 0.85
				draw_circle(p + Vector2(1.0, 1.0), rad, Color(0.45, 0.55, 0.72, 0.28))
				draw_circle(p, rad, Color(1.0, 1.0, 1.0, 0.82))
		"rain":
			for i in 30:
				var sp := 145.0 + float(i % 4) * 28.0
				var v := fposmod(float(i) * 53.0 + _anim_t * sp, inner.size.y - 20.0)
				var u := fposmod(float(i) * 39.0 - v * 0.22, inner.size.x - 24.0)
				var p := inner.position + Vector2(12.0 + u, 10.0 + v)
				draw_line(p, p + Vector2(-4.0, 15.0), Color(0.84, 0.93, 1.0, 0.52), 1.4, true)
		"leaves":
			for i in 12:
				var sp := 22.0 + float(i % 4) * 6.0
				var v := fposmod(float(i) * 57.0 + _anim_t * sp, inner.size.y - 24.0)
				var u := fposmod(float(i) * 71.0 + _anim_t * 14.0 + sin(_anim_t * 1.6 + i) * 14.0, inner.size.x - 24.0)
				var p := inner.position + Vector2(12.0 + u, 12.0 + v)
				var ang := _anim_t * 1.5 + float(i) * 0.9
				var dir := Vector2(cos(ang), sin(ang)) * 4.2
				var perp := Vector2(-dir.y, dir.x) * 0.58
				var col := Color(0.96, 0.76, 0.22, 0.82) if i % 2 == 0 else Color(0.92, 0.54, 0.20, 0.78)
				draw_polygon(PackedVector2Array([p - dir, p + perp, p + dir, p - perp]),
					PackedColorArray([col, col, col, col]))


func _stamp(s: Rect2, font: Font) -> void:
	draw_rect(s, Color.WHITE)
	var step := 8.0
	var x := s.position.x
	while x <= s.end.x:
		draw_circle(Vector2(x, s.position.y), 2.6, PAPER)
		draw_circle(Vector2(x, s.end.y), 2.6, PAPER)
		x += step
	var y := s.position.y
	while y <= s.end.y:
		draw_circle(Vector2(s.position.x, y), 2.6, PAPER)
		draw_circle(Vector2(s.end.x, y), 2.6, PAPER)
		y += step
	var inner := s.grow(-7)
	inner.size.y -= 16
	if picture:
		var ts := picture.get_size()
		var src := Rect2(ts.x * 0.55, ts.y * 0.15, ts.x * 0.3, ts.y * 0.45)
		draw_texture_rect_region(picture, inner, src)
	draw_string(font, Vector2(inner.position.x, s.end.y - 7), "大肥鱼邮政", HORIZONTAL_ALIGNMENT_LEFT, inner.size.x, 11, INK)
	draw_string(font, inner.position + Vector2(3, 14), "一份想念", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _postmark(c: Vector2, font: Font) -> void:
	draw_arc(c, 34, 0, TAU, 48, MARK, 2.0)
	draw_arc(c, 27, 0, TAU, 48, MARK, 1.0)
	draw_string(font, c + Vector2(-26, -8), str(place.get("short", "")), HORIZONTAL_ALIGNMENT_CENTER, 52, 13, MARK)
	draw_string(font, c + Vector2(-26, 12), Travel.day_text(float(trip.get("postcard_at", 0))), HORIZONTAL_ALIGNMENT_CENTER, 52, 12, MARK)
	for i in 3:
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(c + Vector2(-44 - k * 9, -12 + i * 12 + sin(k * 1.3) * 3))
		draw_polyline(pts, MARK, 1.5)
