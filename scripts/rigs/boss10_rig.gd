extends RefCounted
## 魔王 10 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss10/"
const CONTENT := Vector2(520, 696)
const ORDER := ["back", "wing_l", "arm_l", "wing_r", "arm_r", "body", "core"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-255.9, -262.2), "role": "body", "side": 0},
	"wing_l": {"pivot": Vector2(-26.8, -142.6), "offset": Vector2(-234.4, -205.5), "role": "wing", "side": -1},
	"arm_l": {"pivot": Vector2(-67.3, -127.8), "offset": Vector2(-199.9, -31.8), "role": "arm", "side": -1},
	"wing_r": {"pivot": Vector2(23.8, -142.0), "offset": Vector2(-19.6, -206.0), "role": "wing", "side": 1},
	"arm_r": {"pivot": Vector2(66.9, -128.1), "offset": Vector2(-16.5, -32.1), "role": "arm", "side": 1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-160.2, -257.2), "role": "body", "side": 0},
	"core": {"pivot": Vector2(0.0, -115.6), "offset": Vector2(-55.1, -46.3), "role": "core", "side": 0},
}
const FLAMES := []
