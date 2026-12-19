extends Node2D
## 關卡主控：背景捲動、出怪時間軸、碰撞、道具、頭目、結算
## 10 關共用同一套邏輯，依 L（0~9）調整敵人血量、彈速、彈數與出怪密度

const BulletScript = preload("res://scripts/bullet.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const BossScript = preload("res://scripts/boss.gd")
const PlayerScript = preload("res://scripts/player.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const HudScript = preload("res://scripts/hud.gd")
const CoopScript = preload("res://scripts/coop.gd")

var main
var stage_index := 0
var lay_fg: Node2D
var lay_mid: Node2D
var clouds: Sprite2D
var fg_tex: Array = []
var fg_blur: Array = []
var mid_t := 1.0
var fg_t := 3.0
var L := 0
var data: Dictionary

var bg: Sprite2D
var bg_off := 0.0
var bg_shift := 0.0        # 視差：背景跟著玩家反方向微移
var lay_shadow: Node2D     # 投影層（背景上方、飛行物下方）
var dust_mid: CPUParticles2D
var dust_near: CPUParticles2D
var _lights := 0
const BG_ZOOM := 1.06
var world: Node2D
var lay_enemy: Node2D
var lay_pick: Node2D
var lay_pb: Node2D
var lay_eb: Node2D
var lay_fx: Node2D
var player
var hud
var boss = null

var enemies: Array = []
var pbullets: Array = []
var ebullets: Array = []
var pickups: Array = []

var events: Array = []
var ev_i := 0
var wave_t := 0.0
var end_t := 0.0
var play_time := 0.0
var state := "intro"   # intro, play, warning, boss, boss_dying, clear, dead
var state_t := 0.0
var score := 0
var coins_run := 0
var kills := 0
var spawned := 0
var hp_lost := 0
var shake := 0.0
var rng := RandomNumberGenerator.new()
var shots_taken := {}
var coins_committed := 0
var magnet_all := false
var death_prev := "play"
var continues := 0
var bg_base := Color(0.55, 0.58, 0.68)
# ---- 連線雙打 ----
var mates: Array = []    # 隊友的戰機（連線時 1～3 架，位置由網路帶過來）
var nplay := 1           # 這一場的人數
var my_slot := 0
const SLOT_COL := [Color(0.35, 0.7, 1.0), Color(1.0, 0.4, 0.4), Color(0.4, 1.0, 0.5), Color(1.0, 0.85, 0.3)]
var coop = null          # 同步控制器（scripts/coop.gd）
var guest := false       # true＝加入方：敵人、子彈都照房主同步，只負責自己的戰機
var _next_id := 1

func _ready() -> void:
	L = stage_index
	data = Game.STAGES[stage_index]
	guest = Game.coop.get("role", "") == "guest"
	rng.seed = 1000 + stage_index

	bg = Sprite2D.new()
	# 背景＋法線貼圖：爆炸、引擎的光照到地形時會有立體明暗
	var ct := CanvasTexture.new()
	ct.diffuse_texture = Game.bg_tex(data.bg)
	ct.normal_texture = load("res://assets/bg/%s_n.jpg" % data.bg)
	bg.texture = ct
	bg.centered = false
	bg.region_enabled = true
	bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	bg.scale = Vector2(BG_ZOOM, BG_ZOOM)   # 稍微放大，左右視差平移時不會露邊
	bg.position = Vector2(-360.0 * (BG_ZOOM - 1.0), 0)
	bg.region_rect = Rect2(0, 0, 720, Game.H / BG_ZOOM)
	bg.modulate = bg_base
	bg.light_mask = 2
	add_child(bg)
	_add_starfield()
	_add_dust()
	_add_cloud_shadows()
	lay_mid = Node2D.new()
	add_child(lay_mid)
	lay_shadow = Node2D.new()
	add_child(lay_shadow)

	world = Node2D.new()
	add_child(world)
	lay_pick = Node2D.new(); world.add_child(lay_pick)
	lay_enemy = Node2D.new(); world.add_child(lay_enemy)
	lay_pb = Node2D.new(); world.add_child(lay_pb)
	player = PlayerScript.new()
	player.stage = self
	player.setup(Game.ship, Game.pilot)
	# 出擊前購買的項目
	var so: Dictionary = Game.sortie
	player.power = maxi(mini(4, 1 + L / 2), int(so.get("pow", 1)))
	if so.get("shield", false):
		player.shields += 1
	if so.get("ult", false):
		player.ults += 1
		player.max_ults += 1
	magnet_all = so.get("magnet", false) or Game.pilot == "mandy"  # MANDY：道具全吸
	Game.sortie = {}  # 買的東西只用在這一次出擊
	player.position = Vector2(360, Game.H + 170)
	if not Game.coop.is_empty():
		# 隊友的戰機：依編號由左到右排開
		var roster: Dictionary = Game.coop.roster
		my_slot = int(Game.coop.slot)
		nplay = roster.size()
		var order: Array = roster.keys()
		order.sort()
		for sl in order:
			var x: float = 720.0 * (order.find(sl) + 1) / (nplay + 1)
			if sl == my_slot:
				player.position.x = x
				continue
			var mt = PlayerScript.new()
			mt.stage = self
			mt.remote = true
			mt.slot = sl
			mt.setup(roster[sl].ship, roster[sl].pilot)
			mt.power = player.power
			mt.position = Vector2(x, Game.H + 170)
			mt.net_target = Vector2(x, Game.H - 220.0)
			magnet_all = magnet_all or roster[sl].pilot == "mandy"
			world.add_child(mt)
			mates.append(mt)
			_slot_tag(mt, sl)
		player.slot = my_slot
		_slot_tag(player, my_slot)
	world.add_child(player)
	lay_eb = Node2D.new(); world.add_child(lay_eb)
	lay_fx = Node2D.new(); world.add_child(lay_fx)

	_add_foreground()
	_add_near_dust()
	_add_vignette()
	hud = HudScript.new()
	hud.stage = self
	add_child(hud)
	hud.refresh()
	hud.show_center("STAGE %02d\n%s" % [stage_index + 1, data.name], 1.8, 50)
	if not mates.is_empty():
		coop = CoopScript.new()
		coop.stage = self
		add_child(coop)

	if guest:
		end_t = 1e9   # 加入方不自己出怪，全部照房主
	else:
		_build_events()
	if Game.autotest_boss:
		events.clear()
		end_t = 0.5
	Game.play_bgm("bgm_03_stage_01_05" if stage_index < 5 else "bgm_04_stage_06_10")
	var tw := create_tween()
	tw.tween_property(player, "position:y", Game.H - 220.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if Game.autotest > 0:
		Engine.time_scale = 2.0
	if OS.get_environment("SB_FRAMES") != "":
		_dump_frames()

func _dump_frames() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/sb_gif")
	for n in 60:
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/sb_gif/f%02d.jpg" % n)

func _add_starfield() -> void:
	var p := CPUParticles2D.new()
	p.texture = Game.tex("dot")
	p.amount = 40
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.position = Vector2(360, -20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 10)
	p.direction = Vector2.DOWN
	p.spread = 0.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 380.0
	p.initial_velocity_max = 900.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.35
	p.color = Color(0.8, 0.9, 1.0, 0.55)
	add_child(p)

# ================= 出怪時間軸 =================
func _ev(t: float, kind: String, pos: Vector2, params := {}) -> void:
	events.append({"t": t, "kind": kind, "pos": pos, "p": params})

func _build_events() -> void:
	var seq := ["line", "line", "sine", "inter", "kami", "v", "carrier", "gunship", "sine2", "inter",
		"kami", "line3", "MINI", "gunship2", "carrier", "sine2", "inter", "kami", "v", "line3", "gunship"]
	var extra := ["line", "sine", "kami", "inter", "v"]
	for i in L / 2:
		seq.insert(rng.randi_range(2, seq.size() - 1), extra[rng.randi() % extra.size()])
	var gap := 2.7 * (1.0 - 0.035 * L)
	var T := 2.5
	for w in seq:
		match w:
			"line":
				var x := rng.randf_range(120, 600)
				for k in 5 + L / 3:
					_ev(T + k * 0.42, "scout", Vector2(x, -60))
			"line3":
				for c in 3:
					var x := 150.0 + c * 210.0
					for k in 4:
						_ev(T + k * 0.3 + c * 0.5, "scout", Vector2(x, -60))
			"sine":
				var x := rng.randf_range(200, 520)
				for k in 6:
					_ev(T + k * 0.28, "scout", Vector2(x, -60), {"amp": 140.0, "freq": 2.4, "spd": 240.0})
			"sine2":
				for k in 6:
					_ev(T + k * 0.28, "scout", Vector2(220, -60), {"amp": 120.0, "freq": 2.4, "spd": 240.0})
					_ev(T + k * 0.28, "scout", Vector2(500, -60), {"amp": -120.0, "freq": 2.4, "spd": 240.0})
			"v":
				var xs := [360, 300, 420, 240, 480, 180, 540]
				for k in xs.size():
					_ev(T + (k + 1) / 2 * 0.25, "scout", Vector2(xs[k], -60), {"spd": 300.0})
			"inter":
				var n := 2 + (1 if L >= 3 else 0)
				for k in n:
					_ev(T + k * 0.4, "interceptor", Vector2(180 + k * (360.0 / maxf(1, n - 1)), -80), {"ty": rng.randf_range(240, 380)})
			"kami":
				for k in 3 + L / 3:
					_ev(T + k * 0.45, "kamikaze", Vector2(rng.randf_range(80, 640), -60))
			"carrier":
				var dir := 1 if rng.randf() < 0.5 else -1
				_ev(T, "carrier", Vector2(-120 if dir > 0 else 840, 220), {"dir": dir, "ty": 220.0})
			"gunship":
				_ev(T, "gunship", Vector2(360, -100), {"ty": 250.0})
			"gunship2":
				_ev(T, "gunship", Vector2(220, -100), {"ty": 240.0})
				_ev(T + 0.6, "gunship", Vector2(500, -100), {"ty": 300.0})
			"MINI":
				_ev(T, "miniboss", Vector2(360, -160))
				T += 1.0
		T += gap
	end_t = T + 2.0

func _spawn(e: Dictionary) -> void:
	var en = EnemyScript.new()
	en.setup(self, e.kind, e.pos, e.p.duplicate())
	en.net_id = _next_id
	_next_id = _next_id % 60000 + 1
	if nplay > 1:
		en.max_hp *= 1.0 + 0.4 * (nplay - 1)  # 多人：小兵血量 2 人 ×1.4／3 人 ×1.8／4 人 ×2.2
		en.hp = en.max_hp
	lay_enemy.add_child(en)
	enemies.append(en)
	spawned += 1

func _miniboss_alive() -> bool:
	for e in enemies:
		if e.kind == "miniboss":
			return true
	return false

# ================= 主迴圈 =================
func _physics_process(d: float) -> void:
	state_t += d
	if state in ["play", "warning", "boss", "boss_dying"]:
		play_time += d
	bg_off -= (90.0 if state != "boss" else 60.0) * d
	bg.region_rect = Rect2(0, bg_off, 720, Game.H / BG_ZOOM)
	# 視差：玩家往右，背景往左一點；近景粒子動得比較多
	bg_shift = lerpf(bg_shift, -(player.position.x - 360.0) * 0.06, 4.0 * d)
	bg.position.x = -360.0 * (BG_ZOOM - 1.0) + bg_shift
	dust_mid.position.x = 360.0 + bg_shift * 2.0
	dust_near.position.x = 360.0 + bg_shift * 5.0
	_update_foreground(d)

	match state:
		"intro":
			if state_t > 1.4:
				_set_state("play")
		"play":
			if guest:
				pass
			elif not _miniboss_alive():
				wave_t += d
			while ev_i < events.size() and events[ev_i].t <= wave_t:
				_spawn(events[ev_i])
				ev_i += 1
			if not guest and ev_i >= events.size() and wave_t > end_t and (enemies.is_empty() or wave_t > end_t + 8.0):
				_start_boss_intro()
		"warning":
			# 三階段魔王降臨：0~1.2 紅燈暗化 → 1.2~2.8 警告字樣 → 2.8~4.5 魔王壓境、血條就位
			if state_t > 1.2 and not shots_taken.has("_ph2"):
				shots_taken["_ph2"] = true
				hud.boss_intro_banner(data.boss_name, stage_index + 1)
				shake = 12.0
			if state_t > 2.8 and boss == null:
				boss = BossScript.new()
				boss.setup(self, data.boss)
				if nplay > 1:
					boss.max_hp *= 1.0 + 0.6 * (nplay - 1)  # 多人：魔王血量 ×1.6／×2.2／×2.8
					boss.hp = boss.max_hp
				boss.puppet = guest
				boss.net_pos = boss.position
				lay_enemy.add_child(boss)
				create_tween().tween_property(bg, "modulate", bg_base, 1.2)
				hud.edge_alarm(false)
				hud.show_boss_bar(data.boss_name)
				hud.set_boss_hp(1.0)
				Game.play_bgm("bgm_05_boss_battle")
				shake = 16.0
			if state_t > 4.5:
				_set_state("boss")
		"boss_dying":
			if boss:
				boss.dying_tick(d)
			if fmod(state_t, 0.18) < d and boss:
				explode(boss.position + Vector2(randf_range(-150, 150), randf_range(-120, 120)), randf_range(1.2, 2.2))
				shake = 10.0
			if state_t > 2.2 and boss:
				explode(boss.position, 5.0, "sfx_09_explosion_boss")
				hud.flash_white()
				shake = 24.0
				boss.queue_free()
				boss = null
				hud.hide_boss_bar()
			if state_t > 3.6:
				_finish(true)

	if state != "intro":
		player.tick(d)
		for mt in mates:
			mt.tick(d)
	if coop:
		coop.tick(d)
	if Game.autotest > 0:
		_autopilot(d)

	_update_bullets(d)
	_update_poison(d)
	_update_beams(d)
	_update_enemies(d)
	_update_pickups(d)
	if boss and state in ["boss", "warning"]:
		boss.tick(d)

	_ult_window_tick(d)
	if shake > 0.0:
		shake = maxf(0.0, shake - 40.0 * d)
		world.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		world.position = Vector2.ZERO

func _start_boss_intro() -> void:
	_set_state("warning")
	Game.stop_bgm()
	Game.sfx("sfx_13_boss_warning", 0)
	Game.duck(-14.0, 2.5)
	create_tween().tween_property(bg, "modulate", bg_base * Color(0.4, 0.4, 0.4), 0.6)
	hud.edge_alarm(true)

func _set_state(s: String) -> void:
	state = s
	state_t = 0.0

func player_dead() -> bool:
	if player.alive:
		return false
	for mt in mates:
		if mt.alive:
			return false
	return true

func alive_mates() -> Array:
	return mates.filter(func(m): return m.alive)

func mate_by_slot(sl: int):
	for mt in mates:
		if mt.slot == sl:
			return mt
	return null

func remove_mate(sl: int) -> void:
	var mt = mate_by_slot(sl)
	if mt:
		mates.erase(mt)
		mt.queue_free()

# 每架戰機頭上的 1P～4P 色標
func _slot_tag(p, sl: int) -> void:
	var l := Game.label("%dP" % (sl + 1), 22, SLOT_COL[sl % 4], 6)
	l.size = Vector2(60, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(-30, -112)
	l.z_index = 5
	p.add_child(l)

# 敵人瞄準：離得最近的那位（倒下的不瞄）
func target_pos(from: Vector2) -> Vector2:
	var best: Vector2 = player.position
	var bd := INF if not player.alive else from.distance_squared_to(player.position)
	for mt in mates:
		if mt.alive:
			var dd := from.distance_squared_to(mt.position)
			if dd < bd:
				bd = dd
				best = mt.position
	return best

# 加入方：自己的子彈打到東西只做火花，傷害由房主結算
func _guest_bullet_hits(b) -> bool:
	if boss and state == "boss" and b.position.distance_to(boss.position) < boss.radius + b.radius:
		_spark(b.position)
		return true
	if b.pierce:
		return false
	for e in enemies:
		if not e.dead and b.position.distance_to(e.position) < e.radius + b.radius:
			_spark(b.position)
			return true
	return false

# ---------- 子彈 ----------
func add_pbullet(b) -> void:
	lay_pb.add_child(b)
	pbullets.append(b)

# 魔王專屬子彈的判定半徑
const EB_RADIUS := {"eb_fireball": 15.0, "eb_fireball_s": 9.0, "eb_rock": 14.0, "eb_debris": 7.0,
	"eb_plasma": 11.0, "eb_ice": 7.0, "eb_ice_crystal": 12.0, "eb_bolt": 7.0, "eb_laser_red": 6.0,
	"eb_laser_blue": 6.0, "eb_star": 11.0, "eb_blade": 22.0}

# tex：子彈圖（空字串＝一般敵彈）；opts：分裂、重新瞄準、蛇行、自轉等特殊行為
func fire_enemy(pos: Vector2, vel: Vector2, big := false, tex := "", opts := {}):
	if ebullets.size() > 460:
		return null
	var b = BulletScript.new()
	if tex == "":
		b.texture = Game.tex("bullet_enemy_big" if big else "bullet_enemy")
		b.radius = 14.0 if big else 8.0
	else:
		b.texture = Game.tex(tex)
		b.radius = EB_RADIUS.get(tex, 9.0)
	b.ti = maxi(0, CoopScript.BTEX.find(tex if tex != "" else ("bullet_enemy_big" if big else "bullet_enemy")))
	b.position = pos
	b.vel = vel
	b.life = 9.0
	for k in opts:
		b.set(k, opts[k])
	lay_eb.add_child(b)
	ebullets.append(b)
	return b

# 魔王的光束
var beams: Array = []
const BeamScript = preload("res://scripts/enemy_beam.gd")

func add_beam(opts: Dictionary):
	if coop and not guest:
		coop.on_beam(opts)
	var bm = BeamScript.new()
	bm.stage = self
	for k in opts:
		bm.set(k, opts[k])
	lay_eb.add_child(bm)
	beams.append(bm)
	return bm

func clear_beams() -> void:
	for bm in beams:
		bm.queue_free()
	beams.clear()

func _update_beams(d: float) -> void:
	for i in range(beams.size() - 1, -1, -1):
		var bm = beams[i]
		bm.tick(d)
		if player.alive and bm.hits(player.position, player.HITBOX):
			if player.shield_time > 0.0:
				Game.sfx("sfx_06_shield_deflect", -10, 0.12, player.position)
			elif not player.is_protected():
				_player_hit()
		if bm.dead:
			bm.queue_free()
			beams.remove_at(i)

func spawn_enemy(kind: String, pos: Vector2, params := {}) -> void:
	_spawn({"kind": kind, "pos": pos, "p": params})

func _update_bullets(d: float) -> void:
	for i in range(pbullets.size() - 1, -1, -1):
		var b = pbullets[i]
		b.tick(d)
		if b.gravity > 0.0:
			_gravity_eat(b.position, b.gravity)
		if guest:
			if _guest_bullet_hits(b) or b.dead:
				b.queue_free()
				pbullets.remove_at(i)
			continue
		var hit := false
		var part = boss.hit_part(b.position, b.radius) if boss and state == "boss" else null
		if part != null:
			hit = true
			_spark(b.position)
			_on_hit_fx(b, boss)
			if boss.damage_part(part, b.dmg):
				explode(boss.position + part.off, 1.6, "sfx_09_explosion_boss")
				score += 2000
				shake = 8.0
				if boss.hp <= 0.0:
					_boss_killed()
				else:
					hud.set_boss_hp(boss.hp / boss.max_hp)
				hud.refresh()
			Game.sfx("sfx_07_hit_armor", -16, 0.08, b.position)
		elif boss and state == "boss" and b.position.distance_to(boss.position) < boss.radius + b.radius:
			hit = true
			_spark(b.position)
			_on_hit_fx(b, boss)
			if boss.damage(b.dmg):
				_boss_killed()
			else:
				hud.set_boss_hp(boss.hp / boss.max_hp)
			Game.sfx("sfx_07_hit_armor", -16, 0.08, b.position)
		if not hit:
			for e in enemies:
				if not e.dead and b.position.distance_to(e.position) < e.radius + b.radius:
					if b.pierce:
						# 貫穿雷射：每個敵人只打一次，繼續往前飛
						var id: int = e.get_instance_id()
						if b.hits.has(id):
							continue
						b.hits[id] = true
						_spark(b.position)
						if e.damage(b.dmg):
							_enemy_killed(e)
						continue
					hit = true
					_spark(b.position)
					_on_hit_fx(b, e)
					if e.damage(b.dmg):
						_enemy_killed(e)
					break
		if hit or b.dead:
			b.queue_free()
			pbullets.remove_at(i)
	var pp: Vector2 = player.position
	var spawn_later: Array = []
	for i in range(ebullets.size() - 1, -1, -1):
		var b = ebullets[i]
		b.tick(d)
		# 分裂：時間到就炸成一圈小子彈
		if b.split_t > 0.0 and b.age >= b.split_t:
			b.dead = true
			var off := randf() * TAU
			for k in b.split_n:
				spawn_later.append([b.position, Vector2.DOWN.rotated(off + k * TAU / b.split_n) * b.split_speed, b.split_tex])
		# 中途重新瞄準玩家
		if b.reaim_t > 0.0 and b.age >= b.reaim_t:
			b.reaim_t = 0.0
			b.vel = (pp - b.position).normalized() * b.reaim_speed
		if player.alive and b.position.distance_to(pp) < b.radius + player.HITBOX:
			if player.shield_time > 0.0:
				Game.sfx("sfx_06_shield_deflect", -8, 0.06, b.position)
				b.dead = true
			elif not player.is_protected():
				b.dead = true
				_player_hit()
		elif player.shield_time > 0.0 and b.position.distance_to(pp) < 80.0:
			Game.sfx("sfx_06_shield_deflect", -8, 0.06, b.position)
			_spark(b.position)
			b.dead = true
		else:
			for mt in mates:
				if mt.alive and mt.shield_time > 0.0 and b.position.distance_to(mt.position) < 80.0:
					_spark(b.position)
					b.dead = true
					break
		if b.dead:
			b.queue_free()
			ebullets.remove_at(i)
	for sp in spawn_later:
		fire_enemy(sp[0], sp[1], false, sp[2], {"face_vel": sp[2] == "eb_ice"})

# ---------- 敵機 ----------
func _update_enemies(d: float) -> void:
	var pp: Vector2 = player.position
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if not e.dead:
			e.tick(d)
			if player.alive and e.position.distance_to(pp) < e.radius * 0.7 + 20.0:
				if (player.shield_time > 0.0 or e.kind == "kamikaze") and not guest:
					if e.damage(999 if e.kind != "miniboss" else 20):
						_enemy_killed(e)
				if not player.is_protected():
					_player_hit()
			# 隊友撞到自爆機或開著護盾撞敵人（傷害由房主結算，隊友的扣血由隊友自己判定）
			if not guest:
				for mt in mates:
					if mt.alive and not e.dead and e.position.distance_to(mt.position) < e.radius * 0.7 + 20.0:
						if mt.shield_time > 0.0 or e.kind == "kamikaze":
							if e.damage(999 if e.kind != "miniboss" else 20):
								_enemy_killed(e)
		if guest:
			continue   # 加入方的敵人由同步控制器增減
		if e.dead or e.offscreen():
			e.queue_free()
			enemies.remove_at(i)

func _enemy_killed(e) -> void:
	if e.dead or guest:
		return
	if coop:
		coop.on_kill(e)
	e.dead = true
	kills += 1
	if ult_window > 0.0:
		ult_hits += 1
		_ult_kill_flash(e)
	score += e.score
	var big: bool = e.kind in ["gunship", "carrier", "miniboss"]
	explode(e.position, 2.6 if e.kind == "miniboss" else (1.8 if big else 1.1), "sfx_09_explosion_boss" if e.kind == "miniboss" else "sfx_08_explosion_small")
	if big:
		shake = 8.0
	match e.kind:
		"scout":
			if rng.randf() < 0.08: drop("pow", e.position)
			elif rng.randf() < 0.25: drop("coin", e.position)
		"interceptor":
			if rng.randf() < 0.15: drop("pow", e.position)
			if rng.randf() < 0.5: drop("coin", e.position)
		"kamikaze":
			if rng.randf() < 0.3: drop("coin", e.position)
		"gunship":
			drop("coin", e.position); drop("coin", e.position)
			if rng.randf() < 0.35: drop("hp" if rng.randf() < 0.5 else "shield", e.position)
		"carrier":
			drop("pow", e.position)
			for k in 3: drop("coin", e.position)
			if rng.randf() < 0.4: drop("shield", e.position)
		"miniboss":
			drop("pow", e.position); drop("hp", e.position)
			for k in 5: drop("coin", e.position)
	hud.refresh()

func _boss_killed() -> void:
	if state != "boss" or guest:
		return
	score += 20000 + L * 5000
	_set_state("boss_dying")
	boss.break_apart()
	clear_beams()
	Game.stop_bgm()
	for b in ebullets:
		b.queue_free()
	ebullets.clear()
	hud.set_boss_hp(0.0)
	hud.set_expr("smiling", 10.0)
	hud.refresh()

# 加入方：房主說魔王被打倒了，只做畫面效果
func guest_boss_killed() -> void:
	_set_state("boss_dying")
	if boss:
		boss.break_apart()
	clear_beams()
	Game.stop_bgm()
	for b in ebullets:
		b.queue_free()
	ebullets.clear()
	hud.set_boss_hp(0.0)
	hud.set_expr("smiling", 10.0)
	hud.refresh()

# 連線雙打：兩人都倒下＝任務失敗
func coop_wipe() -> void:
	if state in ["clear", "dead"]:
		return
	death_prev = state
	_set_state("dead")
	Game.stop_bgm()
	get_tree().create_timer(1.6, false).timeout.connect(func(): _finish(false))

func on_boss_rage() -> void:
	shake = 10.0

# ---------- 玩家 ----------
func _player_hit() -> void:
	if Game.autotest > 0 and not Game.autotest_die:
		player.invuln = 1.0
		return
	player.hp -= 1
	hp_lost += 1
	if coop:
		coop.on_hit()
	player.invuln = player.hit_invuln  # 被擊中後無敵（機體閃爍；WALLACE 3 秒）
	if player.power > 1:
		player.power -= 1
		hud.pow_popup(false)
	shake = 14.0
	hud.flash_red()
	hud.set_expr("shocked", 1.4)
	Game.sfx("sfx_16_player_hit", 0, 0.04, player.position)
	if player.hp <= 0 and not mates.is_empty():
		# 連線雙打：倒下等隊友來救；兩人都倒下才算失敗
		player.set_down()
		explode(player.position, 2.0, "sfx_09_explosion_boss")
		coop.on_down()
		hud.show_center("DOWN!\nWAIT FOR RESCUE", 2.0, 44)
	elif player.hp <= 0:
		player.alive = false
		player.visible = false
		explode(player.position, 3.0, "sfx_09_explosion_boss")
		death_prev = state
		_set_state("dead")
		Game.stop_bgm()
		get_tree().create_timer(1.6).timeout.connect(func(): _finish(false))
	hud.refresh()

const ULT_COL := {"sf01": Color(0.5, 0.8, 1.0), "sf02": Color(1.0, 0.45, 0.2), "sf03": Color(0.4, 1.0, 0.5),
	"sf04": Color(0.85, 0.75, 1.0), "sf05": Color(1.0, 0.9, 0.35), "sf06": Color(0.45, 1.0, 0.55),
	"sf07": Color(0.4, 1.0, 0.85), "sf08": Color(0.75, 0.4, 1.0)}
var ult_busy := false
var ult_window := 0.0
var ult_hits := 0
var ult_score0 := 0

func ult_col() -> Color:
	return ULT_COL.get(player.ship_id, Color(0.6, 0.85, 1.0))

## 放招演出：慢動作蓄力（全場變暗、只剩戰機亮）→ 拉近 → 光環爆開＋拉遠＋震動 → 發動招式
func use_ult() -> void:
	if state in ["clear", "dead", "intro"] or ult_busy or not player.can_ult():
		return
	ult_busy = true
	var col := ult_col()
	var base_ts := Engine.time_scale
	player.invuln = maxf(player.invuln, 1.0)
	Game.duck(-10.0, 1.8)
	Game.sfx("sfx_15_ui_upgrade", -2, 0.0, player.position)
	hud.ult_cutin()
	# 聚光燈：以戰機為中心，其他地方暗下來
	var spot := Sprite2D.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.78))
	g.set_offset(0, 0.04)
	g.set_offset(1, 0.16)
	gt.gradient = g
	gt.width = 128
	gt.height = 128
	spot.texture = gt
	spot.scale = Vector2(40, 40)
	spot.position = player.position
	spot.modulate.a = 0.0
	add_child(spot)
	spot.create_tween().tween_property(spot, "modulate:a", 1.0, 0.08)
	# 吸入光粒子
	var ch := CPUParticles2D.new()
	ch.texture = Game.tex("spark")
	ch.amount = 50
	ch.lifetime = 0.35
	ch.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	ch.emission_sphere_radius = 190.0
	ch.gravity = Vector2.ZERO
	ch.radial_accel_min = -1600.0
	ch.radial_accel_max = -1200.0
	ch.scale_amount_min = 0.2
	ch.scale_amount_max = 0.45
	ch.color = col.lightened(0.3)
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ch.material = cm
	ch.position = player.position
	add_child(ch)
	# 拉近
	Engine.time_scale = base_ts * 0.15
	var p0: Vector2 = player.position
	var zt := create_tween().set_ignore_time_scale(true)
	zt.tween_method(func(z: float): scale = Vector2(z, z); position = p0 * (1.0 - z), 1.0, 1.14, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.42, true, false, true).timeout
	ch.emitting = false
	ch.get_tree().create_timer(0.5, true, false, true).timeout.connect(ch.queue_free)
	if not is_inside_tree() or state in ["clear", "dead"]:
		Engine.time_scale = base_ts
		scale = Vector2.ONE
		position = Vector2.ZERO
		spot.queue_free()
		ult_busy = false
		return
	# 爆開：恢復速度、拉遠回彈、光環、震動
	Engine.time_scale = base_ts
	var zt2 := create_tween()
	zt2.tween_method(func(z: float): scale = Vector2(z, z); position = player.position * (1.0 - z), 1.14, 0.95, 0.14).set_ease(Tween.EASE_OUT)
	zt2.tween_method(func(z: float): scale = Vector2(z, z); position = player.position * (1.0 - z), 0.95, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spot.create_tween().tween_property(spot, "modulate:a", 0.0, 0.35)
	spot.get_tree().create_timer(0.4).timeout.connect(spot.queue_free)
	_ult_ring(player.position, col)
	flash_light(player.position, col, 2.4, 8.0, 0.7)
	shake = 16.0
	ult_hits = 0
	ult_score0 = score
	if player.use_ult():
		ult_window = maxf(player.ult_t, 0.9) + 0.7
		hud.refresh()
		if coop:
			coop.send({"t": "ult"})
	ult_busy = false

func _ult_ring(at: Vector2, col: Color) -> void:
	for k in 2:
		var r := Sprite2D.new()
		r.texture = Game.tex("vfx_mega_bomb_shockwave" if k == 0 else "ring")
		r.modulate = col.lightened(0.4) if k == 0 else col
		r.position = at
		r.scale = Vector2(0.2, 0.2)
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		r.material = cm
		lay_fx.add_child(r)
		var tw := r.create_tween().set_parallel()
		tw.tween_property(r, "scale", Vector2(5.5, 5.5) if k == 0 else Vector2(4, 4), 0.45 + k * 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.45 + k * 0.1)
		tw.chain().tween_callback(r.queue_free)

## 招式期間擊落的敵人：閃白殘影
func _ult_kill_flash(e) -> void:
	if not (e is Sprite2D) or e.texture == null:
		return
	var f := Sprite2D.new()
	f.texture = e.texture
	f.flip_h = e.flip_h
	f.flip_v = e.flip_v
	f.global_transform = e.global_transform
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	f.material = cm
	f.modulate = Color(1, 1, 1, 1)
	lay_fx.add_child(f)
	var tw := f.create_tween()
	tw.tween_interval(0.08)
	tw.tween_property(f, "scale", f.scale * 1.4, 0.18)
	tw.parallel().tween_property(f, "modulate:a", 0.0, 0.18)
	tw.tween_callback(f.queue_free)

func _ult_window_tick(d: float) -> void:
	if ult_window <= 0.0:
		return
	ult_window -= d
	if ult_window <= 0.0 and ult_hits >= 2:
		hud.ult_result(ult_hits, score - ult_score0, ult_col())

# SF-01 MEGA STAR NOVA：電漿核彈飛到畫面中央引爆
func ult_nova(from: Vector2) -> void:
	player.invuln = maxf(player.invuln, 1.6)
	var center := Vector2(360, Game.H * 0.38)
	var orb := Sprite2D.new()
	orb.texture = Game.tex("spark")
	orb.modulate = Color(0.6, 0.85, 1.0)
	orb.position = from
	orb.scale = Vector2(1.5, 1.5)
	lay_fx.add_child(orb)
	Game.sfx("sfx_03_missile_launch", -2, 0.04, from)
	var tw := create_tween()
	tw.tween_property(orb, "position", center, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(orb, "scale", Vector2(3.5, 3.5), 0.45)
	tw.tween_callback(func():
		orb.queue_free()
		_nova_implode(center))

# 引爆前一瞬間：光被吸進黑點
func _nova_implode(center: Vector2) -> void:
	var core := Sprite2D.new()
	core.texture = Game.tex("dot")
	core.modulate = Color(0, 0, 0.05, 1)
	core.position = center
	core.scale = Vector2(2, 2)
	lay_fx.add_child(core)
	var ring := Sprite2D.new()
	ring.texture = Game.tex("ring")
	ring.modulate = Color(0.6, 0.85, 1.0)
	ring.position = center
	ring.scale = Vector2(5, 5)
	lay_fx.add_child(ring)
	var tw := create_tween().set_parallel()
	tw.tween_property(core, "scale", Vector2(14, 14), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(ring, "scale", Vector2(0.3, 0.3), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		core.queue_free()
		ring.queue_free()
		_nova_blast(center))

func _nova_blast(center: Vector2) -> void:
	Game.sfx("sfx_04_mega_bomb", 0)
	hud.flash_white()
	shake = 26.0
	hitstop(0.09)
	rays(center, Color(0.6, 0.85, 1.0), 16)
	flash_light(center, Color(0.7, 0.9, 1.0), 3.0, 12.0, 1.2)
	scorch(center, 260.0)
	for k in 3:
		var r := Sprite2D.new()
		r.texture = Game.tex("ring" if k > 0 else "vfx_mega_bomb_shockwave")
		r.modulate = [Color(1, 1, 1), Color(1, 0.85, 0.3), Color(0.5, 0.8, 1.0)][k]
		r.position = center
		r.scale = Vector2(0.3, 0.3)
		lay_fx.add_child(r)
		var tw := create_tween().set_parallel()
		tw.tween_property(r, "scale", Vector2(7, 7) if k == 0 else Vector2(6.5 + k, 6.5 + k), 0.6 + k * 0.15)
		tw.tween_property(r, "modulate:a", 0.0, 0.6 + k * 0.15)
		tw.chain().tween_callback(r.queue_free)
	clear_enemy_bullets(10)
	damage_all(30.0 + L * 4.0, 0.08)

# ===== 招式共用特效 =====
var _hs_base := -1.0
## 頓幀：全場短暫停住，打擊感
func hitstop(dur: float) -> void:
	if _hs_base < 0.0:
		_hs_base = Engine.time_scale
	Engine.time_scale = _hs_base * 0.05
	await get_tree().create_timer(dur, true, false, true).timeout
	if _hs_base > 0.0:
		Engine.time_scale = _hs_base
		_hs_base = -1.0

## 放射光芒
func rays(center: Vector2, col: Color, n: int) -> void:
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in n:
		var a := TAU * k / n + randf_range(-0.12, 0.12)
		var ln := Line2D.new()
		ln.width = randf_range(18.0, 40.0)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.95))
		g.set_color(1, Color(col.r, col.g, col.b, 0.0))
		ln.gradient = g
		ln.add_point(Vector2.ZERO)
		ln.add_point(Vector2(cos(a), sin(a)) * randf_range(700.0, 1100.0))
		ln.position = center
		ln.material = cm
		ln.scale = Vector2(0.05, 0.05)
		lay_fx.add_child(ln)
		var tw := ln.create_tween()
		tw.tween_property(ln, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(ln, "width", 0.0, 0.4)
		tw.tween_callback(ln.queue_free)

## 地面焦痕：跟著背景一起捲動
func scorch(pos: Vector2, sz: float) -> void:
	if lay_mid == null:
		return
	var sp := Sprite2D.new()
	sp.texture = Game.tex("dot")
	sp.modulate = Color(0.05, 0.03, 0.02, 0.45)
	sp.scale = Vector2.ONE * sz / 16.0
	sp.position = pos - Vector2(lay_mid.position.x, 0)
	sp.set_meta("decal", true)
	lay_mid.add_child(sp)
	var glow := Sprite2D.new()
	glow.texture = Game.tex("dot")
	glow.modulate = Color(1.0, 0.5, 0.15, 0.6)
	glow.scale = Vector2(0.5, 0.5)
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = cm
	sp.add_child(glow)
	var tw := sp.create_tween()
	tw.tween_property(glow, "modulate:a", 0.0, 1.6)
	tw.tween_interval(2.5)
	tw.tween_property(sp, "modulate:a", 0.0, 1.5)
	tw.tween_callback(sp.queue_free)

func clear_enemy_bullets(score_each: int) -> void:
	for b in ebullets:
		score += score_each
		b.queue_free()
	ebullets.clear()
	hud.refresh()

func damage_all(dmg: float, boss_frac: float) -> void:
	if guest:
		return
	for e in enemies:
		if not e.dead and e.position.y > -40 and e.damage(dmg):
			_enemy_killed(e)
	if boss and state == "boss":
		if boss.damage(boss.max_hp * boss_frac):
			_boss_killed()
		else:
			hud.set_boss_hp(boss.hp / boss.max_hp)
	hud.refresh()

# SF-02 OVERDRIVE 的貫穿光束：每秒持續傷害
func beam_damage(x: float, half_w: float, y_max: float, d: float) -> void:
	if guest:
		return
	for e in enemies:
		if not e.dead and e.position.y < y_max and absf(e.position.x - x) < half_w + e.radius:
			if e.damage(70.0 * d):
				_enemy_killed(e)
	for i in range(ebullets.size() - 1, -1, -1):
		var b = ebullets[i]
		if b.position.y < y_max and absf(b.position.x - x) < half_w:
			b.queue_free()
			ebullets.remove_at(i)
	if boss and state == "boss" and absf(boss.position.x - x) < boss.half_w:
		if boss.damage(boss.max_hp * 0.018 * d):
			_boss_killed()
		else:
			hud.set_boss_hp(boss.hp / boss.max_hp)

# SF-04 星陣：範圍內敵彈化為星光分數
func convert_bullets(pos: Vector2, r: float) -> void:
	for i in range(ebullets.size() - 1, -1, -1):
		var b = ebullets[i]
		if b.position.distance_to(pos) < r:
			score += 20
			_spark(b.position)
			b.queue_free()
			ebullets.remove_at(i)

func nearest_target(pos: Vector2):
	var best = null
	var bd := 1e9
	for e in enemies:
		if e.dead or e.position.y < -20:
			continue
		var dd := pos.distance_squared_to(e.position)
		if dd < bd:
			bd = dd
			best = e
	if boss and state == "boss" and not boss.entering:
		var db := pos.distance_squared_to(boss.position) * 0.8
		if db < bd:
			best = boss
	return best

func use_shield() -> void:
	if state in ["clear", "dead"]:
		return
	if player.use_shield():
		hud.refresh()
		if coop:
			coop.send({"t": "shield"})

# ---------- 道具 ----------
func drop(kind: String, pos: Vector2) -> void:
	var p = PickupScript.new()
	p.setup(kind, pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20)))
	if magnet_all:
		p.magnet_range = 2000.0
	lay_pick.add_child(p)
	pickups.append(p)

func _update_pickups(d: float) -> void:
	if guest:
		return   # 加入方的道具照房主同步
	var magnet: bool = state in ["boss_dying", "clear"]
	for i in range(pickups.size() - 1, -1, -1):
		var p = pickups[i]
		# 道具飛向誰：MANDY 優先，否則飛向比較近的人
		var tp: Vector2 = player.position
		if not mates.is_empty():
			# 先找活著的 MANDY，沒有就找最近的人
			var best = player if player.alive else null
			var bscore := INF
			for c in [player] + mates:
				if not c.alive:
					continue
				var sc: float = p.position.distance_squared_to(c.position) - (1e8 if c.pilot_id == "mandy" else 0.0)
				if sc < bscore:
					bscore = sc
					best = c
			if best:
				tp = best.position
		p.tick(d, tp, magnet or magnet_all or p.kind == "coin")
		if player.alive and p.position.distance_to(player.position) < 56.0:
			_collect(p.kind)
			if coop and p.kind == "coin":
				coop.send({"t": "coin"})   # 金幣兩人都拿得到
			p.dead = true
		else:
			for mt in mates:
				if mt.alive and p.position.distance_to(mt.position) < 56.0:
					if p.kind == "coin":
						_collect("coin")
						coop.send({"t": "coin"})
					else:
						coop.send({"t": "get", "k": p.kind, "to": mt.slot})
						Game.sfx("sfx_10_pickup_pow", -10, 0.1)
					p.dead = true
					break
		if p.dead:
			p.queue_free()
			pickups.remove_at(i)

func _collect(kind: String) -> void:
	match kind:
		"pow":
			if player.power < 5:
				player.power += 1
				hud.pow_popup(true)
			else:
				score += 1000
			hud.set_expr("smiling", 1.0)
			Game.sfx("sfx_10_pickup_pow", -2, 0.04, player.position)
		"shield":
			player.shields = mini(3, player.shields + 1)
			Game.sfx("sfx_15_ui_upgrade", -4)
		"hp":
			if player.hp < player.max_hp:
				player.hp += 1
			else:
				score += 500
			Game.sfx("sfx_12_pickup_hp", -4, 0.04, player.position)
		"coin":
			coins_run += 10
			score += 50
			Game.sfx("sfx_11_pickup_coin", -12, 0.06, player.position)
	hud.refresh()

# ---------- 特效 ----------
func explode(pos: Vector2, sc := 1.0, sound := "sfx_08_explosion_small") -> void:
	flash_light(pos, Color(1.0, 0.62, 0.3), 0.7 + 0.35 * sc, 1.0 + 0.9 * sc, 0.35 + 0.12 * sc)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Game.explosion_frames
	a.position = pos
	a.scale = Vector2(sc, sc)
	a.rotation = randf() * TAU
	lay_fx.add_child(a)
	a.play("boom")
	a.animation_finished.connect(a.queue_free)
	var p := CPUParticles2D.new()
	p.texture = Game.tex("spark")
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = int(10 + sc * 6)
	p.lifetime = 0.6
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 120.0 * sc
	p.initial_velocity_max = 380.0 * sc
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.45
	p.damping_min = 200.0
	p.damping_max = 400.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.9, 0.6, 1))
	g.set_color(1, Color(1, 0.3, 0.0, 0))
	p.color_ramp = g
	p.emitting = true
	lay_fx.add_child(p)
	get_tree().create_timer(1.0, false).timeout.connect(p.queue_free)
	Game.sfx(sound, -6 if sc < 2.0 else 0, 0.05, pos)

func _spark(pos: Vector2) -> void:
	if lay_fx.get_child_count() > 80:
		return
	var s := Sprite2D.new()
	s.texture = Game.tex("spark")
	s.position = pos
	s.scale = Vector2(0.5, 0.5)
	lay_fx.add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2(0.9, 0.9), 0.12)
	tw.tween_property(s, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(s.queue_free)

# ---------- 結算 ----------
func _commit() -> void:
	Game.coins += coins_run - coins_committed
	coins_committed = coins_run
	Game.high_score = maxi(Game.high_score, score)
	Game.save()

func progress_pct() -> int:
	if boss:
		return 80 + int(20.0 * (1.0 - boss.hp / boss.max_hp))
	if state == "warning":
		return 80
	return int(80.0 * ev_i / maxf(1, events.size()))

func _finish(win: bool) -> void:
	if state == "clear" or (state == "dead" and win):
		return
	_set_state("clear" if win else "dead")
	var stars := 3 if hp_lost <= 1 else (2 if hp_lost <= 3 else 1)
	var kill_pct := int(100.0 * kills / maxf(1, spawned))
	if win:
		if not mates.is_empty():
			var hps: int = player.hp
			for mt in mates:
				hps += mt.hp
			score += hps * 1000   # 連線：全員剩餘血量一起算（每台算出來一樣）
		else:
			score += player.hp * 2000
		Game.play_bgm("bgm_06_victory_jingle", false)
		Game.unlocked = maxi(Game.unlocked, mini(stage_index + 2, Game.STAGES.size()))
		Game.stars[str(stage_index)] = maxi(int(Game.stars.get(str(stage_index), 0)), stars)
	else:
		Game.play_bgm("bgm_07_gameover_jingle", false)
	_commit()
	hud.refresh()
	var rank := "C"
	if stars == 3 and kill_pct >= 80 and continues == 0: rank = "S"
	elif stars == 3 or (stars == 2 and kill_pct >= 70): rank = "A"
	elif stars == 2: rank = "B"
	var stats := {"score": score, "time": play_time, "stars": stars, "kill_pct": kill_pct,
		"coins": coins_run, "rank": rank, "progress": progress_pct()}
	if win:
		hud.show_clear(stats)
	else:
		hud.show_failed(stats)
	if Game.autotest > 0:
		get_tree().create_timer(2.5, true, false, true).timeout.connect(func():
			await _shot("5_result")
			get_tree().quit())

# CONTINUE：原地復活、滿血
func continue_game() -> void:
	continues += 1
	player.alive = true
	player.visible = true
	player.hp = player.max_hp
	player.invuln = 3.0
	player.ults = maxi(player.ults, 1)
	clear_enemy_bullets(0)
	clear_beams()
	_set_state(death_prev)
	Game.play_bgm("bgm_05_boss_battle" if boss else ("bgm_03_stage_01_05" if stage_index < 5 else "bgm_04_stage_06_10"))
	hud.refresh()

# ---------- 觸控 / 鍵盤 ----------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenDrag and player.alive and state != "intro":
		player.position += ev.relative * 1.3
		player.clamp_pos()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_X, KEY_J: use_ult()
			KEY_C, KEY_K: use_shield()
			KEY_P, KEY_ESCAPE: hud.set_paused(not get_tree().paused)

# ---------- 自動測試 ----------
func _autopilot(d: float) -> void:
	if not player.alive:
		return
	if state == "warning":
		for k in [["w1_alarm", 0.6], ["w2_alarm", 1.0]]:
			if state_t > k[1] and not shots_taken.has(k[0]):
				shots_taken[k[0]] = true
				_shot(k[0])
	var tx := 360.0 + sin(play_time * 0.9) * 220.0
	if boss:
		tx = boss.position.x + sin(play_time * 2.0) * 60.0
	if not mates.is_empty():
		# 連線測試：1P（第一位加入方）第 12 秒故意倒下，其他人飛過去救；定時截圖
		if guest and my_slot == 1 and play_time > 12.0 and not shots_taken.has("_down"):
			shots_taken["_down"] = true
			player.hp = 1
			Game.autotest_die = true
			_player_hit()
			Game.autotest_die = false
		for mt in mates:
			if mt.down:
				player.position = player.position.move_toward(mt.position + Vector2(0, 30), 500.0 * d)
				tx = player.position.x
				break
		for k in [["c1", 9.0], ["c2_down", 13.5], ["c3_rescue", 16.5], ["c4", 30.0]]:
			if play_time > k[1] and not shots_taken.has(k[0]):
				shots_taken[k[0]] = true
				_shot(k[0])
		if state == "boss" and state_t > 6.0 and not shots_taken.has("c5_boss"):
			shots_taken["c5_boss"] = true
			_shot("c5_boss")
	player.position.x = move_toward(player.position.x, tx, 400.0 * d)
	if state != "intro":
		player.position.y = move_toward(player.position.y, Game.H - 280.0, 300.0 * d)
	if Game.autotest_die:
		player.position = player.position.move_toward(Vector2(360, 600), 300.0 * d)
	if Game.autotest_ship:
		player.power = 5
		if state == "play":
			for k in [["s1_weapon", 7.0], ["s2_weapon", 9.5]]:
				if wave_t > k[1] and not shots_taken.has(k[0]):
					shots_taken[k[0]] = true
					_shot(k[0])
			if wave_t > 11.0 and player.can_ult() and not shots_taken.has("ult_used"):
				shots_taken["ult_used"] = true
				use_ult()
				for k in [0.05, 0.4, 0.8, 1.6, 2.1, 3.2]:
					var nm := "s3_ult_%.1f" % k
					get_tree().create_timer(k, false).timeout.connect(func(): _shot(nm))
			if wave_t > 16.0:
				print("SHIPTEST %s %s score=%d kills=%d hp=%d ults=%d absorbed=%d" % [Game.ship, Game.pilot, score, kills, player.hp, player.ults, player.absorbed])
				get_tree().quit()
		return
	if not Game.autotest_boss and player.can_ult() and ((state == "boss" and state_t > 4.0) or (state == "play" and wave_t > 20.0 and enemies.size() >= 5)):
		use_ult()
		if not shots_taken.has("ult"):
			shots_taken["ult"] = true
			get_tree().create_timer(1.2, false).timeout.connect(func(): _shot("ult"))
	if Game.autotest_gif:
		var gt := -1.0
		if state == "warning" and state_t > 2.7: gt = state_t - 2.7
		elif state == "boss": gt = 1.8 + state_t
		elif state == "boss_dying": gt = 100.0 + state_t
		if gt >= 0.0:
			var k := int(gt / 0.1)
			if not shots_taken.has(k):
				shots_taken[k] = true
				_gif_frame("%05d" % (int(gt * 10.0)))
		if state == "boss" and state_t > 7.0 and boss:
			boss.hp = 1.0
		if state == "boss_dying" and state_t > 2.3:
			get_tree().quit()
		return
	if Game.autotest_boss:
		if state == "boss":
			for k in [3.5, 7.8, 12.0, 16.2]:
				var nm := "b%04.1f" % k
				if state_t > k and not shots_taken.has(nm):
					shots_taken[nm] = true
					_shot(nm)
			if state_t > 17.0:
				get_tree().quit()
		return
	var marks := {"1_waves": state == "play" and wave_t > 6.0,
		"2_mid": state == "play" and _miniboss_alive() and wave_t > 36.0,
		"3_warning": state == "warning" and state_t > 1.6,
		"4_boss": state == "boss" and state_t > 7.0}
	for k in marks:
		if marks[k] and not shots_taken.has(k):
			shots_taken[k] = true
			_shot(k)

func _gif_frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/tmp/sb_gif")
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2)
	img.save_jpg("/tmp/sb_gif/%s.jpg" % name, 0.85)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/tmp/sb_shots")
	var pre := ("%s%d_" % [Game.coop.role, my_slot]) if not Game.coop.is_empty() else ""
	get_viewport().get_texture().get_image().save_png("/tmp/sb_shots/%s%s_stage%02d.png" % [pre, name, stage_index + 1])
	print("SHOT ", name, " score=", score, " kills=", kills, "/", spawned, " power=", player.power, " t=", play_time)


# ================= 新戰機 SF-05～08 共用 =================
var poisons: Array = []   # [目標, 每秒傷害, 剩餘秒數]

# 對敵人或魔王造成傷害（處理擊破與血條）
func hurt(tg, dmg: float) -> void:
	if tg == null or not is_instance_valid(tg) or guest:
		return
	if tg == boss:
		if state != "boss":
			return
		if boss.damage(dmg):
			_boss_killed()
		else:
			hud.set_boss_hp(boss.hp / boss.max_hp)
	elif tg.get_script() == BossScript:
		return   # 已經打倒的魔王（毒、連鎖閃電還掛著）不再結算
	elif not tg.dead:
		if tg.damage(dmg):
			_enemy_killed(tg)

func _on_hit_fx(b, tg) -> void:
	if b.chain > 0:
		chain_lightning(b.position, tg, b.chain, b.dmg * 0.8)
	if b.poison > 0.0:
		add_poison(tg, b.poison)

# 附近的敵人（由近到遠）
func targets_near(pos: Vector2, r: float, exclude: Array = []) -> Array:
	var out: Array = []
	for e in enemies:
		if not e.dead and e.position.y > -20 and not exclude.has(e) and e.position.distance_to(pos) < r + e.radius:
			out.append(e)
	out.sort_custom(func(a, b): return a.position.distance_squared_to(pos) < b.position.distance_squared_to(pos))
	return out

# 閃電特效：鋸齒線，0.18 秒淡出
func lightning(a: Vector2, b: Vector2, col := Color(0.65, 0.85, 1.0), w := 5.0) -> void:
	var ln := Line2D.new()
	ln.width = w
	ln.default_color = col
	ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ln.end_cap_mode = Line2D.LINE_CAP_ROUND
	var n := maxi(3, int(a.distance_to(b) / 26.0))
	var perp := (b - a).normalized().orthogonal()
	for k in n + 1:
		var f := float(k) / n
		var j := 0.0 if k == 0 or k == n else randf_range(-14, 14)
		ln.add_point(a.lerp(b, f) + perp * j)
	var core := ln.duplicate() as Line2D
	core.width = w * 0.35
	core.default_color = Color(1, 1, 1, 0.95)
	ln.add_child(core)
	lay_fx.add_child(ln)
	flash_light(b, col, 0.8, 1.3, 0.2)
	var tw := ln.create_tween()
	tw.tween_property(ln, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ln.queue_free)

func chain_lightning(from: Vector2, first, n: int, dmg: float) -> void:
	var done: Array = [first]
	var p := from
	for k in n:
		var cand := targets_near(p, 230.0, done)
		if cand.is_empty():
			break
		var e = cand[0]
		lightning(p, e.position, Color(1.0, 0.9, 0.35))
		done.append(e)
		p = e.position
		hurt(e, dmg)

func add_poison(tg, dps: float) -> void:
	var stacks := 0
	for pz in poisons:
		if pz[0] == tg:
			stacks += 1
			if pz[2] < 1.5:
				pz[2] = 3.0  # 舊的層數一併續滿
	if stacks < 6:
		poisons.append([tg, dps, 3.0])

func _update_poison(d: float) -> void:
	for i in range(poisons.size() - 1, -1, -1):
		var pz: Array = poisons[i]
		var tg = pz[0]
		pz[2] -= d
		if pz[2] <= 0.0 or not is_instance_valid(tg) or (tg != boss and (tg.dead or tg.get_script() == BossScript)):
			poisons.remove_at(i)
			continue
		var dps: float = pz[1]
		if tg == boss:
			dps *= 2.5
		hurt(tg, dps * d)
		if randf() < 4.0 * d:
			var s := Sprite2D.new()
			s.texture = Game.tex("spark")
			s.modulate = Color(0.45, 1.0, 0.3, 0.8)
			s.scale = Vector2(0.25, 0.25)
			s.position = tg.position + Vector2(randf_range(-30, 30), randf_range(-20, 20))
			lay_fx.add_child(s)
			var tw := s.create_tween().set_parallel()
			tw.tween_property(s, "position:y", s.position.y - 40.0, 0.5)
			tw.tween_property(s, "modulate:a", 0.0, 0.5)
			tw.chain().tween_callback(s.queue_free)

# SF-08 重力彈：吸掉半徑內的敵彈
func _gravity_eat(pos: Vector2, r: float) -> void:
	for i in range(ebullets.size() - 1, -1, -1):
		var b = ebullets[i]
		if b.position.distance_to(pos) < r:
			score += 10
			b.queue_free()
			ebullets.remove_at(i)

func remove_ebullet(i: int) -> void:
	ebullets[i].queue_free()
	ebullets.remove_at(i)

# 斬擊特效（SF-06 絕招）
func slash_fx() -> void:
	for k in 5:
		var ln := Line2D.new()
		ln.width = 18.0
		ln.default_color = Color(0.6, 1.0, 0.5, 0.95) if k % 2 == 0 else Color(1, 1, 1, 0.95)
		var y0 := randf_range(0.1, 0.8) * Game.H
		ln.add_point(Vector2(-60, y0))
		ln.add_point(Vector2(780, y0 + randf_range(-380, 380)))
		ln.scale = Vector2(0.01, 1)
		lay_fx.add_child(ln)
		var tw := ln.create_tween()
		tw.tween_interval(k * 0.06)
		tw.tween_property(ln, "scale:x", 1.0, 0.08)
		tw.tween_property(ln, "width", 0.0, 0.3)
		tw.tween_callback(ln.queue_free)


# ================= 立體感：投影、視差粒子、光照 =================
func add_shadow(src: Sprite2D, h: float) -> void:
	if lay_shadow == null:
		return
	var sh := preload("res://scripts/shadow.gd").new()
	sh.src = src
	sh.h = h
	lay_shadow.add_child(sh)

func _dust(amount: int, speed: float, sc0: float, sc1: float, col: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Game.tex("spark")
	p.amount = amount
	p.lifetime = (Game.H + 200.0) / speed
	p.preprocess = p.lifetime
	p.position = Vector2(360, -60)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(400, 10)
	p.direction = Vector2.DOWN
	p.spread = 0.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.85
	p.initial_velocity_max = speed * 1.15
	p.scale_amount_min = sc0
	p.scale_amount_max = sc1
	p.color = col
	return p

# 中景：小碎屑，比背景快
func _add_dust() -> void:
	var c: Color = bg_base.lightened(0.5)
	dust_mid = _dust(22, 520.0, 0.18, 0.4, Color(c.r, c.g, c.b, 0.35))
	add_child(dust_mid)

# ── 地圖景深 ──
# 遠：背景圖 ＞ 雲影（慢慢飄過地面的大片陰影）＞ 中景漂流物（小、暗、有投影，在敵機下面）
# 近：前景物件（大、模糊、很快，經過玩家附近會自動變透明）＞ 暗角
func _add_foreground() -> void:
	lay_fg = Node2D.new()
	add_child(lay_fg)
	for k in ["a", "b"]:
		var path := "res://assets/fg/fg_s%02d_%s.png" % [stage_index + 1, k]
		if ResourceLoader.exists(path):
			fg_tex.append(load(path))
			fg_blur.append(load(path.replace(".png", "_blur.png")))

func _add_cloud_shadows() -> void:
	var n := FastNoiseLite.new()
	n.seed = 77 + stage_index
	n.frequency = 0.012
	n.fractal_octaves = 3
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.noise = n
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 1))
	g.set_color(1, Color(0, 0, 0, 0))
	g.set_offset(0, 0.32)
	g.set_offset(1, 0.6)
	nt.color_ramp = g
	clouds = Sprite2D.new()
	clouds.texture = nt
	clouds.centered = false
	clouds.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clouds.region_enabled = true
	clouds.scale = Vector2(4, 4)
	clouds.region_rect = Rect2(0, 0, 200, Game.H / 4.0 + 10)
	clouds.position = Vector2(-20, 0)
	clouds.modulate = Color(1, 1, 1, 0.24)
	add_child(clouds)

func _add_vignette() -> void:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.55))
	g.set_offset(0, 0.55)
	gt.gradient = g
	gt.width = 128
	gt.height = 128
	var v := Sprite2D.new()
	v.texture = gt
	v.centered = false
	v.scale = Vector2(720.0 / 128.0, Game.H / 128.0)
	add_child(v)

func _update_foreground(d: float) -> void:
	if clouds:
		clouds.region_rect.position.y -= 34.0 * d
		clouds.position.x = -20.0 + bg_shift * 1.5
	var slow := 1.0 if state != "boss" else 0.7
	lay_mid.position.x = bg_shift * 1.6
	for c in lay_mid.get_children():
		if c.has_meta("decal"):
			c.position.y += 95.0 * d
			if c.position.y > Game.H + 200.0:
				c.queue_free()
	if fg_tex.is_empty():
		return
	lay_fg.position.x = bg_shift * 7.0
	for c in lay_fg.get_children():
		c.position.y += c.get_meta("sp") * slow * d
		c.rotation += c.get_meta("spin") * d
		# 經過玩家附近變透明，不擋視線
		var near: bool = (c.global_position - player.global_position).length() < float(c.get_meta("r"))
		var a0: float = c.get_meta("a")
		c.modulate.a = move_toward(c.modulate.a, a0 * (0.35 if near else 1.0), 3.0 * d)
		if c.position.y > Game.H + 900.0:
			c.queue_free()
	for c in lay_mid.get_children():
		if c.has_meta("decal"):
			continue
		c.position.y += c.get_meta("sp") * slow * d
		c.rotation += c.get_meta("spin") * d
		if c.position.y > Game.H + 300.0:
			c.queue_free()
	if state in ["clear", "dead", "result"]:
		return
	# 中景漂流物
	mid_t -= d
	if mid_t <= 0.0:
		mid_t = randf_range(2.2, 4.5)
		var m := Sprite2D.new()
		m.texture = fg_tex[randi() % fg_tex.size()]
		m.scale = Vector2.ONE * randf_range(150.0, 240.0) / m.texture.get_width()
		m.rotation = randf() * TAU
		m.flip_h = randf() < 0.5
		m.position = Vector2(randf_range(40.0, 680.0), -200.0)
		m.set_meta("sp", randf_range(140.0, 180.0))
		m.set_meta("spin", randf_range(-0.25, 0.25))
		m.modulate = bg_base.lerp(Color(0.62, 0.64, 0.75), 0.6)
		lay_mid.add_child(m)
		add_shadow(m, 26.0)
	# 近景：兩種 ─ 貼邊滑過（清楚）／橫越全畫面（大、模糊、極快，像鏡頭前飛過）
	fg_t -= d
	if fg_t > 0.0:
		return
	fg_t = randf_range(4.5, 8.0)
	var k := randi() % fg_tex.size()
	var sp2 := Sprite2D.new()
	if randf() < 0.45:
		sp2.texture = fg_blur[k]
		sp2.scale = Vector2.ONE * randf_range(900.0, 1200.0) / sp2.texture.get_width()
		sp2.rotation = randf_range(-0.5, 0.5) + (PI if randf() < 0.5 else 0.0)
		sp2.position = Vector2(randf_range(120.0, 600.0), -800.0)
		sp2.set_meta("sp", randf_range(620.0, 780.0))
		sp2.set_meta("a", 0.8)
		sp2.set_meta("r", 420.0)
		sp2.modulate = Color(0.55, 0.56, 0.66, 0.8)
	else:
		sp2.texture = fg_tex[k]
		sp2.scale = Vector2.ONE * randf_range(560.0, 700.0) / sp2.texture.get_width()
		var left := randf() < 0.5
		sp2.rotation = randf_range(1.15, 1.5) * (1.0 if left else -1.0) + (PI if randf() < 0.5 else 0.0)
		sp2.position = Vector2(randf_range(-80.0, 60.0) if left else randf_range(660.0, 800.0), -560.0)
		sp2.set_meta("sp", 270.0)
		sp2.set_meta("a", 0.9)
		sp2.set_meta("r", 260.0)
		sp2.modulate = Color(0.78, 0.8, 0.9, 0.9)
	sp2.flip_h = randf() < 0.5
	sp2.set_meta("spin", randf_range(-0.06, 0.06))
	lay_fg.add_child(sp2)

# 近景：大而淡的光斑，從飛機前面快速掠過（畫在所有東西上面）
func _add_near_dust() -> void:
	dust_near = _dust(5, 1500.0, 2.2, 3.6, Color(0.75, 0.85, 1.0, 0.07))
	add_child(dust_near)

## 地形閃光：只照亮背景（配合法線貼圖有明暗）
func flash_light(pos: Vector2, col: Color, energy: float, size: float, dur: float) -> void:
	if _lights >= 6:
		return
	_lights += 1
	var l := PointLight2D.new()
	l.texture = _light_tex()
	l.texture_scale = size
	l.color = col
	l.energy = energy
	l.height = 70.0
	l.range_item_cull_mask = 2
	l.blend_mode = Light2D.BLEND_MODE_ADD
	l.position = pos
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "energy", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_lights -= 1
		l.queue_free())

var _ltex: Texture2D
func _light_tex() -> Texture2D:
	if _ltex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_ltex = gt
	return _ltex

## 持續的小光源（戰機引擎、魔王核心），跟著節點走
func attach_light(node: Node2D, off: Vector2, col: Color, energy: float, size: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _light_tex()
	l.texture_scale = size
	l.color = col
	l.energy = energy
	l.height = 70.0
	l.range_item_cull_mask = 2
	l.position = off
	node.add_child(l)
	return l
