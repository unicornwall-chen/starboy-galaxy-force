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
const PATTERNS := ["fan", "ring", "spiral", "rain"]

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

func setup(st, texname: String) -> void:
	stage = st
	texture = Game.tex(texname)
	var target_w := 400.0
	var sc := minf(target_w / texture.get_width(), 420.0 / texture.get_height())
	base_scale = sc * (1.0 + 2.0 * PAD)  # 留白後放大，畫面上的大小不變
	scale = Vector2(base_scale, base_scale)
	flip_v = FLIP.get(texname, false)
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/boss.gdshader")
	var an: Dictionary = ANIM.get(texname, {})
	material.set_shader_parameter("pad", PAD)
	material.set_shader_parameter("flap_amp", an.get("flap", 0.02))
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
	half_w = texture.get_width() * sc / 2.0
	radius = minf(texture.get_width(), texture.get_height()) * sc * 0.36
	max_hp = 1000.0 + stage.L * 320.0
	hp = max_hp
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
	p.emission_rect_extents = Vector2(texture.get_width() * 0.32, texture.get_height() * 0.25)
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
		material.set_shader_parameter("flash", 0.42 if on else 0.0)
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
	if entering:
		position.y = lerpf(position.y, 260.0, 1.1 * d)
		if position.y > 250.0:
			entering = false
			t = 0.0
		return
	position.x = 360.0 + sin(t * 0.55) * (300.0 - half_w * 0.6)
	position.y = 260.0 + sin(t * 1.1) * 30.0 - recoil * 12.0
	if stage.player_dead():
		return
	if not rage and hp < max_hp * 0.5:
		rage = true
		stage.on_boss_rage()
	pat_t += d
	shot_t -= d
	var kind: String = PATTERNS[pat]
	match kind:
		"fan":
			if shot_t <= 0.0:
				shot_t = 0.6 if rage else 0.9
				_kick(1.0)
				var a: Vector2 = (stage.player.position - position).normalized()
				var n: int = 5 + stage.L / 2 + (2 if rage else 0)
				for k in n:
					var ang: float = (k - (n - 1) / 2.0) * 0.14
					stage.fire_enemy(position + Vector2(0, radius * 0.6), a.rotated(ang) * bs())
		"ring":
			if shot_t <= 0.0:
				shot_t = 0.8 if rage else 1.15
				_kick(1.0)
				var n: int = 14 + stage.L * 2 + (6 if rage else 0)
				var off := randf() * TAU
				for k in n:
					stage.fire_enemy(position, Vector2.DOWN.rotated(off + k * TAU / n) * bs() * 0.85, rage and k % 2 == 0)
		"spiral":
			if shot_t <= 0.0:
				shot_t = 0.075
				spiral_a += 0.23
				_kick(0.25)
				var arms := 3 if rage else 2
				for k in arms:
					stage.fire_enemy(position, Vector2.DOWN.rotated(spiral_a + k * TAU / arms) * bs() * 0.8)
		"rain":
			if shot_t <= 0.0:
				shot_t = 0.09 if rage else 0.13
				var x := position.x + randf_range(-half_w, half_w)
				stage.fire_enemy(Vector2(x, position.y + 40), Vector2(randf_range(-40, 40), bs() * 1.1))
				if randi() % 8 == 0:
					var a2: Vector2 = (stage.player.position - position).normalized()
					stage.fire_enemy(position, a2 * bs() * 1.2, true)
	if pat_t > 4.2:
		pat = (pat + 1) % PATTERNS.size()
		pat_t = 0.0
		shot_t = 0.6
		charge_t = 0.6  # 換招前蓄力發光，提示玩家

func damage(v: float) -> bool:
	if entering:
		return false
	hp -= v
	if flash <= 0.0:
		flash = 0.18
	return hp <= 0.0
