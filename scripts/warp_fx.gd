extends Control
## 開場曲速線：從畫面中心往外衝的光條，逐漸淡出

var life := 1.3
var _t := 0.0
var _lines: Array = []

func _ready() -> void:
	for n in 90:
		_lines.append({"a": randf() * TAU, "d": randf_range(0.0, 1.0), "sp": randf_range(1.2, 2.6), "w": randf_range(1.5, 4.0),
			"c": Color(0.6, 0.85, 1.0).lerp(Color(1, 0.9, 0.7), randf() * 0.5)})

func _process(d: float) -> void:
	_t += d
	if _t > life:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var c := Vector2(360, size.y * 0.32)
	var fade := clampf(1.0 - (_t / life - 0.55) / 0.45, 0.0, 1.0)
	var R := size.y
	for l in _lines:
		var dd: float = fmod(l.d + _t * l.sp * 0.6, 1.0)
		var r0: float = pow(dd, 2.0) * R
		var r1: float = r0 + 40.0 + dd * 260.0
		var dir := Vector2(cos(l.a), sin(l.a))
		var col: Color = l.c
		col.a = fade * clampf(dd * 3.0, 0.0, 1.0) * 0.8
		draw_line(c + dir * r0, c + dir * r1, col, l.w * (0.5 + dd), true)
