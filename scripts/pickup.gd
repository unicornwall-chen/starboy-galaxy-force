extends Sprite2D
## 道具：pow / shield / hp / coin

var kind := "coin"
var vel := Vector2.ZERO
var t := 0.0
var dead := false
var magnet_range := 220.0

func setup(k: String, pos: Vector2) -> void:
	kind = k
	texture = Game.tex("pickup_" + k)
	position = pos
	scale = Vector2.ONE * (0.55 if k == "coin" else 0.7)
	vel = Vector2(randf_range(-80, 80), randf_range(-220, -120))

func tick(d: float, player_pos: Vector2, magnet: bool) -> void:
	t += d
	var to := player_pos - position
	if magnet and to.length() < magnet_range:
		vel = vel.lerp(to.normalized() * 700.0, 8.0 * d)
	else:
		vel.y = move_toward(vel.y, 150.0, 260.0 * d)
		vel.x = move_toward(vel.x, 0.0, 120.0 * d)
	position += vel * d
	position.x = clampf(position.x, 30, 690)
	rotation = sin(t * 4.0) * 0.15
	if position.y > Game.H + 60:
		dead = true
