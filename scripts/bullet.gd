extends Sprite2D
## 子彈（我方與敵方共用）

var vel := Vector2.ZERO
var accel := Vector2.ZERO
var radius := 8.0
var dmg := 1.0
var dead := false

func tick(d: float) -> void:
	vel += accel * d
	position += vel * d
	if position.y < -60 or position.y > Game.H + 60 or position.x < -60 or position.x > 780:
		dead = true
