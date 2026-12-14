extends Sprite2D
## 投影：跟著來源圖（戰機、敵機、魔王零件），畫在背景上方、所有飛行物下方，往右下偏移

var src: Sprite2D
var h := 30.0          # 離地高度：越高影子離越遠、越淡

func _ready() -> void:
	modulate = Color(0, 0, 0, clampf(0.5 - h * 0.004, 0.25, 0.45))

func _process(_d: float) -> void:
	if not is_instance_valid(src):
		queue_free()
		return
	visible = src.is_inside_tree() and src.is_visible_in_tree() and src.texture != null
	if not visible:
		return
	texture = src.texture
	flip_h = src.flip_h
	flip_v = src.flip_v
	centered = src.centered
	offset = src.offset
	global_transform = src.global_transform
	global_position += Vector2(0.55, 1.0) * h
