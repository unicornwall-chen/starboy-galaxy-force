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
# ---- 敵彈特殊行為（魔王專屬武裝用） ----
var age := 0.0
var split_t := 0.0        # 幾秒後分裂（0 = 不分裂）
var split_n := 0
var split_tex := ""
var split_speed := 200.0
var reaim_t := 0.0        # 幾秒後重新瞄準玩家（0 = 不會）
var reaim_speed := 300.0
var wave_amp := 0.0       # 蛇行幅度（像素）
var wave_freq := 6.0
var spin := 0.0           # 自轉速度
var face_vel := false     # 圖片轉向飛行方向
# ---- 我方新戰機用 ----
var chain := 0            # SF-05 連鎖閃電：打中後再跳幾個敵人
var poison := 0.0         # SF-06 毒針：每層每秒傷害
var gravity := 0.0        # SF-08 重力彈：吸掉這個半徑內的敵彈
var slowed := false       # 敵彈：已被重力核心減速
var ti := 0               # 敵彈圖編號（連線同步用）

func tick(d: float) -> void:
	life -= d
	age += d
	if wave_amp != 0.0 and vel != Vector2.ZERO:
		var perp := vel.normalized().orthogonal()
		position += perp * cos(age * wave_freq) * wave_amp * wave_freq * d
	if spin != 0.0:
		rotation += spin * d
	elif face_vel and vel != Vector2.ZERO:
		rotation = vel.angle() - PI / 2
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
