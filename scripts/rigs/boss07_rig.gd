extends RefCounted
## 魔王 07 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss07/"
const CONTENT := Vector2(520, 535)
const ORDER := ["back", "ring", "body", "coil_tl", "coil_bl", "core", "coil_br", "coil_tr"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-260.3, -228.0), "role": "body", "side": 0},
	"ring": {"pivot": Vector2(-2.5, -9.6), "offset": Vector2(-259.3, -258.8), "role": "ring", "side": 0},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-258.5, -268.4), "role": "body", "side": 0},
	"coil_tl": {"pivot": Vector2(-122.7, -133.0), "offset": Vector2(-118.7, -127.8), "role": "coil", "side": -1},
	"coil_bl": {"pivot": Vector2(-119.1, 103.9), "offset": Vector2(-133.0, -28.1), "role": "coil", "side": -1},
	"core": {"pivot": Vector2(5.3, -11.3), "offset": Vector2(-105.6, -115.3), "role": "core", "side": 0},
	"coil_br": {"pivot": Vector2(121.0, 103.9), "offset": Vector2(-23.6, -28.5), "role": "coil", "side": 1},
	"coil_tr": {"pivot": Vector2(124.5, -133.0), "offset": Vector2(-26.2, -128.3), "role": "coil", "side": 1},
}
const FLAMES := []
