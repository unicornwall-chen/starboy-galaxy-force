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

func setup(st, texname: String) -> void:
	stage = st
	texture = Game.tex(texname)
	var target_w := 400.0
	var sc := minf(target_w / texture.get_width(), 420.0 / texture.get_height())
	scale = Vector2(sc, sc)
	flip_v = FLIP.get(texname, false)
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/hitflash.gdshader")
	aura = Sprite2D.new()
	aura.texture = Game.tex("spark")
	aura.modulate = Color(0.6, 0.2, 1.0, 0.9)
	aura.scale = Vector2(8, 8) / sc
	aura.show_behind_parent = true
	add_child(aura)
	half_w = texture.get_width() * sc / 2.0
	radius = minf(texture.get_width(), texture.get_height()) * sc * 0.36
	max_hp = 1000.0 + stage.L * 320.0
	hp = max_hp
	position = Vector2(360, -260)

func bs() -> float:
	return 220.0 + stage.L * 14.0

func tick(d: float) -> void:
	t += d
	# 被擊中閃爍（持續被打時會一直閃）
	if flash > 0.0:
		flash = maxf(0.0, flash - d)
		var on := flash > 0.0 and int(flash * 33.0) % 2 == 0
		material.set_shader_parameter("flash", 0.6 if on else 0.0)
	if rage:
		self_modulate = Color(1.0, 0.75 + 0.25 * sin(t * 10.0), 0.75 + 0.25 * sin(t * 10.0))
	if aura:
		var base := 1.0 if entering else 0.4
		aura.modulate.a = base * (0.75 + 0.25 * sin(t * 6.0))
		aura.scale = Vector2.ONE * (8.0 + sin(t * 3.0)) / scale.x
	if entering:
		position.y = lerpf(position.y, 260.0, 1.1 * d)
		if position.y > 250.0:
			entering = false
			t = 0.0
		return
	position.x = 360.0 + sin(t * 0.55) * (300.0 - half_w * 0.6)
	position.y = 260.0 + sin(t * 1.1) * 30.0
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
				var a: Vector2 = (stage.player.position - position).normalized()
				var n: int = 5 + stage.L / 2 + (2 if rage else 0)
				for k in n:
					var ang: float = (k - (n - 1) / 2.0) * 0.14
					stage.fire_enemy(position + Vector2(0, radius * 0.6), a.rotated(ang) * bs())
		"ring":
			if shot_t <= 0.0:
				shot_t = 0.8 if rage else 1.15
				var n: int = 14 + stage.L * 2 + (6 if rage else 0)
				var off := randf() * TAU
				for k in n:
					stage.fire_enemy(position, Vector2.DOWN.rotated(off + k * TAU / n) * bs() * 0.85, rage and k % 2 == 0)
		"spiral":
			if shot_t <= 0.0:
				shot_t = 0.075
				spiral_a += 0.23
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
		shot_t = 0.5

func damage(v: float) -> bool:
	if entering:
		return false
	hp -= v
	if flash <= 0.0:
		flash = 0.18
	return hp <= 0.0
