extends RefCounted
## 魔王 05 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss05/"
const CONTENT := Vector2(520, 504)
const ORDER := ["back", "wing_l", "tail", "wing_r", "body", "core"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-260.3, -216.4), "role": "body", "side": 0},
	"wing_l": {"pivot": Vector2(-40.8, 8.2), "offset": Vector2(-227.3, -219.5), "role": "wing", "side": -1},
	"tail": {"pivot": Vector2(-0.1, -61.5), "offset": Vector2(-79.0, -190.6), "role": "tail", "side": 0},
	"wing_r": {"pivot": Vector2(44.0, 8.0), "offset": Vector2(-18.9, -214.7), "role": "wing", "side": 1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-141.1, -93.2), "role": "body", "side": 0},
	"core": {"pivot": Vector2(0.0, 7.1), "offset": Vector2(-55.2, -50.6), "role": "core", "side": 0},
}
const FLAMES := []
