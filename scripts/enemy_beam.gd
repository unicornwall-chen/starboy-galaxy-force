extends Node2D
## 魔王雷射光束：先出現紅色預警線，接著發射粗光束；可跟著魔王移動、可掃射、可追蹤玩家
## 傷害判定在 stage.gd 的 _update_beams()

var stage
var follow: Node2D = null      # 跟著誰移動（通常是魔王）
var offset := Vector2.ZERO     # 相對位置
var angle := PI / 2            # 方向（PI/2 = 正下方）
var sweep := 0.0               # 發射時每秒轉動的角度
var width := 40.0
var warn := 0.8
var fire := 1.0
var track := false             # 預警期間追蹤玩家
var color := Color(1, 0.3, 0.3)
var t := 0.0
var dead := false
var firing := false
var line: Line2D
var beam: Sprite2D
const LEN := 2600.0

func _ready() -> void:
	line = Line2D.new()
	line.width = 3.0
	line.default_color = Color(1, 0.15, 0.15, 0.7)
	line.points = PackedVector2Array([Vector2.ZERO, Vector2(LEN, 0)])
	add_child(line)
	beam = Sprite2D.new()
	beam.texture = Game.tex("beam")
	beam.modulate = color
	beam.centered = false
	beam.rotation = -PI / 2           # beam.png 是直的漸層，轉成橫向
	beam.position = Vector2(0, width / 2.0)
	beam.scale = Vector2(width / 64.0, LEN / 64.0)
	beam.visible = false
	add_child(beam)
	_place()

func _place() -> void:
	if follow and is_instance_valid(follow):
		position = follow.position + offset
	rotation = angle

func tick(d: float) -> void:
	t += d
	if not firing:
		if track and stage.player.alive:
			angle = lerp_angle(angle, (stage.target_pos(position) - position).angle(), 6.0 * d)
		line.width = 2.0 + 4.0 * (t / warn)
		line.default_color.a = 0.35 + 0.5 * absf(sin(t * 18.0))
		if t >= warn:
			firing = true
			t = 0.0
			line.visible = false
			beam.visible = true
			Game.sfx("sfx_02_laser_lightning", -4, 0.1)
	else:
		angle += sweep * d
		var k := 1.0 + 0.15 * sin(t * 40.0)
		beam.scale.x = width * k / 64.0
		beam.position.y = width * k / 2.0
		if t >= fire:
			dead = true
	_place()

# 玩家是否在光束上
func hits(p: Vector2, r: float) -> bool:
	if not firing:
		return false
	var dir := Vector2.RIGHT.rotated(angle)
	var rel := p - position
	var along := rel.dot(dir)
	if along < 0.0:
		return false
	return absf(rel.dot(dir.orthogonal())) < width * 0.38 + r
