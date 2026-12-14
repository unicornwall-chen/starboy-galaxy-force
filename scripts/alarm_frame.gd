extends Control
## 魔王警告的紅框：虛線沿著畫面邊緣繞圈跑，四道亮光像跑馬燈一樣追著繞

var t := 0.0
var strength := 0.0          # 0～1，淡入淡出
var target := 0.0
const INSET := 7.0
const DASH := 34.0
const GAP := 20.0
const SPEED := 420.0         # 每秒繞行的像素
const COMETS := 4
const TAIL := 380.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func set_on(on: bool) -> void:
	target = 1.0 if on else 0.0

func _process(d: float) -> void:
	t += d
	strength = move_toward(strength, target, d * (3.0 if target > strength else 1.5))
	visible = strength > 0.001
	if visible:
		queue_redraw()

func _perim() -> float:
	return 2.0 * (size.x + size.y - 4.0 * INSET)

# 周長上的位置 → 畫面座標（順時針，從左上角開始）
func _pt(p: float) -> Vector2:
	var w := size.x - 2.0 * INSET
	var h := size.y - 2.0 * INSET
	p = fposmod(p, 2.0 * (w + h))
	if p < w:
		return Vector2(INSET + p, INSET)
	p -= w
	if p < h:
		return Vector2(INSET + w, INSET + p)
	p -= h
	if p < w:
		return Vector2(INSET + w - p, INSET + h)
	p -= w
	return Vector2(INSET, INSET + h - p)

func _seg(a: float, b: float, col: Color, width: float) -> void:
	# 把一段周長畫成折線（跨過轉角也正確）
	var pts := PackedVector2Array()
	var step := 12.0
	var p := a
	while p < b:
		pts.append(_pt(p))
		p += step
	pts.append(_pt(b))
	if pts.size() >= 2:
		draw_polyline(pts, col, width, true)

func _draw() -> void:
	var L := _perim()
	var pulse := 0.65 + 0.35 * sin(t * 9.0)
	var a := strength
	# 底層：一圈暗紅光暈
	draw_rect(Rect2(Vector2(INSET, INSET), size - Vector2(INSET, INSET) * 2.0), Color(1, 0.05, 0.05, 0.28 * a * pulse), false, 14.0)
	# 行進中的虛線（順時針繞圈）
	var off := fposmod(t * SPEED, DASH + GAP)
	var p := -DASH + off
	while p < L:
		_seg(maxf(p, 0.0), minf(p + DASH, L), Color(1, 0.15, 0.1, 0.9 * a), 8.0)
		p += DASH + GAP
	# 四道追逐的亮光（帶漸淡尾巴）
	for k in COMETS:
		var head := fposmod(t * SPEED * 1.6 + k * L / COMETS, L)
		var n := 14
		for i in n:
			var f := float(i) / n
			var s0 := head - TAIL * (1.0 - f)
			var s1 := head - TAIL * (1.0 - (f + 1.0 / n))
			var col := Color(1, 0.35 + 0.6 * f, 0.25 + 0.6 * f, a * f * f)
			_seg(s0 + L, s1 + L, col, 6.0 + 14.0 * f)
		draw_circle(_pt(head), 14.0, Color(1, 0.95, 0.85, a))
		draw_circle(_pt(head), 32.0, Color(1, 0.3, 0.2, 0.4 * a))
