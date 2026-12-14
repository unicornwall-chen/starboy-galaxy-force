extends Sprite2D
## 一般敵機：scout / interceptor / kamikaze / gunship / carrier / miniboss

const DEF := {
	"scout":       {"tex": "enemy_01_scout",          "w": 96,  "hp": 3,   "score": 100,  "r": 34},
	"interceptor": {"tex": "enemy_02_interceptor",    "w": 112, "hp": 7,   "score": 250,  "r": 40},
	"kamikaze":    {"tex": "enemy_03_kamikaze_drone", "w": 78,  "hp": 4,   "score": 150,  "r": 30},
	"gunship":     {"tex": "enemy_04_gunship",        "w": 170, "hp": 28,  "score": 800,  "r": 62},
	"carrier":     {"tex": "enemy_05_carrier",        "w": 190, "hp": 34,  "score": 1000, "r": 64},
	"miniboss":    {"tex": "enemy_06_miniboss",       "w": 240, "hp": 150, "score": 5000, "r": 90},
}

var stage
var kind := ""
var hp := 1.0
var max_hp := 1.0
var radius := 30.0
var score := 100
var vel := Vector2.ZERO
var t := 0.0
var fire_t := 1.0
var p := {}
var dead := false
var flash := 0.0
var phase := 0
var entered := false
var puppet := false   # 連線雙打的隊友端：只顯示，位置由房主同步
var net_id := 0

func setup(st, k: String, pos: Vector2, params := {}) -> void:
	stage = st
	kind = k
	p = params
	var d: Dictionary = DEF[k]
	texture = Game.tex(d.tex)
	var sc: float = float(d.w) / texture.get_width()
	scale = Vector2(sc, sc)
	flip_v = true
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/hitflash.gdshader")
	var lv: int = stage.L
	max_hp = d.hp * (1.0 + 0.18 * lv)
	hp = max_hp
	score = d.score
	radius = d.r
	position = pos
	fire_t = randf_range(0.6, 1.4)
	stage.add_shadow(self, 44.0 if k in ["gunship", "carrier", "miniboss"] else 32.0)
	if not p.has("x0"):
		p["x0"] = pos.x

func bullet_speed() -> float:
	return 230.0 + stage.L * 14.0

func aim() -> Vector2:
	return (stage.target_pos(position) - position).normalized()

func tick(d: float) -> void:
	t += d
	# 被擊中閃爍：0.18 秒內白色一閃一閃
	if flash > 0.0:
		flash = maxf(0.0, flash - d)
		var on := flash > 0.0 and int(flash * 33.0) % 2 == 0
		material.set_shader_parameter("flash", 0.8 if on else 0.0)
	if puppet:
		if kind == "kamikaze":
			rotation += 6.0 * d
		position += vel * d
		return
	match kind:
		"scout":
			position.y += float(p.get("spd", 280.0)) * d
			position.x = float(p.x0) + sin(t * float(p.get("freq", 0.0))) * float(p.get("amp", 0.0))
			if stage.L >= 2 and position.y > 150 and position.y < 700:
				_fire_every(d, 2.6 - stage.L * 0.1, func(): stage.fire_enemy(position, aim() * bullet_speed()))
		"interceptor":
			var ty: float = p.get("ty", 300.0)
			if phase == 0:
				position.y = lerpf(position.y, ty, 2.5 * d)
				if absf(position.y - ty) < 6.0:
					phase = 1
					t = 0.0
			elif phase == 1:
				_fire_every(d, 0.9 - stage.L * 0.04, func():
					var a := aim()
					for k in [-1, 0, 1]:
						stage.fire_enemy(position + Vector2(0, 30), a.rotated(k * 0.18) * bullet_speed()))
				if t > 4.0:
					phase = 2
			else:
				position.y += 420 * d
		"kamikaze":
			rotation += 6.0 * d
			if t < 1.3:
				vel = vel.lerp(aim() * (260.0 + stage.L * 15.0), 3.0 * d)
			else:
				vel = vel.lerp(vel.normalized() * 560.0, 1.5 * d)
			if vel == Vector2.ZERO:
				vel = Vector2(0, 200)
			position += vel * d
		"gunship":
			if t < 9.0:
				position.y = lerpf(position.y, float(p.get("ty", 260.0)), 1.2 * d)
				position.x = float(p.x0) + sin(t * 0.7) * 60.0
				_fire_every(d, 1.7 - stage.L * 0.07, func():
					var a := aim()
					var n: int = 5 + stage.L / 3
					for k in n:
						var ang: float = (k - (n - 1) / 2.0) * 0.16
						stage.fire_enemy(position + Vector2(0, 50), a.rotated(ang) * bullet_speed() * 0.9))
			else:
				position.y += 160 * d
		"carrier":
			position.x += float(p.get("dir", 1)) * 130.0 * d
			position.y = float(p.get("ty", 220.0)) + sin(t * 1.5) * 18.0
			_fire_every(d, 1.4, func():
				for k in 8:
					stage.fire_enemy(position, Vector2.DOWN.rotated(k * TAU / 8 + t) * bullet_speed() * 0.7))
		"miniboss":
			if phase == 0:
				position.y = lerpf(position.y, 290.0, 1.5 * d)
				if position.y > 280:
					phase = 1
					t = 0.0
			else:
				position.x = 360 + sin(t * 0.8) * 200.0
				var cyc := fmod(t, 6.0)
				if cyc < 3.0:
					_fire_every(d, 0.75 - stage.L * 0.03, func():
						var n: int = 14 + stage.L
						var off := randf() * TAU
						for k in n:
							stage.fire_enemy(position, Vector2.DOWN.rotated(off + k * TAU / n) * bullet_speed() * 0.85))
				else:
					_fire_every(d, 0.18, func():
						stage.fire_enemy(position + Vector2(-70, 40), aim() * bullet_speed() * 1.15, true)
						stage.fire_enemy(position + Vector2(70, 40), aim() * bullet_speed() * 1.15, true))
				if t > 28.0:
					phase = 2
			if phase == 2:
				position.y -= 200 * d
	if position.y > -20:
		entered = true

func _fire_every(d: float, interval: float, f: Callable) -> void:
	if stage.player_dead():
		return
	fire_t -= d
	if fire_t <= 0.0:
		fire_t = maxf(0.12, interval)
		f.call()

func damage(v: float) -> bool:
	hp -= v
	flash = 0.18
	return hp <= 0.0

func offscreen() -> bool:
	if not entered and t < 6.0:
		return false
	return position.y > Game.H + 100 or position.y < -320 or position.x < -260 or position.x > 980
