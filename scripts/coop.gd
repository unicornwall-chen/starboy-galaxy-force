extends Node
## 連線雙打：關卡內的同步
## 房主（host）跑完整的遊戲：出怪、子彈、魔王、道具、傷害都由房主結算，每秒 20 次把畫面狀態傳給加入方。
## 加入方（guest）只操作自己的戰機：自己被打中由自己判定（對玩家最公平），敵人與子彈照房主的狀態顯示。

const EnemyScript = preload("res://scripts/enemy.gd")
const BulletScript = preload("res://scripts/bullet.gd")

const KINDS := ["scout", "interceptor", "kamikaze", "gunship", "carrier", "miniboss"]
const BTEX := ["bullet_enemy", "bullet_enemy_big", "eb_fireball", "eb_fireball_s", "eb_rock", "eb_debris",
	"eb_plasma", "eb_ice", "eb_ice_crystal", "eb_bolt", "eb_laser_red", "eb_laser_blue", "eb_star", "eb_blade"]
const PKINDS := ["coin", "pow", "hp", "shield"]
const SEND_DT := 0.05

var stage
var host := true
var send_t := 0.0
var revive_t := 0.0
var revive_grace := 0.0
var lost := false
var known := {}          # 加入方：敵人編號 → 敵人
var ppool: Array = []    # 加入方：道具圖
var snaps := 0

func _ready() -> void:
	host = not stage.guest
	Net.message.connect(_on_msg)
	Net.status_changed.connect(_on_status)

func _exit_tree() -> void:
	if Net.message.is_connected(_on_msg):
		Net.message.disconnect(_on_msg)
	if Net.status_changed.is_connected(_on_status):
		Net.status_changed.disconnect(_on_status)

func send(m: Dictionary) -> void:
	if not lost:
		Net.send(m)

func tick(d: float) -> void:
	if lost:
		return
	revive_grace = maxf(0.0, revive_grace - d)
	send_t -= d
	if send_t <= 0.0:
		send_t += SEND_DT
		if send_t < 0.0:
			send_t = SEND_DT
		Net.send(_snapshot() if host else _pstate())
	_revive_tick(d)
	if host and stage.mate and stage.player.down and stage.mate.down:
		stage.coop_wipe()

# ================= 戰機狀態 =================
func _pstate() -> Dictionary:
	var p = stage.player
	return {"t": "p", "x": p.position.x, "y": p.position.y, "pw": p.power, "hp": p.hp, "dn": p.down}

func _apply_mate(m: Dictionary) -> void:
	var mt = stage.mate
	if mt == null:
		return
	mt.net_target = Vector2(m.x, m.y)
	mt.power = int(m.pw)
	mt.hp = int(m.hp)
	if m.dn and not mt.down and revive_grace <= 0.0:
		mt.set_down()
		stage.explode(mt.position, 2.0, "sfx_09_explosion_boss")
		stage.hud.show_center("PARTNER DOWN!\nFLY OVER TO RESCUE", 2.0, 40)
	elif not m.dn and mt.down:
		mt.revive()

# 飛到倒下的隊友身邊停 2 秒就能救起來
func _revive_tick(d: float) -> void:
	var mt = stage.mate
	if mt == null or not mt.down:
		revive_t = 0.0
		return
	if stage.player.alive and stage.player.position.distance_to(mt.position) < 90.0:
		revive_t += d
		mt.set_revive_progress(revive_t / 2.0)
		if revive_t >= 2.0:
			revive_t = 0.0
			revive_grace = 1.0
			send({"t": "revive"})
			mt.revive()
			mt.set_revive_progress(0.0)
			stage.hud.show_center("RESCUED!", 1.2, 48)
			stage.score += 3000
	elif revive_t > 0.0:
		revive_t = maxf(0.0, revive_t - d)
		mt.set_revive_progress(revive_t / 2.0)

# ================= 房主：打包畫面狀態 =================
func _snapshot() -> Dictionary:
	var s = stage
	var E := PackedByteArray()
	var live: Array = s.enemies.filter(func(e): return not e.dead)
	E.resize(live.size() * 12)
	for i in live.size():
		var e = live[i]
		var o: int = i * 12
		E.encode_u16(o, e.net_id)
		E[o + 2] = maxi(0, KINDS.find(e.kind))
		_s16(E, o + 3, e.position.x)
		_s16(E, o + 5, e.position.y)
		var v: Vector2 = _enemy_vel(e)
		_s16(E, o + 7, v.x)
		_s16(E, o + 9, v.y)
		E[o + 11] = clampi(int(e.hp / e.max_hp * 255.0), 0, 255)
	var B := PackedByteArray()
	B.resize(s.ebullets.size() * 11)
	for i in s.ebullets.size():
		var b = s.ebullets[i]
		var o: int = i * 11
		_s16(B, o, b.position.x)
		_s16(B, o + 2, b.position.y)
		_s16(B, o + 4, b.vel.x)
		_s16(B, o + 6, b.vel.y)
		B[o + 8] = b.ti
		B[o + 9] = int(fposmod(b.rotation, TAU) / TAU * 255.0) % 256
		B[o + 10] = 1 if b.slowed else 0
	var K := PackedByteArray()
	K.resize(s.pickups.size() * 5)
	for i in s.pickups.size():
		var p = s.pickups[i]
		_s16(K, i * 5, p.position.x)
		_s16(K, i * 5 + 2, p.position.y)
		K[i * 5 + 4] = maxi(0, PKINDS.find(p.kind))
	var m := {"t": "s", "p": _pstate(), "st": s.state, "sc": s.score, "k": s.kills, "sp": s.spawned,
		"E": E, "B": B, "K": K}
	if s.boss and s.state in ["warning", "boss"]:
		var bo = s.boss
		var pm := 0
		for i in bo.parts.size():
			if bo.parts[i].alive:
				pm |= 1 << i
		m["bo"] = {"x": bo.position.x, "y": bo.position.y, "hp": bo.hp, "mh": bo.max_hp, "rg": bo.rage,
			"en": bo.entering, "mv": bo.moves[bo.pat] if not bo.entering else "", "pm": pm}
	return m

# 敵人的移動速度（用前後位置估算，給加入方外插）
func _enemy_vel(e) -> Vector2:
	var last: Vector2 = e.get_meta("np", e.position)
	var v: Vector2 = (e.position - last) / SEND_DT
	e.set_meta("np", e.position)
	if v.length() > 1500.0:
		v = Vector2.ZERO
	return v

func _s16(b: PackedByteArray, o: int, v: float) -> void:
	b.encode_s16(o, clampi(int(round(v)), -32768, 32767))

func on_kill(e) -> void:
	send({"t": "kill", "id": e.net_id, "x": e.position.x, "y": e.position.y, "k": e.kind})

func on_beam(opts: Dictionary) -> void:
	var o: Dictionary = opts.duplicate()
	var fb := o.has("follow")
	o.erase("follow")
	send({"t": "beam", "o": o, "fb": fb})

func on_hit() -> void:
	if not host:
		send({"t": "hit", "x": stage.player.position.x, "y": stage.player.position.y})

func on_down() -> void:
	pass   # 倒下狀態跟著戰機狀態一起送

# ================= 加入方：套用房主的狀態 =================
func _apply_snapshot(m: Dictionary) -> void:
	snaps += 1
	var s = stage
	var lag := clampf(Net.rtt * 0.5, 0.0, 0.25)
	s.score = int(m.sc)
	s.kills = int(m.k)
	s.spawned = int(m.sp)
	_apply_mate(m.p)
	_apply_state(m.st)
	_apply_enemies(m.E, lag)
	_apply_bullets(m.B, lag)
	_apply_pickups(m.K)
	if m.has("bo"):
		_apply_boss(m.bo)
	if snaps % 4 == 0:
		s.hud.refresh()

func _apply_state(st: String) -> void:
	var s = stage
	if st == s.state:
		return
	match st:
		"play":
			if s.state == "intro":
				s._set_state("play")
		"warning":
			if s.state in ["intro", "play"]:
				s._set_state("play")
				s._start_boss_intro()
		"boss":
			if s.state == "warning" and s.boss:
				s._set_state("boss")
		"boss_dying":
			if s.state in ["boss", "warning"]:
				s.guest_boss_killed()
		"clear":
			if s.state != "clear":
				s._finish(true)
		"dead":
			s.coop_wipe()

func _apply_enemies(E: PackedByteArray, lag: float) -> void:
	var s = stage
	var seen := {}
	for i in E.size() / 12:
		var o: int = i * 12
		var id := E.decode_u16(o)
		var pos := Vector2(E.decode_s16(o + 3), E.decode_s16(o + 5))
		var vel := Vector2(E.decode_s16(o + 7), E.decode_s16(o + 9))
		seen[id] = true
		var e = known.get(id)
		if e == null or not is_instance_valid(e):
			e = EnemyScript.new()
			e.setup(s, KINDS[E[o + 2]], pos, {})
			e.puppet = true
			e.net_id = id
			s.lay_enemy.add_child(e)
			s.enemies.append(e)
			known[id] = e
		var want := pos + vel * lag
		e.position = want if e.position.distance_to(want) > 80.0 else e.position.lerp(want, 0.5)
		e.vel = vel
		var nh: float = E[o + 11] / 255.0 * e.max_hp
		if nh < e.hp - 0.01:
			e.flash = 0.18
		e.hp = nh
	for id in known.keys():
		if not seen.has(id):
			_remove_enemy(id, false)

func _remove_enemy(id: int, boom: bool) -> void:
	var e = known.get(id)
	known.erase(id)
	if e == null or not is_instance_valid(e):
		return
	if boom:
		var big: bool = e.kind in ["gunship", "carrier", "miniboss"]
		stage.explode(e.position, 2.6 if e.kind == "miniboss" else (1.8 if big else 1.1),
			"sfx_09_explosion_boss" if e.kind == "miniboss" else "sfx_08_explosion_small")
		if big:
			stage.shake = 8.0
	e.dead = true
	stage.enemies.erase(e)
	e.queue_free()

func _apply_bullets(B: PackedByteArray, lag: float) -> void:
	var s = stage
	var eb: Array = s.ebullets
	var n := B.size() / 11
	while eb.size() > n:
		eb.pop_back().queue_free()
	while eb.size() < n:
		var nb = BulletScript.new()
		nb.ti = -1
		s.lay_eb.add_child(nb)
		eb.append(nb)
	for i in n:
		var o: int = i * 11
		var b = eb[i]
		var ti: int = B[o + 8]
		if b.ti != ti:
			b.ti = ti
			var nm: String = BTEX[clampi(ti, 0, BTEX.size() - 1)]
			b.texture = Game.tex(nm)
			b.radius = 14.0 if ti == 1 else (8.0 if ti == 0 else float(s.EB_RADIUS.get(nm, 9.0)))
		var v := Vector2(B.decode_s16(o + 4), B.decode_s16(o + 6))
		b.position = Vector2(B.decode_s16(o), B.decode_s16(o + 2)) + v * lag
		b.vel = v
		b.rotation = B[o + 9] / 255.0 * TAU
		b.modulate = Color(0.8, 0.6, 1.0) if B[o + 10] & 1 else Color.WHITE
		b.life = 9.0
		b.dead = false

func _apply_pickups(K: PackedByteArray) -> void:
	var n := K.size() / 5
	while ppool.size() > n:
		ppool.pop_back().queue_free()
	while ppool.size() < n:
		var sp := Sprite2D.new()
		sp.set_meta("k", "")
		stage.lay_pick.add_child(sp)
		ppool.append(sp)
	for i in n:
		var sp: Sprite2D = ppool[i]
		var k: String = PKINDS[clampi(K[i * 5 + 4], 0, 3)]
		if sp.get_meta("k") != k:
			sp.set_meta("k", k)
			sp.texture = Game.tex("pickup_" + k)
			sp.scale = Vector2.ONE * (0.55 if k == "coin" else 0.7)
		sp.position = Vector2(K.decode_s16(i * 5), K.decode_s16(i * 5 + 2))
		sp.rotation = sin(Net.now() * 4.0 + i) * 0.15

func _apply_boss(bo: Dictionary) -> void:
	var b = stage.boss
	if b == null or not is_instance_valid(b):
		return
	b.net_pos = Vector2(bo.x, bo.y)
	if bo.hp < b.hp - 0.5:
		b.flash = 0.18
	b.max_hp = bo.mh
	b.hp = bo.hp
	b.entering = bo.en
	b.net_move = bo.mv
	if bo.rg and not b.rage:
		b.rage = true
		stage.on_boss_rage()
	for i in b.parts.size():
		var pt: Dictionary = b.parts[i]
		if pt.alive and not (int(bo.pm) >> i) & 1:
			var at: Vector2 = b.position + pt.off
			b.kill_part(pt)
			stage.explode(at, 1.6, "sfx_09_explosion_boss")
	if stage.state == "boss":
		stage.hud.set_boss_hp(b.hp / b.max_hp)

# ================= 訊息 =================
func _on_msg(m: Dictionary) -> void:
	var s = stage
	match m.get("t", ""):
		"s":
			if not host:
				_apply_snapshot(m)
		"p":
			if host:
				_apply_mate(m)
		"ult":
			if s.mate and s.mate.alive:
				s.mate.ults = maxi(s.mate.ults, 1)
				s.mate.use_ult()
		"shield":
			if s.mate and s.mate.alive:
				s.mate.shields = maxi(s.mate.shields, 1)
				s.mate.use_shield()
		"hit":
			# 加入方被打中：房主把那附近的子彈收掉，免得子彈穿過去又出現
			var at := Vector2(m.x, m.y)
			for i in range(s.ebullets.size() - 1, -1, -1):
				if s.ebullets[i].position.distance_to(at) < 50.0:
					s.remove_ebullet(i)
		"kill":
			if known.has(int(m.id)):
				_remove_enemy(int(m.id), true)
			else:
				s.explode(Vector2(m.x, m.y), 1.1)
		"beam":
			var o: Dictionary = m.o
			if m.fb:
				if s.boss == null:
					return
				o["follow"] = s.boss
			s.add_beam(o)
		"coin":
			s._collect("coin")
		"get":
			s._collect(m.k)
		"revive":
			if s.player.down:
				s.player.revive()
				revive_grace = 1.0
				s.hud.show_center("RESCUED!", 1.2, 48)
				s.hud.refresh()

func _on_status(st: String) -> void:
	if lost or st in ["connected", "opening", "waiting", "connecting"]:
		return
	lost = true
	var s = stage
	if host:
		if s.mate:
			s.mate.queue_free()
			s.mate = null
		s.hud.show_center("PARTNER DISCONNECTED\nPLAYING SOLO", 2.5, 38)
		if s.player.down:
			s.coop_wipe()
	else:
		s.hud.show_center("HOST DISCONNECTED", 3.0, 44)
		get_tree().create_timer(3.0, false).timeout.connect(func():
			if is_instance_valid(s) and s.state not in ["clear", "dead"]:
				s.main.goto_title())
