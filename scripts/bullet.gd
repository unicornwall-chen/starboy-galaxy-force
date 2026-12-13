extends Sprite2D
## 子彈（我方與敵方共用）
## homing：追蹤最近的敵人；pierce：貫穿（每個敵人只打一次）

var vel := Vector2.ZERO
var accel := Vector2.ZERO
var radius := 8.0
var dmg := 1.0
var dead := false
var pierce := false
var hits := {}
var homing := false
var turn := 7.0
var speed := 0.0
var stage = null
var _retarget := 0.0
var _target = null
var life := 6.0

func tick(d: float) -> void:
	life -= d
	if homing and stage:
		_retarget -= d
		if _retarget <= 0.0 or not is_instance_valid(_target) or (_target != null and _target.dead):
			_retarget = 0.15
			_target = stage.nearest_target(position)
		if _target != null and is_instance_valid(_target):
			var want: Vector2 = (_target.position - position).normalized() * speed
			vel = vel.lerp(want, clampf(turn * d, 0.0, 1.0))
		if speed > 0.0:
			vel = vel.normalized() * speed
		rotation = vel.angle() + PI / 2
	vel += accel * d
	position += vel * d
	if life <= 0.0 or position.y < -80 or position.y > Game.H + 60 or position.x < -80 or position.x > 800:
		dead = true
