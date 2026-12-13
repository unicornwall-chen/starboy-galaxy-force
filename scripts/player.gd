extends Node2D
## 主角機 SF-01：拖曳/鍵盤移動、自動射擊、火力 1~5 級、僚機、護盾

const BulletScript = preload("res://scripts/bullet.gd")
const SPEED := 560.0
const HITBOX := 11.0

var stage
var ship: Sprite2D
var core: Sprite2D
var shield_spr: Sprite2D
var wings: Array = []
var power := 1
var hp := 5
var max_hp := 5
var bombs := 2
var shields := 1
var invuln := 0.0
var shield_time := 0.0
var fire_cd := 0.0
var shot_n := 0
var alive := true
var t := 0.0
var bank := 0.0          # -1 左傾 ~ +1 右傾
var last_x := 360.0
const SHIP_SCALE := 0.56

func _ready() -> void:
	for side in [-1, 1]:
		var w := Sprite2D.new()
		w.texture = Game.tex("wingman")
		w.scale = Vector2(0.6, 0.6)
		# 原圖機鼻朝右上，轉成朝上；左側那台左右鏡像
		w.flip_h = side < 0
		w.rotation = 1.22 if side < 0 else -1.22
		w.visible = false
		w.set_meta("side", side)
		add_child(w)
		wings.append(w)
	ship = Sprite2D.new()
	ship.texture = Game.tex("player_bank")  # 上下留白，給側傾透視用
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bank.gdshader")
	ship.material = mat
	ship.scale = Vector2(SHIP_SCALE, SHIP_SCALE)
	ship.flip_v = true  # 原圖機鼻朝下，翻成朝上
	add_child(ship)
	core = Sprite2D.new()
	core.texture = Game.tex("dot")
	core.scale = Vector2(1.6, 1.6)
	core.modulate = Color(1, 0.3, 0.6, 0.9)
	core.position = Vector2(0, 4)
	add_child(core)
	shield_spr = Sprite2D.new()
	shield_spr.texture = Game.tex("shield_bubble")
	shield_spr.scale = Vector2(0.75, 0.75)
	shield_spr.visible = false
	add_child(shield_spr)

func tick(d: float) -> void:
	if not alive:
		return
	t += d
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): mv.x -= 1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): mv.x += 1
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): mv.y -= 1
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): mv.y += 1
	position += mv.normalized() * SPEED * d
	clamp_pos()
	# 側傾：依實際水平速度（拖曳或鍵盤都算）讓機身壓扁＋斜切＋微旋轉
	var vx := (position.x - last_x) / maxf(d, 0.001)
	last_x = position.x
	bank = lerpf(bank, clampf(vx / 600.0, -1.0, 1.0), 7.0 * d)
	# 側傾：依實際水平速度（拖曳或鍵盤都算）讓機身沿縱軸翻滾，最大約 55 度
	ship.material.set_shader_parameter("roll", bank * 0.95)
	ship.position.x = bank * 4.0

	if invuln > 0.0:
		invuln -= d
		ship.visible = int(invuln * 18.0) % 2 == 0
	else:
		ship.visible = true
	if shield_time > 0.0:
		shield_time -= d
		shield_spr.visible = shield_time > 0.6 or int(shield_time * 16.0) % 2 == 0
		shield_spr.rotation += d
		if shield_time <= 0.0:
			shield_spr.visible = false

	for w in wings:
		w.visible = power >= 3
		var side: int = w.get_meta("side")
		var target := Vector2(side * 78, 30 + sin(t * 3.0 + side) * 8.0)
		w.position = w.position.lerp(target, 10.0 * d)

	fire_cd -= d
	if fire_cd <= 0.0:
		fire_cd = 0.11
		_fire()

func clamp_pos() -> void:
	position.x = clampf(position.x, 40, 680)
	position.y = clampf(position.y, 140, Game.H - 70)

func _shot(off: Vector2, ang_deg: float, dmg := 1.0, sc := 1.0) -> void:
	var b = BulletScript.new()
	b.texture = Game.tex("bullet_player")
	b.position = position + off
	b.vel = Vector2.UP.rotated(deg_to_rad(ang_deg)) * 1150.0
	b.rotation = deg_to_rad(ang_deg)
	b.radius = 12.0
	b.dmg = dmg
	b.scale = Vector2(sc, sc)
	stage.add_pbullet(b)

func _fire() -> void:
	shot_n += 1
	match power:
		1:
			_shot(Vector2(0, -50), 0, 1.2, 1.2)
		2:
			_shot(Vector2(-12, -46), 0)
			_shot(Vector2(12, -46), 0)
		3:
			_shot(Vector2(0, -50), 0, 1.2, 1.2)
			_shot(Vector2(-14, -40), -7)
			_shot(Vector2(14, -40), 7)
		4:
			_shot(Vector2(-10, -50), 0)
			_shot(Vector2(10, -50), 0)
			_shot(Vector2(-18, -40), -9)
			_shot(Vector2(18, -40), 9)
		_:
			_shot(Vector2(-10, -50), 0, 1.2, 1.2)
			_shot(Vector2(10, -50), 0, 1.2, 1.2)
			_shot(Vector2(-18, -42), -8)
			_shot(Vector2(18, -42), 8)
			_shot(Vector2(-22, -34), -16)
			_shot(Vector2(22, -34), 16)
	if power >= 3 and shot_n % 2 == 0:
		for w in wings:
			_shot(w.position + Vector2(0, -24), 0, 0.8, 0.8)
	Game.sfx("sfx_01_laser_plasma", -20.0, 0.1)

func is_protected() -> bool:
	return invuln > 0.0 or shield_time > 0.0 or not alive

func use_shield() -> bool:
	if shields <= 0 or shield_time > 0.0 or not alive:
		return false
	shields -= 1
	shield_time = 4.0
	Game.sfx("sfx_05_shield_activate", -4)
	return true
