extends RefCounted
## 鋼鐵禿鷹的骨架資料（由零件圖自動算出：轉軸位置、零件左上角相對轉軸的位移）
const DIR := "res://assets/rigs/boss01/"
const CONTENT := Vector2(520, 463)
const ORDER := ["cannon_l", "cannon_r", "wing_l", "wing_r", "body", "core"]
const PARTS := {
	"cannon_l": {"pivot": Vector2(-65.6, 73.1), "offset": Vector2(-34.8, -15.8), "role": "cannon", "side": -1},
	"cannon_r": {"pivot": Vector2(65.6, 73.1), "offset": Vector2(-34.5, -15.8), "role": "cannon", "side": 1},
	"wing_l": {"pivot": Vector2(-131.4, -75.8), "offset": Vector2(-129.1, -94.1), "role": "wing", "side": -1},
	"wing_r": {"pivot": Vector2(131.4, -75.8), "offset": Vector2(-71.8, -94.3), "role": "wing", "side": 1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-188.0, -199.2), "role": "body", "side": 0},
	"core": {"pivot": Vector2(-0.1, -31.5), "offset": Vector2(-59.3, -51.4), "role": "core", "side": 0},
}
const FLAMES := [Vector2(-66.6, -188.1), Vector2(-39.1, -196.3), Vector2(33.7, -196.3), Vector2(61.7, -188.1)]
