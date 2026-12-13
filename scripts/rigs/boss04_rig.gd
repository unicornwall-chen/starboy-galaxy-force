extends RefCounted
## 魔王 04 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss04/"
const CONTENT := Vector2(520, 508)
const ORDER := ["back", "cannon_l", "body", "wing_l", "cannon_r", "wing_r", "core"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-228.0, -253.9), "role": "body", "side": 0},
	"cannon_l": {"pivot": Vector2(-21.0, 106.5), "offset": Vector2(-193.1, -87.8), "role": "cannon", "side": -1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-127.0, -252.8), "role": "body", "side": 0},
	"wing_l": {"pivot": Vector2(-44.5, 4.5), "offset": Vector2(-216.6, -173.1), "role": "wing", "side": -1},
	"cannon_r": {"pivot": Vector2(21.2, 106.3), "offset": Vector2(-14.9, -87.1), "role": "cannon", "side": 1},
	"wing_r": {"pivot": Vector2(44.1, 4.6), "offset": Vector2(-16.3, -173.5), "role": "wing", "side": 1},
	"core": {"pivot": Vector2(0.0, 1.2), "offset": Vector2(-55.2, -50.5), "role": "core", "side": 0},
}
const FLAMES := []
