extends RefCounted
## 魔王 02 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss02/"
const CONTENT := Vector2(520, 497)
const ORDER := ["back", "leg_r0", "leg_l0", "claw_l", "leg_l2", "leg_l1", "claw_r", "leg_r2", "leg_r1", "body", "core"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-149.5, -248.4), "role": "body", "side": 0},
	"leg_r0": {"pivot": Vector2(127.6, -152.4), "offset": Vector2(-10.2, -44.0), "role": "leg", "side": 1},
	"leg_l0": {"pivot": Vector2(-127.4, -152.4), "offset": Vector2(-128.6, -43.7), "role": "leg", "side": -1},
	"claw_l": {"pivot": Vector2(-87.2, 99.9), "offset": Vector2(-150.6, -198.9), "role": "claw", "side": -1},
	"leg_l2": {"pivot": Vector2(-124.9, -63.5), "offset": Vector2(-136.3, -19.0), "role": "leg", "side": -1},
	"leg_l1": {"pivot": Vector2(-123.9, -50.6), "offset": Vector2(-136.3, -29.9), "role": "leg", "side": -1},
	"claw_r": {"pivot": Vector2(87.5, 100.1), "offset": Vector2(-11.0, -199.0), "role": "claw", "side": 1},
	"leg_r2": {"pivot": Vector2(124.7, -65.5), "offset": Vector2(-10.1, -19.6), "role": "leg", "side": 1},
	"leg_r1": {"pivot": Vector2(123.9, -50.5), "offset": Vector2(-10.2, -30.0), "role": "leg", "side": 1},
	"body": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-170.8, -247.2), "role": "body", "side": 0},
	"core": {"pivot": Vector2(0.1, -124.7), "offset": Vector2(-79.0, -68.9), "role": "core", "side": 0},
}
const FLAMES := []
