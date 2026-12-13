extends Node2D
## 主角機：SF-01～SF-04 四台戰機共用
## 拖曳/鍵盤移動、自動射擊、火力 1~5 級、僚機、護盾、專屬絕招、側傾

const BulletScript = preload("res://scripts/bullet.gd")
const HITBOX := 11.0

var stage
var ship_id := "sf01"
var pilot_id := "eric"
var def: Dictionary
var ship: Sprite2D
var core: Sprite2D
var shield_spr: Sprite2D
var hex_spr: Sprite2D
var wings: Array = []
var power := 1
var hp := 5
var max_hp := 5
var ults := 2
var max_ults := 2
var ult_charge := 0.0          # 0~1，補充下一發絕招的進度
var ult_recharge_time := 45.0
var shields := 1
var invuln := 0.0
var shield_time := 0.0
var fire_cd := 0.0
var wing_cd := 0.0
var missile_cd := 0.0
var shard_cd := 0.0
var shot_n := 0
var alive := true
var t := 0.0
var bank := 0.0                # -1 左傾 ~ +1 右傾
var last_x := 360.0
var speed := 560.0
var dmg_mult := 1.0            # ERIC 被動：主砲 +10%
var wing_rate := 1.0           # ARIEL 被動：僚機射速 +15%
var ship_scale := 0.5

# 絕招狀態
var ult_active := ""
var ult_t := 0.0
var beams: Array = []
var funnels: Array = []
var funnel_lines: Line2D
var flame_fx: CPUParticles2D
var _funnel_cd := 0.0
var _barrage_left := 0
var _barrage_cd := 0.0

func setup(sid: String, pid: String) -> void:
	ship_id = sid
	pilot_id = pid
	def = Game.SHIPS[sid]
	max_hp = int(def.hp)
	hp = max_hp
	speed = float(def.speed)
	if sid == "sf03":
		shields += 1  # 重裝護甲：多一次護盾
	if pid == "eric":
		dmg_mult = 1.1
	if pid == "ariel":
		wing_rate = 1.15
		ult_recharge_time *= 0.9

func _ready() -> void:
	for side in [-1, 1]:
		var w := Sprite2D.new()
		w.texture = Game.tex(def.wing)
		if def.wing == "wingman":
			w.scale = Vector2(0.6, 0.6)
			# 原圖機鼻朝右上，轉成朝上；左側那台左右鏡像
			w.flip_h = side < 0
			w.rotation = 1.22 if side < 0 else -1.22
		else:
			w.scale = Vector2(0.75, 0.75)
			w.flip_h = side > 0
		w.visible = false
		w.set_meta("side", side)
		add_child(w)
		wings.append(w)
	ship = Sprite2D.new()
	ship.texture = Game.tex(def.tex + "_bank")  # 上下留白，給側傾透視用
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bank.gdshader")
	ship.material = mat
	ship_scale = (130.0 if ship_id == "sf03" else 120.0) / 240.0
	ship.scale = Vector2(ship_scale, ship_scale)
	ship.flip_v = def.flip  # SF-01 原圖機鼻朝下，翻成朝上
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
	if ship_id == "sf04":
		shield_spr.modulate = Color(1.0, 0.7, 1.0)
	add_child(shield_spr)
	hex_spr = Sprite2D.new()
	hex_spr.texture = Game.tex("hex_shield")
	hex_spr.scale = Vector2(0.85, 0.85)
	hex_spr.visible = false
	add_child(hex_spr)

func tick(d: float) -> void:
	if not alive:
		return
	t += d
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): mv.x -= 1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): mv.x += 1
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): mv.y -= 1
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): mv.y += 1
	position += mv.normalized() * speed * d
	clamp_pos()
	# 側傾：依實際水平速度（拖曳或鍵盤都算）讓機身沿縱軸翻滾，最大約 55 度
	var vx := (position.x - last_x) / maxf(d, 0.001)
	last_x = position.x
	bank = lerpf(bank, clampf(vx / 600.0, -1.0, 1.0), 7.0 * d)
	ship.material.set_shader_parameter("roll", bank * 0.95)
	ship.position.x = bank * 4.0

	if invuln > 0.0:
		invuln -= d
		ship.visible = ult_active == "overdrive" or int(invuln * 18.0) % 2 == 0
	else:
		ship.visible = true
	if shield_time > 0.0:
		shield_time -= d
		var spr := hex_spr if (ult_active == "barrage" or hex_spr.visible) else shield_spr
		spr.visible = shield_time > 0.6 or int(shield_time * 16.0) % 2 == 0
		spr.rotation += d
		if shield_time <= 0.0:
			shield_spr.visible = false
			hex_spr.visible = false

	# 絕招補充
	if ults < max_ults:
		ult_charge += d / ult_recharge_time
		if ult_charge >= 1.0:
			ult_charge = 0.0
			ults += 1
			stage.hud.refresh()

	for w in wings:
		w.visible = power >= 3
		var side: int = w.get_meta("side")
		var target := Vector2(side * 78, 30 + sin(t * 3.0 + side) * 8.0)
		w.position = w.position.lerp(target, 10.0 * d)

	fire_cd -= d
	if fire_cd <= 0.0:
		_fire()
	if power >= 3:
		wing_cd -= d
		if wing_cd <= 0.0:
			wing_cd = 0.22 / wing_rate
			_wing_fire()
	_extra_weapons(d)
	_tick_ult(d)

func clamp_pos() -> void:
	position.x = clampf(position.x, 40, 680)
	position.y = clampf(position.y, 140, Game.H - 70)

# ================= 主武器 =================
func _shot(tex: String, off: Vector2, ang_deg: float, spd: float, dmg: float, sc := 1.0, rad := 12.0) -> Object:
	var b = BulletScript.new()
	b.texture = Game.tex(tex)
	b.position = position + off
	b.vel = Vector2.UP.rotated(deg_to_rad(ang_deg)) * spd
	b.rotation = deg_to_rad(ang_deg)
	b.radius = rad
	b.dmg = dmg * dmg_mult
	b.scale = Vector2(sc, sc)
	b.stage = stage
	stage.add_pbullet(b)
	return b

func _fire() -> void:
	shot_n += 1
	match ship_id:
		"sf01":
			fire_cd = 0.11
			var pat: Array = [[[0, 0]], [[-12, 0], [12, 0]], [[0, 0], [-14, -7], [14, 7]],
				[[-10, 0], [10, 0], [-18, -9], [18, 9]],
				[[0, 0], [-10, -6], [10, 6], [-18, -12], [18, 12], [-24, -18], [24, 18]]][power - 1]
			for p in pat:
				_shot("bullet_player", Vector2(p[0], -48), p[1], 1150.0, 1.2 if power == 1 else 1.0, 1.15 if power == 1 else 1.0)
			Game.sfx("sfx_01_laser_plasma", -20.0, 0.1)
		"sf02":
			fire_cd = 0.07
			var xs: Array = [[-8, 8], [-14, 0, 14], [-20, -7, 7, 20], [-20, -7, 7, 20], [-26, -15, -5, 5, 15, 26]][power - 1]
			for x in xs:
				var b = _shot("bullet_laser", Vector2(x, -52), 0, 1700.0, 0.5, 1.0, 10.0)
				b.pierce = true
			if power >= 4:
				for s in [-1, 1]:
					var b2 = _shot("bullet_laser", Vector2(s * 30, -40), s * 5, 1700.0, 0.5, 1.0, 10.0)
					b2.pierce = true
			Game.sfx("sfx_02_laser_lightning", -22.0, 0.12)
		"sf03":
			fire_cd = 0.16
			var n: int = [3, 5, 5, 7, 9][power - 1]
			var spread: float = [10.0, 20.0, 22.0, 30.0, 36.0][power - 1]
			for k in n:
				var ang: float = -spread + 2.0 * spread * k / maxf(1, n - 1)
				_shot("bullet_green", Vector2(0, -44), ang, 950.0, 1.3, 0.9, 14.0)
			Game.sfx("sfx_01_laser_plasma", -20.0, 0.14)
		"sf04":
			fire_cd = 0.10
			var xs4: Array = [[-6, 6], [-12, 0, 12], [-12, 0, 12], [-18, -6, 6, 18], [-22, -11, 0, 11, 22]][power - 1]
			for x in xs4:
				_shot("bullet_prism", Vector2(x, -50), x * 0.15, 1300.0, 1.0, 1.0, 11.0)
			Game.sfx("sfx_02_laser_lightning", -22.0, 0.12)

func _wing_fire() -> void:
	for w in wings:
		var tex := "bullet_prism" if ship_id == "sf04" else ("bullet_laser" if ship_id == "sf02" else "bullet_player")
		var b = _shot(tex, w.position + Vector2(0, -24), 0, 1150.0, 0.8, 0.8)
		b.dmg = 0.8  # 僚機不吃主砲加成
		if ship_id == "sf02":
			b.pierce = true

func _missile(off: Vector2, ang_deg: float, dmg: float) -> void:
	var b = BulletScript.new()
	b.texture = Game.tex("missile")
	b.position = position + off
	b.speed = 620.0
	b.vel = Vector2.UP.rotated(deg_to_rad(ang_deg)) * b.speed
	b.homing = true
	b.turn = 5.0
	b.radius = 14.0
	b.dmg = dmg
	b.stage = stage
	b.life = 3.5
	stage.add_pbullet(b)

func _shard(off: Vector2, ang_deg: float) -> void:
	var b = BulletScript.new()
	b.texture = Game.tex("star_shard")
	b.position = position + off
	b.speed = 760.0
	b.vel = Vector2.UP.rotated(deg_to_rad(ang_deg)) * b.speed
	b.homing = true
	b.turn = 9.0
	b.radius = 14.0
	b.dmg = 0.9
	b.stage = stage
	b.life = 2.5
	stage.add_pbullet(b)

func _extra_weapons(d: float) -> void:
	missile_cd -= d
	shard_cd -= d
	match ship_id:
		"sf01":
			if power >= 4 and missile_cd <= 0.0:
				missile_cd = 0.55
				_missile(Vector2(-26, -10), -30, 1.5)
				_missile(Vector2(26, -10), 30, 1.5)
				Game.sfx("sfx_03_missile_launch", -20, 0.3)
		"sf03":
			if missile_cd <= 0.0:
				missile_cd = 0.8 - power * 0.06
				var pairs := 1 + power / 2
				for k in pairs:
					_missile(Vector2(-34, 0), -40 - k * 12, 1.6)
					_missile(Vector2(34, 0), 40 + k * 12, 1.6)
				Game.sfx("sfx_03_missile_launch", -18, 0.3)
		"sf04":
			if power >= 3 and shard_cd <= 0.0:
				shard_cd = 0.35
				var n := 2 if power < 5 else 3
				for k in n:
					_shard(Vector2(0, -20), -50 + 100.0 * k / maxf(1, n - 1))

# ================= 絕招 =================
func can_ult() -> bool:
	return alive and ults > 0 and ult_active == ""

func use_ult() -> bool:
	if not can_ult():
		return false
	ults -= 1
	match ship_id:
		"sf01":
			stage.ult_nova(position)
		"sf02":
			ult_active = "overdrive"
			ult_t = 4.0
			invuln = maxf(invuln, 4.2)
			_start_overdrive()
			Game.sfx("sfx_04_mega_bomb", -2)
		"sf03":
			ult_active = "barrage"
			ult_t = 4.0
			shield_time = maxf(shield_time, 4.0)
			hex_spr.visible = true
			_barrage_left = 24
			_barrage_cd = 0.0
			Game.sfx("sfx_05_shield_activate", -2)
		"sf04":
			ult_active = "constellation"
			ult_t = 5.0
			_start_constellation()
			Game.sfx("sfx_15_ui_upgrade", -2)
	return true

func _tick_ult(d: float) -> void:
	if ult_active == "":
		return
	ult_t -= d
	match ult_active:
		"overdrive":
			for i in beams.size():
				var bm: Sprite2D = beams[i]
				bm.scale.x = 0.85 + 0.15 * sin(t * 40.0 + i)
				bm.modulate.a = 0.85 + 0.15 * sin(t * 30.0)
				bm.position.y = (-40.0 - position.y) / 2.0
				bm.scale.y = maxf(1.0, position.y - 40.0) / 64.0
			for s in [-1, 1]:
				stage.beam_damage(position.x + s * 36.0, 30.0, position.y - 40.0, d)
		"barrage":
			_barrage_cd -= d
			while _barrage_left > 0 and _barrage_cd <= 0.0:
				_barrage_cd += 0.05
				var s := 1 if _barrage_left % 2 == 0 else -1
				_missile(Vector2(s * 34, 0), s * randf_range(20, 80), 4.0 + stage.L)
				_barrage_left -= 1
				Game.sfx("sfx_03_missile_launch", -14, 0.08)
		"constellation":
			var n := funnels.size()
			var pts := PackedVector2Array()
			for i in n:
				var f: Sprite2D = funnels[i]
				var a := t * 1.6 + i * TAU / n
				f.position = f.position.lerp(Vector2(cos(a), sin(a)) * 130.0, 8.0 * d)
				f.rotation = a + PI / 2
			# 星陣連線（六芒星）
			for i in [0, 2, 4, 0, 1, 3, 5, 1]:
				pts.append(funnels[i].position)
			funnel_lines.points = pts
			funnel_lines.default_color = Color.from_hsv(fmod(t * 0.5, 1.0), 0.5, 1.0, 0.8)
			_funnel_cd -= d
			if _funnel_cd <= 0.0:
				_funnel_cd = 0.2
				for f in funnels:
					var b = BulletScript.new()
					b.texture = Game.tex("bullet_prism")
					b.position = position + f.position
					b.speed = 1100.0
					b.vel = f.position.normalized() * b.speed
					b.homing = true
					b.turn = 14.0
					b.radius = 12.0
					b.dmg = 1.3
					b.stage = stage
					b.life = 1.6
					stage.add_pbullet(b)
			stage.convert_bullets(position, 230.0)
	if ult_t <= 0.0:
		_end_ult()

func _start_overdrive() -> void:
	for s in [-1, 1]:
		var bm := Sprite2D.new()
		bm.texture = Game.tex("beam")
		bm.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		bm.modulate = Color(1, 0.6, 0.25)
		bm.position = Vector2(s * 36, -400)
		bm.show_behind_parent = false
		add_child(bm)
		move_child(bm, 0)
		beams.append(bm)
	flame_fx = CPUParticles2D.new()
	flame_fx.texture = Game.tex("spark")
	flame_fx.amount = 60
	flame_fx.lifetime = 0.7
	flame_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	flame_fx.emission_sphere_radius = 40.0
	flame_fx.direction = Vector2(0, 1)
	flame_fx.spread = 70.0
	flame_fx.gravity = Vector2.ZERO
	flame_fx.initial_velocity_min = 120.0
	flame_fx.initial_velocity_max = 320.0
	flame_fx.scale_amount_min = 0.25
	flame_fx.scale_amount_max = 0.6
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.9, 0.4, 1))
	g.set_color(1, Color(1, 0.2, 0.0, 0))
	flame_fx.color_ramp = g
	flame_fx.show_behind_parent = false
	add_child(flame_fx)
	move_child(flame_fx, 0)

func _start_constellation() -> void:
	funnel_lines = Line2D.new()
	funnel_lines.width = 4.0
	funnel_lines.show_behind_parent = false
	add_child(funnel_lines)
	move_child(funnel_lines, 0)
	for i in 6:
		var f := Sprite2D.new()
		f.texture = Game.tex("prism_drone")
		f.scale = Vector2(0.8, 0.8)
		add_child(f)
		funnels.append(f)

func _end_ult() -> void:
	for bm in beams:
		bm.queue_free()
	beams.clear()
	if flame_fx:
		flame_fx.queue_free()
		flame_fx = null
	for f in funnels:
		f.queue_free()
	funnels.clear()
	if funnel_lines:
		funnel_lines.queue_free()
		funnel_lines = null
	ult_active = ""
	stage.hud.refresh()

# ================= 其他 =================
func is_protected() -> bool:
	return invuln > 0.0 or shield_time > 0.0 or not alive

func use_shield() -> bool:
	if shields <= 0 or shield_time > 0.0 or not alive:
		return false
	shields -= 1
	shield_time = 5.0
	hex_spr.visible = false
	Game.sfx("sfx_05_shield_activate", -4)
	return true
