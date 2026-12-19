extends Node2D
## 主角機：SF-01～SF-08 八台戰機共用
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
var hit_invuln := 2.0          # 被擊中後無敵秒數（WALLACE 3 秒）
var regen_t := 0.0             # MANDY：每 40 秒補 1 格血
var absorbed := 0              # SF-07 機頭護盾吸收的子彈數
var tesla_cd := 0.0
var nose_spr: Sprite2D
var wall: Node2D
var hole: Node2D
var _storm_cd := 0.0
# ---- 連線雙打 ----
var slot := 0                  # 連線時的編號（0＝房主）
var remote := false            # true＝隊友的戰機（位置由網路帶過來）
var net_target := Vector2.ZERO
var down := false              # 被打倒、等隊友來救
var pod: Node2D
var pod_ring: Sprite2D
var pod_arc: Line2D

# 絕招狀態
var ult_active := ""
var ult_t := 0.0
var _od_fx := 0.0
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
	if pid == "wallace":
		shields += 1
		hit_invuln = 3.0

func _ready() -> void:
	for side in [-1, 1]:
		var w := Sprite2D.new()
		w.texture = Game.tex(def.wing)
		stage.add_shadow(w, 34.0)
		if def.wing == "wingman":
			w.scale = Vector2(0.6, 0.6)
			# 原圖機鼻朝右上，轉成朝上；左側那台左右鏡像
			w.flip_h = side < 0
			w.rotation = 1.22 if side < 0 else -1.22
		elif def.wing.begins_with("wing_"):
			w.scale = Vector2(0.5, 0.5)
			if ship_id == "sf06":
				w.scale = Vector2(0.55, 0.55)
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
	stage.add_shadow(ship, 44.0)
	stage.attach_light(self, Vector2(0, 58), Color(0.45, 0.75, 1.0), 0.6, 1.7)   # 引擎光照在地面上
	if ship_id == "sf07":
		# 機頭正面小護盾
		nose_spr = Sprite2D.new()
		nose_spr.texture = Game.tex("hex_shield")
		nose_spr.scale = Vector2(0.42, 0.22)
		nose_spr.position = Vector2(0, -78)
		nose_spr.modulate = Color(0.5, 1.0, 0.95, 0.55)
		add_child(nose_spr)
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
	# 被打倒時的求救訊號
	pod = Node2D.new()
	pod.visible = false
	add_child(pod)
	pod_ring = Sprite2D.new()
	pod_ring.texture = Game.tex("ring")
	pod_ring.modulate = Color(1, 0.3, 0.3, 0.9)
	pod_ring.scale = Vector2(0.5, 0.5)
	pod.add_child(pod_ring)
	pod_arc = Line2D.new()
	pod_arc.width = 8.0
	pod_arc.default_color = Color(0.4, 1.0, 0.5)
	pod.add_child(pod_arc)
	var help := Game.label("HELP!", 22, Color(1, 0.85, 0.4), 5)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.size = Vector2(160, 30)
	help.position = Vector2(-80, -100)
	pod.add_child(help)

func tick(d: float) -> void:
	if not alive:
		return
	t += d
	var mv := Vector2.ZERO
	if remote:
		# 隊友：平滑跟上網路傳來的位置，太遠就直接瞬移
		if position.distance_to(net_target) > 260.0:
			position = net_target
		position = position.lerp(net_target, clampf(14.0 * d, 0.0, 1.0))
	else:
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
		ship.visible = ult_active in ["overdrive", "shadow"] or int(invuln * 18.0) % 2 == 0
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

	# 絕招補充（隊友的由隊友自己算）
	if ults < max_ults and not remote:
		ult_charge += d / ult_recharge_time
		if ult_charge >= 1.0:
			ult_charge = 0.0
			ults += 1
			stage.hud.refresh()

	for w in wings:
		w.visible = power >= 3
		var side: int = w.get_meta("side")
		var target := Vector2(side * 78, 30 + sin(t * 3.0 + side) * 8.0)
		match ship_id:
			"sf06":
				# 雙刃迴旋盤繞著機身轉
				var a := t * 4.2 + (0.0 if side < 0 else PI)
				target = Vector2(cos(a), sin(a) * 0.85) * 84.0
				w.rotation += 14.0 * d
			"sf07":
				target = Vector2(side * 64, -66 + sin(t * 3.0 + side) * 4.0)
			"sf05", "sf08":
				w.rotation = sin(t * 2.0 + side) * 0.15
		w.position = w.position.lerp(target, (16.0 if ship_id == "sf06" else 10.0) * d)

	# MANDY：每 40 秒自動補 1 格血
	if pilot_id == "mandy" and not remote:
		regen_t += d
		if regen_t >= 40.0:
			regen_t = 0.0
			if hp < max_hp:
				hp += 1
				Game.sfx("sfx_12_pickup_hp", -4, 0.04, position)
				stage.hud.refresh()
	_ship_specials(d)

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
			Game.sfx("sfx_01_laser_plasma", -20.0, 0.1, position)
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
			Game.sfx("sfx_02_laser_lightning", -22.0, 0.12, position)
		"sf03":
			fire_cd = 0.16
			var n: int = [3, 5, 5, 7, 9][power - 1]
			var spread: float = [10.0, 20.0, 22.0, 30.0, 36.0][power - 1]
			for k in n:
				var ang: float = -spread + 2.0 * spread * k / maxf(1, n - 1)
				_shot("bullet_green", Vector2(0, -44), ang, 950.0, 1.3, 0.9, 14.0)
			Game.sfx("sfx_01_laser_plasma", -20.0, 0.14, position)
		"sf04":
			fire_cd = 0.10
			var xs4: Array = [[-6, 6], [-12, 0, 12], [-12, 0, 12], [-18, -6, 6, 18], [-22, -11, 0, 11, 22]][power - 1]
			for x in xs4:
				_shot("bullet_prism", Vector2(x, -50), x * 0.15, 1300.0, 1.0, 1.0, 11.0)
			Game.sfx("sfx_02_laser_lightning", -22.0, 0.12, position)
		"sf05":
			# 連鎖閃電彈
			fire_cd = 0.13
			var xs5: Array = [[0], [-10, 10], [-12, 0, 12], [-16, -5, 5, 16], [-20, -10, 0, 10, 20]][power - 1]
			var hops: int = [2, 2, 3, 3, 4][power - 1]
			for x in xs5:
				var b = _shot("bullet_laser", Vector2(x, -52), x * 0.25, 1500.0, 1.0, 1.0, 11.0)
				b.modulate = Color(1.0, 0.95, 0.4)
				b.chain = hops
			Game.sfx("sfx_02_laser_lightning", -21.0, 0.12, position)
		"sf06":
			# 高速毒針
			fire_cd = 0.06
			var xs6: Array = [[0], [-6, 6], [-10, 0, 10], [-12, -4, 4, 12], [-16, -8, 0, 8, 16]][power - 1]
			for x in xs6:
				var b = _shot("bullet_laser", Vector2(x, -54), x * 0.35, 1900.0, 0.45, 1.0, 9.0)
				b.scale = Vector2(0.55, 0.9)
				b.modulate = Color(0.45, 1.0, 0.35)
				b.poison = 1.2
			Game.sfx("sfx_01_laser_plasma", -24.0, 0.1, position)
		"sf07":
			# 波動光束：兩道相位相反的蛇行光束
			fire_cd = 0.14
			var lanes: Array = [[0], [0], [-18, 18], [-18, 18], [-30, 0, 30]][power - 1]
			for x in lanes:
				for ph in [-1, 1]:
					var b = _shot("bullet_prism", Vector2(x, -56), 0, 1100.0, 1.25, 1.1, 14.0)
					b.modulate = Color(0.55, 1.0, 0.9) if ph < 0 else Color(0.85, 0.6, 1.0)
					b.wave_amp = 9.0 * ph + (4.0 * ph if power >= 2 else 0.0)
					b.wave_freq = 11.0
			Game.sfx("sfx_02_laser_lightning", -22.0, 0.14, position)
		"sf08":
			# 重力彈：慢速大顆，沿路吸掉敵彈
			fire_cd = 0.22
			var angs: Array = [[0], [0], [-6, 6], [-8, 0, 8], [-12, -4, 4, 12]][power - 1]
			for a in angs:
				var b = _shot("spark", Vector2(0, -50), a, 760.0, 2.0, 0.55, 18.0)
				b.modulate = Color(0.75, 0.4, 1.0)
				b.spin = 9.0
				b.gravity = 40.0 + power * 6.0
			Game.sfx("sfx_01_laser_plasma", -18.0, 0.18, position)

func _wing_fire() -> void:
	if ship_id in ["sf05", "sf06"]:
		return  # 特斯拉電球自動電擊、迴旋盤用切的，不射子彈
	for w in wings:
		var tex := "bullet_prism" if ship_id in ["sf04", "sf07"] else ("bullet_laser" if ship_id == "sf02" else "bullet_player")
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
	if ult_active == "barrage":
		var tr := CPUParticles2D.new()
		tr.texture = Game.tex("dot")
		tr.amount = 18
		tr.lifetime = 0.45
		tr.local_coords = false
		tr.gravity = Vector2.ZERO
		tr.initial_velocity_max = 20.0
		tr.scale_amount_min = 1.2
		tr.scale_amount_max = 2.2
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.8, 0.45, 0.8))
		g.set_color(1, Color(0.6, 0.65, 0.7, 0.0))
		tr.color_ramp = g
		tr.show_behind_parent = true
		b.add_child(tr)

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
				Game.sfx("sfx_03_missile_launch", -20, 0.3, position)
		"sf03":
			if missile_cd <= 0.0:
				missile_cd = 0.8 - power * 0.06
				var pairs := 1 + power / 2
				for k in pairs:
					_missile(Vector2(-34, 0), -40 - k * 12, 1.6)
					_missile(Vector2(34, 0), 40 + k * 12, 1.6)
				Game.sfx("sfx_03_missile_launch", -18, 0.3, position)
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
			Game.sfx("sfx_04_mega_bomb", -2, 0.04, position)
		"sf03":
			ult_active = "barrage"
			ult_t = 4.0
			shield_time = maxf(shield_time, 4.0)
			hex_spr.visible = true
			_barrage_left = 36
			_barrage_cd = 0.0
			Game.sfx("sfx_05_shield_activate", -2, 0.04, position)
		"sf04":
			ult_active = "constellation"
			ult_t = 5.0
			_start_constellation()
			Game.sfx("sfx_15_ui_upgrade", -2, 0.04, position)
		"sf05":
			ult_active = "storm"
			ult_t = 4.0
			_storm_cd = 0.0
			invuln = maxf(invuln, 1.0)
			stage.hud.flash_white()
			Game.sfx("sfx_02_laser_lightning", 0, 0.04, position)
		"sf06":
			ult_active = "shadow"
			ult_t = 3.0
			invuln = maxf(invuln, 3.3)
			ship.modulate = Color(0.4, 1.0, 0.5, 0.3)
			Game.sfx("sfx_05_shield_activate", -2, 0.04, position)
		"sf07":
			ult_active = "wall"
			ult_t = 5.0
			_start_wall()
			Game.sfx("sfx_05_shield_activate", 0, 0.04, position)
		"sf08":
			ult_active = "hole"
			ult_t = 4.0
			_start_hole()
			Game.sfx("sfx_04_mega_bomb", -4, 0.04, position)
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
			_od_fx -= d
			if _od_fx <= 0.0:
				_od_fx = 0.06
				var sx := position.x + (36.0 if randf() < 0.5 else -36.0)
				var y1 := randf_range(40.0, position.y - 120.0)
				stage.lightning(Vector2(sx, y1 + 140.0), Vector2(sx + randf_range(-50, 50), y1), Color(1.0, 0.75, 0.4), 4.0)
				stage.scorch(Vector2(sx + randf_range(-14, 14), y1), randf_range(50.0, 80.0))
		"barrage":
			_barrage_cd -= d
			while _barrage_left > 0 and _barrage_cd <= 0.0:
				_barrage_cd += 0.04
				var s := 1 if _barrage_left % 2 == 0 else -1
				_missile(Vector2(s * 34, 0), s * randf_range(20, 80), 4.0 + stage.L)
				_barrage_left -= 1
				Game.sfx("sfx_03_missile_launch", -14, 0.08, position)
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
		"storm":
			_storm_cd -= d
			while _storm_cd <= 0.0:
				_storm_cd += 0.09
				_storm_strike()
		"wall":
			wall.position = Vector2(-position.x + 360.0, -150.0)
			wall.modulate.a = 0.75 + 0.25 * sin(t * 20.0)
			_wall_reflect()
		"hole":
			_hole_tick(d)
	if ult_t <= 0.0:
		_end_ult()

func _start_overdrive() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for s in [-1, 1]:
		var bm := Sprite2D.new()
		bm.texture = Game.tex("beam")
		bm.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		bm.modulate = Color(1, 0.6, 0.25)
		bm.material = add
		var core := Sprite2D.new()
		core.texture = Game.tex("beam")
		core.modulate = Color(1, 1, 0.9)
		core.scale = Vector2(0.4, 1.0)
		core.material = add
		bm.add_child(core)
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
	var lt: Node = stage.attach_light(self, Vector2(0, -120), Color(1.0, 0.55, 0.2), 1.6, 5.0)
	get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(lt): lt.queue_free())

func _start_constellation() -> void:
	var star := Line2D.new()
	star.width = 10.0
	star.default_color = Color(0.9, 0.8, 1.0, 0.95)
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	star.material = cm
	for i in [0, 2, 4, 0, 1, 3, 5, 1]:
		var a: float = -PI / 2 + i * TAU / 6
		star.add_point(Vector2(cos(a), sin(a)) * 130.0)
	star.position = position
	star.scale = Vector2(0.2, 0.2)
	stage.lay_fx.add_child(star)
	var tw := star.create_tween()
	tw.tween_property(star, "scale", Vector2(4.5, 4.5), 0.5).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(star, "rotation", 1.2, 0.5)
	tw.parallel().tween_property(star, "modulate:a", 0.0, 0.5)
	tw.tween_callback(star.queue_free)
	stage.flash_light(position, Color(0.85, 0.75, 1.0), 2.0, 7.0, 0.8)
	funnel_lines = Line2D.new()
	funnel_lines.width = 4.0
	funnel_lines.show_behind_parent = false
	add_child(funnel_lines)
	move_child(funnel_lines, 0)
	for i in 6:
		var f := Sprite2D.new()
		f.texture = Game.tex("wing_sf04")
		f.scale = Vector2(0.55, 0.55)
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
	if ult_active == "shadow":
		# 隱形結束：全畫面暗影斬
		ship.modulate = Color.WHITE
		stage.slash_fx()
		stage.hud.flash_white()
		stage.shake = 22.0
		stage.hitstop(0.12)
		stage.flash_light(Vector2(360, Game.H * 0.4), Color(0.5, 1.0, 0.55), 2.5, 12.0, 0.9)
		stage.clear_enemy_bullets(10)
		stage.damage_all(40.0 + stage.L * 4.0, 0.08)
		Game.sfx("sfx_04_mega_bomb", 0, 0.04, position)
	if wall:
		wall.queue_free()
		wall = null
	if hole:
		var h := hole
		hole = null
		var tw := h.create_tween()
		tw.tween_property(h, "scale", Vector2(0.05, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		var hc := _hole_center()
		var st = stage
		tw.tween_callback(func():
			st.hitstop(0.08)
			st.hud.flash_white()
			st.shake = 20.0
			st.rays(hc, Color(0.75, 0.4, 1.0), 12)
			st._ult_ring(hc, Color(0.8, 0.5, 1.0))
			st.flash_light(hc, Color(0.8, 0.5, 1.0), 2.6, 10.0, 0.9)
			st.damage_all(20.0 + st.L * 2.0, 0.04)
			Game.sfx("sfx_04_mega_bomb", 0))
		tw.tween_callback(h.queue_free)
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
	Game.sfx("sfx_05_shield_activate", -4, 0.04, position)
	return true

# ================= SF-05～08 專屬：僚機與護盾 =================
func _ship_specials(d: float) -> void:
	var eb: Array = stage.ebullets
	match ship_id:
		"sf05":
			# 特斯拉電球：電擊半徑內最近的敵人
			if power >= 3:
				tesla_cd -= d
				if tesla_cd <= 0.0:
					tesla_cd = 0.42 / wing_rate
					for w in wings:
						var wp: Vector2 = position + w.position
						var tg = null
						var near: Array = stage.targets_near(wp, 300.0)
						if not near.is_empty():
							tg = near[0]
						elif stage.boss and stage.state == "boss" and wp.distance_to(stage.boss.position) < 300.0 + stage.boss.radius:
							tg = stage.boss
						if tg != null:
							stage.lightning(wp, tg.position, Color(0.5, 0.8, 1.0), 4.0)
							stage.hurt(tg, 1.4)
		"sf06":
			# 雙刃迴旋盤：切敵人、切子彈
			if power >= 3:
				for w in wings:
					var wp: Vector2 = position + w.position
					for e in stage.targets_near(wp, 34.0):
						stage.hurt(e, 9.0 * d * wing_rate)
					for i in range(eb.size() - 1, -1, -1):
						if eb[i].position.distance_to(wp) < 34.0:
							stage.remove_ebullet(i)
		"sf07":
			# 機頭護盾：吸前方子彈，每 20 顆＝1 次絕招
			var nose := position + Vector2(0, -70)
			for i in range(eb.size() - 1, -1, -1):
				var bp: Vector2 = eb[i].position
				if bp.y < position.y - 30.0 and bp.distance_to(nose) < 60.0:
					stage.remove_ebullet(i)
					_absorb()
				elif power >= 3:
					for w in wings:
						if bp.distance_to(position + w.position) < 34.0:
							stage.remove_ebullet(i)
							Game.sfx("sfx_06_shield_deflect", -12, 0.08, position)
							break
			nose_spr.modulate.a = move_toward(nose_spr.modulate.a, 0.45, 2.0 * d)
		"sf08":
			# 重力核心：周圍的敵彈減速 50%
			if power >= 3:
				for b in eb:
					if not b.slowed:
						for w in wings:
							if b.position.distance_to(position + w.position) < 120.0:
								b.slowed = true
								b.vel *= 0.5
								b.modulate = Color(0.8, 0.6, 1.0)
								break

func _absorb() -> void:
	absorbed += 1
	nose_spr.modulate.a = 1.0
	Game.sfx("sfx_06_shield_deflect", -10, 0.06, position)
	if ults < max_ults and not remote:
		ult_charge += 1.0 / 20.0
		if ult_charge >= 1.0:
			ult_charge = 0.0
			ults += 1
			Game.sfx("sfx_15_ui_upgrade", -4, 0.04, position)
			stage.hud.refresh()

# ---------- SF-05 THUNDERSTORM ----------
func _storm_strike() -> void:
	var pool: Array = []
	for e in stage.enemies:
		if not e.dead and e.position.y > 0 and e.position.y < Game.H:
			pool.append(e)
	var tg = null
	if stage.boss and stage.state == "boss" and (pool.is_empty() or randf() < 0.35):
		tg = stage.boss
	elif not pool.is_empty():
		tg = pool[randi() % pool.size()]
	var at: Vector2
	if tg != null:
		at = tg.position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		if tg == stage.boss:
			stage.hurt(tg, stage.boss.max_hp * 0.0022)
		else:
			stage.hurt(tg, 5.0 + stage.L * 0.8)
	else:
		at = Vector2(randf_range(60, 660), randf_range(100, Game.H * 0.6))
	stage.lightning(Vector2(at.x + randf_range(-80, 80), -20), at, Color(1.0, 0.9, 0.4), 9.0)
	stage.lightning(Vector2(at.x + randf_range(-120, 120), -20), at, Color(1.0, 1.0, 0.85), 3.0)
	stage.scorch(at, randf_range(70.0, 110.0))
	stage._gravity_eat(at, 70.0)  # 落雷順便劈掉附近敵彈
	stage.shake = maxf(stage.shake, 5.0)
	Game.sfx("sfx_02_laser_lightning", -10, 0.07, at)

# ---------- SF-07 AURORA WALL ----------
func _start_wall() -> void:
	wall = Node2D.new()
	for k in 3:
		var ln := Line2D.new()
		ln.width = [44.0, 22.0, 8.0][k]
		var g := Gradient.new()
		g.set_color(0, [Color(0.3, 1.0, 0.85, 0.35), Color(0.5, 1.0, 0.9, 0.8), Color(1, 1, 1, 1)][k])
		g.set_color(1, [Color(0.7, 0.4, 1.0, 0.35), Color(0.8, 0.55, 1.0, 0.8), Color(1, 1, 1, 1)][k])
		ln.gradient = g
		ln.add_point(Vector2(-360, 0))
		ln.add_point(Vector2(360, 0))
		wall.add_child(ln)
	var sp := CPUParticles2D.new()
	sp.texture = Game.tex("spark")
	sp.amount = 60
	sp.lifetime = 0.8
	sp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sp.emission_rect_extents = Vector2(360, 6)
	sp.direction = Vector2.UP
	sp.spread = 20.0
	sp.gravity = Vector2.ZERO
	sp.initial_velocity_min = 60.0
	sp.initial_velocity_max = 180.0
	sp.scale_amount_min = 0.15
	sp.scale_amount_max = 0.35
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 1.0, 0.9, 1))
	g.set_color(1, Color(0.8, 0.5, 1.0, 0))
	sp.color_ramp = g
	wall.add_child(sp)
	add_child(wall)
	stage.attach_light(wall, Vector2(360, 0), Color(0.4, 1.0, 0.85), 1.3, 8.0)

func _wall_reflect() -> void:
	var wy := position.y - 150.0
	var eb: Array = stage.ebullets
	for i in range(eb.size() - 1, -1, -1):
		var b = eb[i]
		if b.position.y > wy - 26.0 and b.position.y < wy + 30.0:
			var pos: Vector2 = b.position
			stage.remove_ebullet(i)
			var r = BulletScript.new()
			r.texture = Game.tex("bullet_prism")
			r.modulate = Color(0.6, 1.0, 0.9)
			r.position = pos
			r.vel = Vector2(randf_range(-80, 80), -1100)
			r.radius = 12.0
			r.dmg = 2.0
			r.stage = stage
			stage.add_pbullet(r)
			Game.sfx("sfx_06_shield_deflect", -10, 0.05, position)

# ---------- SF-08 SINGULARITY ----------
func _hole_center() -> Vector2:
	return Vector2(360, Game.H * 0.33)

func _start_hole() -> void:
	hole = Node2D.new()
	hole.position = _hole_center()
	var ring := Sprite2D.new()
	ring.texture = Game.tex("ring")
	ring.modulate = Color(0.75, 0.4, 1.0, 0.9)
	ring.scale = Vector2(1.3, 1.3)
	hole.add_child(ring)
	var ring2 := Sprite2D.new()
	ring2.texture = Game.tex("ring")
	ring2.modulate = Color(1.0, 0.8, 0.35, 0.7)
	ring2.scale = Vector2(0.95, 0.6)
	hole.add_child(ring2)
	var core := Sprite2D.new()
	core.texture = Game.tex("dot")
	core.modulate = Color(0, 0, 0, 1)
	core.scale = Vector2(9, 9)
	hole.add_child(core)
	var fx := CPUParticles2D.new()
	fx.texture = Game.tex("spark")
	fx.amount = 70
	fx.lifetime = 0.9
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	fx.emission_sphere_radius = 240.0
	fx.gravity = Vector2.ZERO
	fx.radial_accel_min = -520.0
	fx.radial_accel_max = -380.0
	fx.scale_amount_min = 0.15
	fx.scale_amount_max = 0.35
	fx.color = Color(0.8, 0.5, 1.0, 0.8)
	hole.add_child(fx)
	hole.scale = Vector2(0.05, 0.05)
	stage.lay_fx.add_child(hole)
	stage.attach_light(hole, Vector2.ZERO, Color(0.7, 0.35, 1.0), 1.4, 6.0)
	hole.create_tween().tween_property(hole, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stage.shake = 14.0

func _hole_tick(d: float) -> void:
	var c := _hole_center()
	hole.rotation -= 3.5 * d
	hole.get_child(1).rotation += 7.0 * d
	var eb: Array = stage.ebullets
	for i in range(eb.size() - 1, -1, -1):
		var b = eb[i]
		var to: Vector2 = c - b.position
		if to.length() < 60.0:
			stage.score += 15
			stage.remove_ebullet(i)
		else:
			b.position += to.normalized() * minf(900.0, 260000.0 / maxf(to.length(), 60.0)) * d
	for e in stage.enemies:
		if e.dead:
			continue
		var to2: Vector2 = c - e.position
		if e.kind != "miniboss":
			e.position += to2.normalized() * minf(320.0, to2.length() * 2.0) * d
		if to2.length() < 150.0:
			stage.hurt(e, (30.0 + stage.L * 3.0) * d)
	if stage.boss and stage.state == "boss":
		stage.hurt(stage.boss, stage.boss.max_hp * 0.016 * d)


# ================= 連線雙打：倒下與救援 =================
func set_down() -> void:
	if down:
		return
	if ult_active != "":
		ult_t = 0.0
		_end_ult()
	down = true
	alive = false
	visible = true
	ship.visible = true
	ship.modulate = Color(1, 1, 1, 0.35)
	for w in wings:
		w.visible = false
	shield_spr.visible = false
	hex_spr.visible = false
	shield_time = 0.0
	pod.visible = true
	set_revive_progress(0.0)
	var tw := pod_ring.create_tween().set_loops()
	tw.tween_property(pod_ring, "scale", Vector2(0.62, 0.62), 0.4)
	tw.tween_property(pod_ring, "scale", Vector2(0.5, 0.5), 0.4)
	pod.set_meta("tw", tw)

func revive() -> void:
	if not down:
		return
	down = false
	alive = true
	if not remote:
		hp = 2
	invuln = 3.0
	ship.modulate = Color.WHITE
	pod.visible = false
	if pod.has_meta("tw"):
		pod.get_meta("tw").kill()
	Game.sfx("sfx_15_ui_upgrade", 0, 0.04, position)

# 救援進度（0～1）：綠色圓弧
func set_revive_progress(f: float) -> void:
	var pts := PackedVector2Array()
	if f > 0.0:
		var n := int(40 * f) + 1
		for k in n + 1:
			var a := -PI / 2 + TAU * f * k / n
			pts.append(Vector2(cos(a), sin(a)) * 70.0)
	pod_arc.points = pts
	pod_ring.modulate = Color(0.4, 1.0, 0.5, 0.9) if f > 0.0 else Color(1, 0.3, 0.3, 0.9)
