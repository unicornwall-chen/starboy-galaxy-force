extends RefCounted
## 魔王 09 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss09/"
const CONTENT := Vector2(520, 464)
const ORDER := ["back", "body", "core", "turret_1", "turret_2", "turret_3", "turret_4"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-239.4, -232.5), "role": "body", "side": 0},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-260.8, -221.0), "role": "body", "side": 0},
	"core": {"pivot": Vector2(0.0, -66.8), "offset": Vector2(-74.7, -60.9), "role": "core", "side": 0},
	"turret_1": {"pivot": Vector2(-134.1, -71.2), "offset": Vector2(-44.9, -41.7), "role": "turret", "side": -1},
	"turret_2": {"pivot": Vector2(-131.9, 46.5), "offset": Vector2(-49.2, -46.8), "role": "turret", "side": -1},
	"turret_3": {"pivot": Vector2(131.9, 46.7), "offset": Vector2(-49.2, -46.7), "role": "turret", "side": 1},
	"turret_4": {"pivot": Vector2(134.1, -70.8), "offset": Vector2(-44.9, -41.8), "role": "turret", "side": 1},
}
const FLAMES := []
