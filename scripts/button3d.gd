extends Button
## 立體按鈕：底座厚度、漸層面板、上半光澤、按下會往下壓、定時流光
## 用 Game.button() 建立；文字仍用 .text，可隨時改

var base_col := Color(0.16, 0.45, 0.85)
var edge_col := Color(0.45, 0.8, 1.0)
var text_col := Color.WHITE
var gold := false
var shine := false          # 定時流光（主要按鈕）
var thumb: Texture2D        # 左側縮圖（關卡選擇用）
var badge := ""             # 右側小字（星等）
var depth := 10.0
var _t := 0.0
var _press := 0.0           # 0 = 浮起, 1 = 壓到底

func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, empty)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	_t = randf() * 3.0

func _process(d: float) -> void:
	if not is_visible_in_tree():
		return
	_t += d
	var goal := 1.0 if (is_pressed() or button_pressed) and not disabled else 0.0
	_press = move_toward(_press, goal, d * 14.0)
	queue_redraw()

static func _rr(r: Rect2, rad: float, seg := 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var a0 := [-PI / 2, 0.0, PI / 2, PI]
	for k in 4:
		for s in seg + 1:
			var a: float = a0[k] + PI / 2 * s / seg
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * rad)
	return pts

func _grad(pts: PackedVector2Array, y0: float, y1: float, c0: Color, c1: Color) -> PackedColorArray:
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c0.lerp(c1, clampf((p.y - y0) / maxf(1.0, y1 - y0), 0.0, 1.0)))
	return cols

func _draw() -> void:
	var w := size.x
	var h := size.y
	var dis := disabled
	var hov := is_hovered() and not dis
	var top := Color(0.27, 0.3, 0.38) if dis else base_col
	if hov:
		top = top.lightened(0.12)
	var edge := Color(0.42, 0.46, 0.55) if dis else edge_col
	var off := _press * (depth - 2.0)
	var fh := h - depth
	var rad := minf(18.0, fh * 0.35)
	var face := Rect2(0, off, w, fh)
	# 地面陰影
	draw_colored_polygon(_rr(Rect2(4, depth + 4, w - 8, fh), rad), Color(0, 0, 0, 0.35 - _press * 0.15))
	# 底座（側面厚度）
	var slab := _rr(Rect2(0, depth, w, fh), rad)
	draw_polygon(slab, _grad(slab, depth, h, top.darkened(0.45), top.darkened(0.7)))
	draw_polyline(slab + PackedVector2Array([slab[0]]), edge.darkened(0.45), 3.0, true)
	# 面板漸層
	var fp := _rr(face, rad)
	draw_polygon(fp, _grad(fp, off, off + fh, top.lightened(0.22), top.darkened(0.18)))
	# 上半光澤
	var gl := _rr(Rect2(6, off + 4, w - 12, fh * 0.42), rad * 0.7)
	draw_polygon(gl, _grad(gl, off + 4, off + 4 + fh * 0.42, Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.04)))
	# 流光
	if shine and not dis:
		var cyc := fmod(_t, 3.2) / 1.0
		if cyc < 1.0:
			var x := lerpf(-80.0, w + 80.0, cyc)
			var band := PackedVector2Array([Vector2(x, off), Vector2(x + 46, off), Vector2(x + 16, off + fh), Vector2(x - 30, off + fh)])
			for poly in Geometry2D.intersect_polygons(fp, band):
				draw_colored_polygon(poly, Color(1, 1, 1, 0.35))
	# 縮圖
	var tx := 0.0
	if thumb:
		var th := fh - 16.0
		var tr := Rect2(12, off + 8, th * 1.7, th)
		var ts := thumb.get_size()
		var src := Rect2(0, ts.y * 0.35, ts.x, ts.x / 1.7)
		draw_texture_rect_region(thumb, tr, src, Color(0.35, 0.35, 0.4) if dis else Color.WHITE)
		draw_rect(tr, edge.darkened(0.2), false, 3.0)
		tx = tr.end.x
	# 外框＋亮邊
	draw_polyline(fp + PackedVector2Array([fp[0]]), edge, 3.5, true)
	# 文字（可多行）
	var font := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	var lines := text.split("\n")
	var lh := font.get_height(fs)
	var tc := Color(0.65, 0.68, 0.75) if dis else text_col
	var base_y := 0.0
	for li in lines.size():
		var ln: String = lines[li]
		var tw := font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x0 := (w - tw) / 2.0
		if alignment == HORIZONTAL_ALIGNMENT_LEFT:
			x0 = (tx + 18.0) if thumb else 28.0
		base_y = off + fh / 2.0 + font.get_ascent(fs) / 2.0 - font.get_descent(fs) / 2.0 + (li - (lines.size() - 1) / 2.0) * lh
		if gold and not dis:
			draw_string(font, Vector2(x0, base_y + 2), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.7, 0.8))
			draw_string(font, Vector2(x0, base_y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
		else:
			draw_string_outline(font, Vector2(x0, base_y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, top.darkened(0.6))
			draw_string(font, Vector2(x0, base_y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
	if badge != "":
		var bs := fs - 2
		var bw := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x
		var bp := Vector2(w - bw - 24.0, off + fh / 2.0 + font.get_ascent(bs) / 2.0 - font.get_descent(bs) / 2.0)
		draw_string_outline(font, bp, badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, 6, Color(0.25, 0.12, 0.0))
		draw_string(font, bp, badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color(1, 0.85, 0.3))

## 選取狀態（裝備欄等）：選中變金色
func set_selected(on: bool) -> void:
	gold = on
	base_col = Color(1.0, 0.74, 0.2) if on else Color(0.16, 0.45, 0.85)
	edge_col = Color(1.0, 0.93, 0.6) if on else Color(0.45, 0.8, 1.0)
	text_col = Color(0.25, 0.12, 0.0) if on else Color.WHITE
	queue_redraw()
