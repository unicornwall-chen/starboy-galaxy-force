extends RefCounted
## 魔王 06 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss06/"
const CONTENT := Vector2(520, 518)
const ORDER := ["bridge", "ship_l", "ship_r"]
const PARTS := {
	"bridge": {"pivot": Vector2(0.0, -0.4), "offset": Vector2(-73.0, -109.0), "role": "glow", "side": 0},
	"ship_l": {"pivot": Vector2(-145.3, -0.6), "offset": Vector2(-115.8, -259.0), "role": "ship", "side": -1},
	"ship_r": {"pivot": Vector2(145.3, -0.3), "offset": Vector2(-115.8, -258.8), "role": "ship", "side": 1},
}
const FLAMES := []
