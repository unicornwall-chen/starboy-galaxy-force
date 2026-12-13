extends RefCounted
## 魔王 03 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss03/"
const CONTENT := Vector2(520, 537)
const ORDER := ["back", "fin_l", "tail", "fin_r", "body", "core", "head"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-231.8, -122.5), "role": "body", "side": 0},
	"fin_l": {"pivot": Vector2(-38.6, 19.3), "offset": Vector2(-224.2, -141.5), "role": "fin", "side": -1},
	"tail": {"pivot": Vector2(-0.2, -63.7), "offset": Vector2(-135.0, -205.0), "role": "tail", "side": 0},
	"fin_r": {"pivot": Vector2(38.7, 19.7), "offset": Vector2(-17.4, -142.2), "role": "fin", "side": 1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-128.7, -73.7), "role": "body", "side": 0},
	"core": {"pivot": Vector2(0.0, -19.2), "offset": Vector2(-79.3, -56.8), "role": "core", "side": 0},
	"head": {"pivot": Vector2(0.6, 61.0), "offset": Vector2(-114.6, -16.9), "role": "head", "side": 0},
}
const FLAMES := []
