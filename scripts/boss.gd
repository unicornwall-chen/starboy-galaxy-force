extends Sprite2D
## 頭目：共用 4 種彈幕模組（扇形瞄準 / 環形 / 螺旋 / 彈雨），依關卡等級加強
## 血量剩 50% 進入狂暴：射速加快、彈數增加

# 魔王方向表：true = 上下翻轉（讓機頭朝下對著玩家）；false = 照原圖方向
# 要改哪一隻，只要改這裡的 true / false
const FLIP := {
	"boss_01_iron_vulture": true,
	"boss_02_asteroid_crusher": true,
	"boss_03_void_leviathan": false,
	"boss_04_frost_valkyrie": true,
	"boss_05_inferno_phoenix": true,
	"boss_06_gemini_dreadnought": false,
	"boss_07_tempest_carrier": false,
	"boss_08_phantom_eye": false,
	"boss_09_judgment_bastion": false,
	"boss_10_emperor_omega": false,
}
# 魔王程式動態參數：flap 拍翅幅度、spd 拍翅速度、swirl 扭動、glow 發光脈動
const ANIM := {
	"boss_01_iron_vulture": {"flap": 0.025, "spd": 3.0, "swirl": 0.0, "glow": 0.6},
	"boss_02_asteroid_crusher": {"flap": 0.04, "spd": 4.5, "swirl": 0.0, "glow": 0.8},
	"boss_03_void_leviathan": {"flap": 0.035, "spd": 2.6, "swirl": 0.0, "glow": 0.7},
	"boss_04_frost_valkyrie": {"flap": 0.04, "spd": 3.2, "swirl": 0.0, "glow": 0.6},
	"boss_05_inferno_phoenix": {"flap": 0.08, "spd": 4.0, "swirl": 0.0, "glow": 0.9},
	"boss_06_gemini_dreadnought": {"flap": 0.02, "spd": 2.0, "swirl": 0.0, "glow": 0.9},
	"boss_07_tempest_carrier": {"flap": 0.0, "spd": 0.0, "swirl": 0.05, "glow": 1.0},
	"boss_08_phantom_eye": {"flap": 0.0, "spd": 0.0, "swirl": 0.14, "glow": 0.9},
	"boss_09_judgment_bastion": {"flap": 0.012, "spd": 2.0, "swirl": 0.0, "glow": 0.8},
	"boss_10_emperor_omega": {"flap": 0.055, "spd": 2.4, "swirl": 0.0, "glow": 0.8},
}
const PAD := 0.08
# 有拆件圖的魔王：用骨架動畫（零件分開、各自會動）
const RIGS := {
	"boss_01_iron_vulture": preload("res://scripts/rigs/boss01_rig.gd"),
	"boss_02_asteroid_crusher": preload("res://scripts/rigs/boss02_rig.gd"),
	"boss_03_void_leviathan": preload("res://scripts/rigs/boss03_rig.gd"),
	"boss_04_frost_valkyrie": preload("res://scripts/rigs/boss04_rig.gd"),
	"boss_05_inferno_phoenix": preload("res://scripts/rigs/boss05_rig.gd"),
	"boss_06_gemini_dreadnought": preload("res://scripts/rigs/boss06_rig.gd"),
	"boss_07_tempest_carrier": preload("res://scripts/rigs/boss07_rig.gd"),
	"boss_08_phantom_eye": preload("res://scripts/rigs/boss08_rig.gd"),
	"boss_09_judgment_bastion": preload("res://scripts/rigs/boss09_rig.gd"),
	"boss_10_emperor_omega": preload("res://scripts/rigs/boss10_rig.gd"),
}
const PATTERNS := ["fan", "ring", "spiral", "rain"]
# 各魔王招式輪替表（依設計總表的 Signature Attack；前兩招是專屬武裝）
const MOVES := {
	"boss_01_iron_vulture": ["fireball_fan", "fireball_burst", "fan", "ring"],
	"boss_02_asteroid_crusher": ["pincer_laser", "rock_split", "fan", "rain"],
	"boss_03_void_leviathan": ["void_rings", "plasma_spiral", "fan", "ring"],
	"boss_04_frost_valkyrie": ["frost_beams", "ice_burst", "fan", "rain"],
	"boss_05_inferno_phoenix": ["flame_wings", "flame_rain", "fireball_fan", "spiral"],
	"boss_06_gemini_dreadnought": ["crossfire", "twin_lasers", "fan", "ring"],
	"boss_07_tempest_carrier": ["lightning_wave", "storm_bolts", "drones", "ring"],
	"boss_08_phantom_eye": ["gravity", "eye_volley", "spiral", "ring"],
	"boss_09_judgment_bastion": ["judgment_beam", "turret_volley", "rain", "fan"],
	"boss_10_emperor_omega": ["star_spiral", "blade_slash", "star_burst", "fan"],
}
# 可破壞部位（相對魔王中心的位置，以魔王顯示寬度的比例表示）
const PARTS := {
	"boss_08_phantom_eye": [[-0.78, -0.35], [0.78, -0.35], [-0.92, 0.2], [0.92, 0.2], [-0.55, 0.72], [0.55, 0.72]],
	"boss_09_judgment_bastion": [[-0.62, 0.1], [0.62, 0.1], [-0.4, 0.62], [0.4, 0.62]],
}

var stage
var hp := 1000.0
var max_hp := 1000.0
var radius := 120.0
var t := 0.0
var entering := true
var dead := false
var flash := 0.0
var pat := 0
var pat_t := 0.0
var shot_t := 0.0
var spiral_a := 0.0
var rage := false
var half_w := 200.0
var aura: Sprite2D
var base_scale := 1.0
var recoil := 0.0
var charge_t := 0.0
var tilt := 0.0
var last_x := 360.0
var smoke: CPUParticles2D
var fire_fx: CPUParticles2D
var moves: Array = []
var parts: Array = []      # [{off, r, hp, alive, spr}]
var sweep_a := 0.0
var seq := 0
var tex_name := ""
var content_size := Vector2.ONE
# ---- 骨架動畫 ----
var rig := {}            # 零件名稱 -> 轉軸節點
var rig_spr := {}        # 零件名稱 -> Sprite2D
var rig_dir := ""
var rig_dmg := false
var rig_flames: Array = []
var wing_open := 0.0
var breaking := false
# ---- 連線雙打：隊友端的魔王只顯示 ----
var puppet := false
var net_pos := Vector2(360, -200)
var net_move := ""

func setup(st, texname: String) -> void:
	stage = st
	tex_name = texname
	moves = MOVES.get(texname, PATTERNS)
	var has_rig := RIGS.has(texname)
	var an: Dictionary = ANIM.get(texname, {})
	if has_rig:
		content_size = RIGS[texname].CONTENT
	else:
		texture = Game.tex(texname)
		content_size = texture.get_size()
	var target_w := 400.0
	var sc := minf(target_w / content_size.x, 420.0 / content_size.y)
	base_scale = sc if has_rig else sc * (1.0 + 2.0 * PAD)  # 單張圖要留白放大，畫面上的大小不變
	scale = Vector2(base_scale, base_scale)
	flip_v = false if has_rig else FLIP.get(texname, false)
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/boss.gdshader")
	material.set_shader_parameter("pad", 0.0 if has_rig else PAD)
	material.set_shader_parameter("flap_amp", 0.0 if has_rig else an.get("flap", 0.02))
	material.set_shader_parameter("flap_speed", an.get("spd", 3.0))
	material.set_shader_parameter("swirl_amp", an.get("swirl", 0.0))
	material.set_shader_parameter("glow_amp", an.get("glow", 0.6))
	smoke = _make_emitter(Color(0.35, 0.35, 0.4, 0.8), Color(0.2, 0.2, 0.25, 0.0), 0.5, 1.2)
	fire_fx = _make_emitter(Color(1, 0.85, 0.4, 1), Color(1, 0.25, 0.0, 0.0), 0.25, 0.6)
	aura = Sprite2D.new()
	aura.texture = Game.tex("spark")
	aura.modulate = Color(0.6, 0.2, 1.0, 0.9)
	aura.scale = Vector2(8, 8) / base_scale
	aura.show_behind_parent = true
	add_child(aura)
	if has_rig:
		_build_rig(RIGS[texname])
	half_w = content_size.x * sc / 2.0
	radius = minf(content_size.x, content_size.y) * sc * 0.36
	max_hp = 1000.0 + stage.L * 320.0
	hp = max_hp
	# 有骨架的魔王：小眼睛／砲塔本身就是可以打爆的部位
	var rig_parts: Array = []
	for n in rig:
		if String(rig[n].get_meta("role")) in ["eye", "turret"]:
			rig_parts.append(n)
	for n in rig_parts:
		parts.append({"off": rig[n].position * base_scale, "r": 30.0 if String(rig[n].get_meta("role")) == "eye" else 36.0,
			"hp": max_hp * 0.06, "alive": true, "spr": rig[n], "name": n})
	for pt in ([] if not rig_parts.is_empty() else PARTS.get(texname, [])):
		var spr := Sprite2D.new()
		spr.texture = Game.tex("spark")
		spr.modulate = Color(1, 0.3, 0.5, 0.9) if texname.contains("phantom") else Color(1, 0.55, 0.1, 0.9)
		spr.scale = Vector2(0.9, 0.9)
		stage.lay_fx.add_child(spr)
		parts.append({"off": Vector2(pt[0] * half_w, pt[1] * half_w), "r": 34.0, "hp": max_hp * 0.06, "alive": true, "spr": spr})
	position = Vector2(360, -260)

# 受損時冒煙／噴火花的發射器（座標用世界座標，移動時會拖出煙軌）
func _make_emitter(c0: Color, c1: Color, s0: float, s1: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Game.tex("spark")
	p.emitting = false
	p.amount = 30
	p.lifetime = 1.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(content_size.x * 0.32, content_size.y * 0.25)
	p.direction = Vector2(0, -1)
	p.spread = 40.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = s0
	p.scale_amount_max = s1
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, c1)
	p.color_ramp = g
	add_child(p)
	return p

# ================= 骨架動畫 =================
func _build_rig(R) -> void:
	rig_dir = R.DIR
	# 噴焰在最底層（只有鋼鐵禿鷹有），接著照 ORDER 由下往上疊零件
	for fp in R.FLAMES:
		var f := Sprite2D.new()
		f.texture = load(rig_dir + "flame.png")
		f.centered = false
		f.offset = Vector2(-f.texture.get_width() / 2.0, -f.texture.get_height())
		f.position = fp
		f.flip_h = fp.x > 0  # 左右兩側互為鏡像
		f.material = material
		add_child(f)
		rig_flames.append(f)
	var k := 0
	for n in R.ORDER:
		var d: Dictionary = R.PARTS[n]
		var pv := Node2D.new()
		pv.position = d.pivot
		pv.set_meta("base", d.pivot)
		pv.set_meta("role", d.get("role", "body"))
		pv.set_meta("side", d.get("side", 0))
		pv.set_meta("ph", k * 1.7)   # 每隻腳的步伐錯開
		add_child(pv)
		var sp := Sprite2D.new()
		sp.texture = load(rig_dir + n + ".png")
		sp.centered = false
		sp.position = d.offset
		sp.material = material
		pv.add_child(sp)
		stage.add_shadow(sp, 60.0)
		rig[n] = pv
		rig_spr[n] = sp
		k += 1

func _anim_rig(d: float) -> void:
	if rig.is_empty() or breaking:
		return
	# 登場時翅膀／鰭由收折展開；之後依零件角色各自動作，狂暴時更快更大
	wing_open = move_toward(wing_open, 1.0, d * 0.7)
	var fold := (1.0 - wing_open) * 0.55
	var sp := 2.4 if not rage else 4.2
	var amp := 0.06 if not rage else 0.1
	var flap := sin(t * sp) * amp
	var core_node: Node2D = null
	for n in rig:
		var pv: Node2D = rig[n]
		var side: int = pv.get_meta("side")
		var ph: float = pv.get_meta("ph")
		match String(pv.get_meta("role")):
			"wing":
				pv.rotation = -side * (fold + flap)
			"fin":
				pv.rotation = -side * (fold * 0.6 + sin(t * sp * 1.3 + ph) * amp * 0.8)
			"cannon", "head", "turret":
				# 砲塔、頭部轉向瞄準最近的玩家（貼圖朝下 = 角度 PI/2）
				var lim := 0.3 if String(pv.get_meta("role")) == "head" else 0.6
				var want := 0.0
				if stage.player.alive or not stage.mates.is_empty():
					want = (stage.target_pos(pv.global_position) - pv.global_position).angle() - PI / 2 - rotation
				want = clampf(wrapf(want, -PI, PI), -lim, lim)
				pv.rotation = lerp_angle(pv.rotation, want, (5.0 if lim > 0.4 else 2.5) * d)
				pv.position = pv.get_meta("base") + Vector2(0, -16.0 * recoil).rotated(pv.rotation)
			"claw":
				# 大鉗子：緩慢擺動，開火時往外張
				pv.rotation = -side * (fold * 0.5 + sin(t * 1.4 + ph) * 0.07 + recoil * 0.2)
			"leg":
				# 小腳：快速划動像在爬
				pv.rotation = -side * sin(t * (7.0 if not rage else 10.0) + ph) * 0.11
			"tail":
				# 尾巴：左右甩，移動時往反方向拖
				pv.rotation = sin(t * 1.8) * 0.1 - tilt * 0.18
			"core":
				core_node = pv
			"tentacle":
				# 觸手：慢慢蠕動，各自錯開
				pv.rotation = -side * (fold * 0.5 + sin(t * 2.2 + ph) * 0.13)
			"lid":
				# 眼皮外殼：每隔幾秒眨一下
				var bl := fposmod(t + 0.3, 3.4)
				pv.scale = Vector2(1.0, 1.0 - 0.12 * maxf(0.0, sin(bl * PI / 0.35)) if bl < 0.35 else 1.0)
			"eye":
				# 小眼睛：在原位附近漂浮
				pv.position = pv.get_meta("base") + Vector2(cos(t * 2.0 + ph), sin(t * 2.6 + ph)) * 6.0
				pv.scale = Vector2.ONE * (1.0 + 0.06 * sin(t * 5.0 + ph))
			"arm":
				# 光劍手臂：緩慢擺動，攻擊時大幅揮動
				pv.rotation = -side * (sin(t * 1.2 + ph) * 0.07 + recoil * 0.35)
			"ship":
				# 雙子艦：兩艘交錯上下浮動
				pv.position = pv.get_meta("base") + Vector2(0, sin(t * 1.6 + (PI if side > 0 else 0.0)) * 3.0)
			"glow":
				# 能量橋：亮度閃爍、微微脈動
				var g := 0.82 + 0.12 * sin(t * 13.0) + randf() * 0.1
				pv.modulate = Color(g, g, g, 1.0)
				pv.scale = Vector2(1.0, 1.0 + 0.04 * sin(t * 20.0))
			"coil":
				# 特斯拉線圈：抖動、充電發亮
				pv.rotation = side * sin(t * 3.0 + ph) * 0.05
				var cg := 1.0 + 0.2 * maxf(0.0, sin(t * 7.0 + ph)) + recoil * 0.3
				pv.modulate = Color(cg, cg, cg, 1.0)
			"ring":
				# 外環：來回轉動，狂暴時轉更快
				pv.rotation = sin(t * (0.6 if not rage else 1.2)) * 0.08
	# 核心脈動、噴焰跳動
	if core_node:
		var pulse := 1.0 + 0.06 * sin(t * 5.0) + 0.12 * recoil
		core_node.scale = Vector2(pulse, pulse)
	# 噴焰跳動，並隨左右移動往反方向甩（像拖著尾焰）
	for f in rig_flames:
		f.scale = Vector2(randf_range(0.85, 1.1), randf_range(0.75, 1.3) * (1.0 + 0.25 * absf(tilt)))
		f.rotation = lerpf(f.rotation, -tilt * 0.7, 8.0 * d)
	# 血量剩一半：換上受損版零件，幾個大零件爆一下
	if not rig_dmg and hp < max_hp * 0.5:
		rig_dmg = true
		for n in rig_spr:
			rig_spr[n].texture = load(rig_dir + n + "_dmg.png")
		var boom := 0
		for n in rig:
			if String(rig[n].get_meta("role")) in ["wing", "claw", "fin", "core", "tail", "ship", "coil"] and boom < 3:
				stage.explode(rig[n].global_position, 1.6, "sfx_09_explosion_boss")
				boom += 1

# 被擊敗：零件四散飛開
func break_apart() -> void:
	if rig.is_empty():
		return
	breaking = true
	for n in rig:
		var pv: Node2D = rig[n]
		var dir: Vector2 = pv.position.normalized() if pv.position.length() > 1.0 else Vector2(0, 1)
		pv.set_meta("v", dir * randf_range(160, 320) + Vector2(0, -60))
		pv.set_meta("spin", randf_range(-3.0, 3.0))
	for f in rig_flames:
		f.visible = false

func dying_tick(d: float) -> void:
	if not breaking:
		return
	for n in rig:
		var pv: Node2D = rig[n]
		var v: Vector2 = pv.get_meta("v")
		v.y += 260.0 * d
		pv.set_meta("v", v)
		pv.position += v * d
		pv.rotation += float(pv.get_meta("spin")) * d

# 開火：機身往後頓一下、亮部閃一下
func _kick(power := 1.0) -> void:
	recoil = maxf(recoil, power)

func bs() -> float:
	return 220.0 + stage.L * 14.0

func tick(d: float) -> void:
	t += d
	# 被擊中閃爍（持續被打時會一直閃）
	if flash > 0.0:
		flash = maxf(0.0, flash - d)
		var on := flash > 0.0 and int(flash * 33.0) % 2 == 0
		material.set_shader_parameter("flash", 0.3 if on else 0.0)
	if rage:
		self_modulate = Color(1.0, 0.75 + 0.25 * sin(t * 10.0), 0.75 + 0.25 * sin(t * 10.0))
	if aura:
		var base := 1.0 if entering else 0.4
		aura.modulate.a = base * (0.75 + 0.25 * sin(t * 6.0))
		aura.scale = Vector2.ONE * (8.0 + sin(t * 3.0)) / scale.x
	# 呼吸般微微脹縮、依移動方向傾斜、開火後座力、蓄力發光
	var breathe := 1.0 + 0.025 * sin(t * 2.2)
	scale = Vector2(base_scale * breathe, base_scale * (2.0 - breathe))
	var vx := (position.x - last_x) / maxf(d, 0.001)
	last_x = position.x
	tilt = lerpf(tilt, clampf(vx / 250.0, -1.0, 1.0), 4.0 * d)
	rotation = tilt * 0.09
	recoil = maxf(0.0, recoil - d * 5.0)
	if charge_t > 0.0:
		charge_t -= d
	var ch := clampf(1.0 - charge_t / 0.6, 0.0, 1.0) if charge_t > 0.0 else 0.0
	material.set_shader_parameter("charge", maxf(ch, recoil * 0.5))
	# 血量越少，煙和火花越多
	var r := hp / max_hp
	smoke.emitting = r < 0.6
	fire_fx.emitting = r < 0.3
	smoke.amount = 30 if r > 0.3 else 50
	_update_parts()
	_anim_rig(d)
	if puppet:
		position = position.lerp(net_pos, clampf(10.0 * d, 0.0, 1.0))
		if net_move == "gravity" and stage.player.alive:
			var to: Vector2 = position - stage.player.position
			stage.player.position += to.normalized() * (110.0 if rage else 80.0) * d
			stage.player.clamp_pos()
		return
	if entering:
		position.y = lerpf(position.y, 300.0, 1.1 * d)
		if position.y > 290.0:
			entering = false
			t = 0.0
		return
	position.x = 360.0 + sin(t * 0.55) * (300.0 - half_w * 0.6)
	position.y = 300.0 + sin(t * 1.1) * 30.0 - recoil * 12.0
	if stage.player_dead():
		return
	if not rage and hp < max_hp * 0.5:
		rage = true
		stage.on_boss_rage()
	pat_t += d
	shot_t -= d
	_do_move(moves[pat], d)
	if pat_t > 4.2:
		pat = (pat + 1) % moves.size()
		seq = 0
		pat_t = 0.0
		shot_t = 0.6
		charge_t = 0.6  # 換招前蓄力發光，提示玩家

func _exit_tree() -> void:
	for pt in parts:
		if is_instance_valid(pt.spr) and not pt.has("name"):
			pt.spr.queue_free()

func _update_parts() -> void:
	for pt in parts:
		if pt.alive and pt.has("name"):
			if is_instance_valid(pt.spr):
				pt.off = pt.spr.global_position - position
		elif pt.alive:
			pt.spr.position = position + pt.off
			pt.spr.scale = Vector2.ONE * (0.8 + 0.15 * sin(t * 8.0))

func alive_parts() -> Array:
	return parts.filter(func(p): return p.alive)

func hit_part(pos: Vector2, r: float):
	if entering:
		return null
	for pt in parts:
		if pt.alive and pos.distance_to(position + pt.off) < pt.r + r:
			return pt
	return null

# 打部位：回傳 true 代表這個部位被打爆
func damage_part(pt: Dictionary, v: float) -> bool:
	pt.hp -= v
	if flash <= 0.0:
		flash = 0.18
	if pt.hp <= 0.0 and pt.alive:
		kill_part(pt)
		hp -= max_hp * 0.03
		return true
	return false

# 部位被打爆：拿掉圖（骨架零件也一併從清單移除）
func kill_part(pt: Dictionary) -> void:
	pt.alive = false
	if pt.has("name"):
		rig.erase(pt.name)
		rig_spr.erase(pt.name)
	if is_instance_valid(pt.spr):
		pt.spr.queue_free()

func aim_at(from: Vector2) -> Vector2:
	return (stage.target_pos(from) - from).normalized()

# ================= 專屬武裝 =================
func _do_move(kind: String, d: float) -> void:
	var sp := bs()
	var rg := rage
	match kind:
		# ---- 01 鋼鐵禿鷹：扇形火球 ----
		"fireball_fan":
			if shot_t <= 0.0:
				shot_t = 0.65 if rg else 0.9
				_kick(1.0)
				var a := aim_at(position)
				var n: int = 5 + stage.L / 3 + (2 if rg else 0)
				for k in n:
					stage.fire_enemy(position + Vector2(0, radius * 0.5), a.rotated((k - (n - 1) / 2.0) * 0.2) * sp * 0.8, false, "eb_fireball")
		"fireball_burst":
			if shot_t <= 0.0:
				shot_t = 1.0 if rg else 1.4
				_kick(1.0)
				for s2 in [-1, 1]:
					var o := position + Vector2(s2 * half_w * 0.5, radius * 0.3)
					stage.fire_enemy(o, aim_at(o) * sp * 0.6, false, "eb_fireball",
						{"split_t": 0.8, "split_n": 10 if rg else 8, "split_tex": "eb_fireball_s", "split_speed": sp * 0.75})
		# ---- 02 碎岩巨蟹：雙鉗雷射＋碎石 ----
		"pincer_laser":
			if shot_t <= 0.0:
				shot_t = 2.2 if rg else 2.8
				for s2 in [-1, 1]:
					stage.add_beam({"follow": self, "offset": Vector2(s2 * half_w * 0.7, radius * 0.6),
						"angle": PI / 2 - s2 * 0.55, "sweep": s2 * (0.5 if rg else 0.38), "width": 34.0,
						"warn": 0.8, "fire": 1.4, "color": Color(1, 0.45, 0.2)})
		"rock_split":
			if shot_t <= 0.0:
				shot_t = 0.9 if rg else 1.2
				_kick(1.0)
				var a := aim_at(position)
				for k in [-1, 0, 1]:
					stage.fire_enemy(position + Vector2(0, radius * 0.4), a.rotated(k * 0.35) * sp * 0.65, false, "eb_rock",
						{"spin": 3.0, "split_t": 0.85, "split_n": 6, "split_tex": "eb_debris", "split_speed": sp * 0.8})
		# ---- 03 虛空利維坦：虛空電漿環 ----
		"void_rings":
			if shot_t <= 0.0:
				shot_t = 0.7 if rg else 0.95
				_kick(0.8)
				seq += 1
				var n: int = 16 + stage.L + (6 if rg else 0)
				var off := (0.5 if seq % 2 == 0 else 0.0) * TAU / n
				for k in n:
					var v := Vector2.DOWN.rotated(off + k * TAU / n)
					stage.fire_enemy(position, v * sp * 0.35, false, "eb_plasma", {"accel": v * sp * 0.9})
		"plasma_spiral":
			if shot_t <= 0.0:
				shot_t = 0.09
				spiral_a += 0.31
				for k in (3 if rg else 2):
					var v := Vector2.DOWN.rotated(spiral_a + k * TAU / (3 if rg else 2))
					stage.fire_enemy(position, v * sp * 0.7, false, "eb_plasma", {"wave_amp": 16.0, "wave_freq": 7.0})
		# ---- 04 霜翼女武神：冰凍光束＋冰晶爆 ----
		"frost_beams":
			if shot_t <= 0.0:
				shot_t = 2.4 if rg else 3.0
				for s2 in [-1, 1]:
					stage.add_beam({"follow": self, "offset": Vector2(s2 * half_w * 0.55, radius * 0.2),
						"angle": PI / 2 + s2 * 0.75, "sweep": -s2 * (0.55 if rg else 0.42), "width": 30.0,
						"warn": 0.7, "fire": 1.6, "color": Color(0.55, 0.9, 1.0)})
				if rg:
					stage.add_beam({"follow": self, "offset": Vector2(0, radius * 0.6), "angle": PI / 2,
						"track": true, "width": 26.0, "warn": 1.0, "fire": 0.6, "color": Color(0.7, 0.95, 1.0)})
		"ice_burst":
			if shot_t <= 0.0:
				shot_t = 0.8 if rg else 1.1
				_kick(1.0)
				var a := aim_at(position)
				for k in ([-1, 1] if not rg else [-1, 0, 1]):
					stage.fire_enemy(position + Vector2(0, radius * 0.5), a.rotated(k * 0.3) * sp * 0.6, false, "eb_ice_crystal",
						{"spin": 4.0, "split_t": 0.7, "split_n": 7, "split_tex": "eb_ice", "split_speed": sp * 0.85})
		# ---- 05 煉獄火鳳：火焰羽翼 ----
		"flame_wings":
			if shot_t <= 0.0:
				shot_t = 0.05
				sweep_a += d * 2.0 + 0.05
				var sw := sin(sweep_a * 1.6) * 1.0
				for s2 in [-1, 1]:
					var o := position + Vector2(s2 * half_w * 0.85, 0)
					var v := Vector2.DOWN.rotated(s2 * (0.25 + 0.5 * sw))
					stage.fire_enemy(o, v * sp * (0.9 if rg else 0.75), false, "eb_fireball_s")
		"flame_rain":
			if shot_t <= 0.0:
				shot_t = 0.07 if rg else 0.1
				var x := position.x + randf_range(-half_w * 1.1, half_w * 1.1)
				stage.fire_enemy(Vector2(x, position.y + 20), Vector2(randf_range(-30, 30), sp * 0.25), false, "eb_fireball_s",
					{"accel": Vector2(0, sp * 0.9)})
				if randi() % 10 == 0:
					stage.fire_enemy(position, aim_at(position) * sp, false, "eb_fireball")
		# ---- 06 雙子戰神：交叉火網＋雙雷射 ----
		"crossfire":
			if shot_t <= 0.0:
				shot_t = 0.06 if rg else 0.085
				sweep_a += 0.12
				var sw := sin(sweep_a)
				stage.fire_enemy(position + Vector2(-half_w * 0.6, radius * 0.4), Vector2.DOWN.rotated(-0.55 * sw - 0.15) * sp, false, "eb_laser_red", {"face_vel": true})
				stage.fire_enemy(position + Vector2(half_w * 0.6, radius * 0.4), Vector2.DOWN.rotated(0.55 * sw + 0.15) * sp, false, "eb_laser_blue", {"face_vel": true})
		"twin_lasers":
			if shot_t <= 0.0:
				shot_t = 2.3 if rg else 3.0
				stage.add_beam({"follow": self, "offset": Vector2(-half_w * 0.6, radius * 0.5), "angle": PI / 2 + 0.45,
					"sweep": -0.6, "width": 30.0, "warn": 0.7, "fire": 1.4, "color": Color(1, 0.3, 0.35)})
				stage.add_beam({"follow": self, "offset": Vector2(half_w * 0.6, radius * 0.5), "angle": PI / 2 - 0.45,
					"sweep": 0.6, "width": 30.0, "warn": 0.7, "fire": 1.4, "color": Color(0.35, 0.6, 1.0)})
		# ---- 07 雷霆母艦：閃電波＋落雷＋無人機 ----
		"lightning_wave":
			if shot_t <= 0.0:
				shot_t = 0.8 if rg else 1.1
				_kick(0.8)
				var n: int = 12 + stage.L + (4 if rg else 0)
				var off := randf() * TAU
				for k in n:
					var v := Vector2.DOWN.rotated(off + k * TAU / n)
					stage.fire_enemy(position, v * sp * 0.7, false, "eb_bolt", {"face_vel": true, "wave_amp": 22.0, "wave_freq": 9.0})
		"storm_bolts":
			if shot_t <= 0.0:
				shot_t = 0.9 if rg else 1.2
				for k in (3 if rg else 2):
					var x := randf_range(60, 660)
					stage.add_beam({"offset": Vector2.ZERO, "position": Vector2(x, 0), "angle": PI / 2, "width": 34.0,
						"warn": 0.75, "fire": 0.35, "color": Color(0.6, 0.9, 1.0)})
				var pb: Vector2 = stage.target_pos(position)
				stage.add_beam({"position": Vector2(pb.x, 0), "angle": PI / 2, "width": 34.0,
					"warn": 0.9, "fire": 0.35, "color": Color(0.6, 0.9, 1.0)})
		"drones":
			if shot_t <= 0.0:
				shot_t = 1.6 if rg else 2.2
				_kick(0.8)
				for s2 in [-1, 1]:
					stage.spawn_enemy("kamikaze", position + Vector2(s2 * half_w * 0.6, 20))
		# ---- 08 幻影魔眼：重力牽引＋眼球齊射 ----
		"gravity":
			if stage.player.alive:
				var to: Vector2 = position - stage.player.position
				stage.player.position += to.normalized() * (110.0 if rg else 80.0) * d
				stage.player.clamp_pos()
			if shot_t <= 0.0:
				shot_t = 1.0 if rg else 1.3
				var n: int = 14 + stage.L
				var off := randf() * TAU
				for k in n:
					stage.fire_enemy(position, Vector2.DOWN.rotated(off + k * TAU / n) * sp * 0.55, false, "eb_plasma")
		"eye_volley":
			if shot_t <= 0.0:
				shot_t = 0.55 if rg else 0.8
				var eyes := alive_parts()
				if eyes.is_empty():
					stage.fire_enemy(position, aim_at(position) * sp, true)
				for e in eyes:
					var o: Vector2 = position + e.off
					stage.fire_enemy(o, aim_at(o) * sp * 0.9, false, "eb_plasma")
		# ---- 09 審判要塞：審判巨砲＋砲塔 ----
		"judgment_beam":
			if shot_t <= 0.0:
				shot_t = 3.2 if rg else 3.8
				charge_t = 1.2
				stage.add_beam({"follow": self, "offset": Vector2(0, radius * 0.5), "angle": PI / 2,
					"track": true, "width": 70.0, "warn": 1.3, "fire": 1.0, "color": Color(1, 0.85, 0.4)})
		"turret_volley":
			if shot_t <= 0.0:
				shot_t = 0.7 if rg else 1.0
				var ts := alive_parts()
				if ts.is_empty():
					stage.fire_enemy(position, aim_at(position) * sp, true)
				for tt in ts:
					var o: Vector2 = position + tt.off
					var a := aim_at(o)
					for k in [-1, 0, 1]:
						stage.fire_enemy(o, a.rotated(k * 0.12) * sp, false, "eb_fireball_s")
		# ---- 10 歐米茄：星光螺旋＋光劍斬擊 ----
		"star_spiral":
			if shot_t <= 0.0:
				shot_t = 0.08
				spiral_a += 0.21
				var arms := 5 if rg else 4
				for k in arms:
					stage.fire_enemy(position, Vector2.DOWN.rotated(spiral_a + k * TAU / arms) * sp * 0.65, false, "eb_star", {"spin": 5.0})
		"blade_slash":
			if shot_t <= 0.0:
				shot_t = 0.8 if rg else 1.1
				_kick(1.0)
				for s2 in [-1, 1]:
					var o := position + Vector2(s2 * half_w * 0.7, radius * 0.4)
					var b = stage.fire_enemy(o, aim_at(o) * sp * 0.75, false, "eb_blade", {"face_vel": true})
					if b:
						b.flip_v = true
		"star_burst":
			if shot_t <= 0.0:
				shot_t = 1.3 if rg else 1.7
				_kick(1.0)
				var n: int = 12 + stage.L
				for k in n:
					var v := Vector2.DOWN.rotated(k * TAU / n)
					stage.fire_enemy(position, v * sp * 0.6, false, "eb_star",
						{"spin": 5.0, "accel": -v * sp * 0.6, "reaim_t": 0.9, "reaim_speed": sp * 1.1})
		# ---- 共用彈幕 ----
		"fan":
			if shot_t <= 0.0:
				shot_t = 0.6 if rg else 0.9
				_kick(1.0)
				var a: Vector2 = aim_at(position)
				var n: int = 5 + stage.L / 2 + (2 if rg else 0)
				for k in n:
					stage.fire_enemy(position + Vector2(0, radius * 0.6), a.rotated((k - (n - 1) / 2.0) * 0.14) * sp)
		"ring":
			if shot_t <= 0.0:
				shot_t = 0.8 if rg else 1.15
				_kick(1.0)
				var n: int = 14 + stage.L * 2 + (6 if rg else 0)
				var off := randf() * TAU
				for k in n:
					stage.fire_enemy(position, Vector2.DOWN.rotated(off + k * TAU / n) * sp * 0.85, rg and k % 2 == 0)
		"spiral":
			if shot_t <= 0.0:
				shot_t = 0.075
				spiral_a += 0.23
				_kick(0.25)
				var arms := 3 if rg else 2
				for k in arms:
					stage.fire_enemy(position, Vector2.DOWN.rotated(spiral_a + k * TAU / arms) * sp * 0.8)
		"rain":
			if shot_t <= 0.0:
				shot_t = 0.09 if rg else 0.13
				var x := position.x + randf_range(-half_w, half_w)
				stage.fire_enemy(Vector2(x, position.y + 40), Vector2(randf_range(-40, 40), sp * 1.1))
				if randi() % 8 == 0:
					stage.fire_enemy(position, aim_at(position) * sp * 1.2, true)

func damage(v: float) -> bool:
	if entering:
		return false
	hp -= v
	if flash <= 0.0:
		flash = 0.18
	return hp <= 0.0
