extends RefCounted
## 魔王 08 的骨架資料（由零件圖自動算出）
const DIR := "res://assets/rigs/boss08/"
const CONTENT := Vector2(520, 450)
const ORDER := ["back", "tent_l2", "tent_r2", "core", "tent_l1", "tent_l3", "tent_r1", "tent_r3", "lid", "eye_1", "eye_2", "eye_3", "eye_4", "eye_5", "eye_6", "eye_7", "eye_8"]
const PARTS := {
	"back": {"pivot": Vector2(0.0, 0.0), "offset": Vector2(-144.7, -174.3), "role": "body", "side": 0},
	"tent_l2": {"pivot": Vector2(-87.0, -1.2), "offset": Vector2(-173.8, -51.9), "role": "tentacle", "side": -1},
	"tent_r2": {"pivot": Vector2(87.4, -0.8), "offset": Vector2(-14.2, -52.0), "role": "tentacle", "side": 1},
	"core": {"pivot": Vector2(0.0, -8.9), "offset": Vector2(-96.3, -94.7), "role": "core", "side": 0},
	"tent_l1": {"pivot": Vector2(-71.1, -69.7), "offset": Vector2(-148.0, -155.3), "role": "tentacle", "side": -1},
	"tent_l3": {"pivot": Vector2(-70.0, 151.2), "offset": Vector2(-103.5, -128.2), "role": "tentacle", "side": -1},
	"tent_r1": {"pivot": Vector2(71.5, -69.8), "offset": Vector2(-12.3, -155.3), "role": "tentacle", "side": 1},
	"tent_r3": {"pivot": Vector2(70.2, 151.1), "offset": Vector2(-9.3, -128.1), "role": "tentacle", "side": 1},
	"lid": {"pivot": Vector2(0.4, -21.5), "offset": Vector2(-146.2, -148.7), "role": "lid", "side": 0},
	"eye_1": {"pivot": Vector2(-81.2, -199.5), "offset": Vector2(-21.4, -22.3), "role": "eye", "side": -1},
	"eye_2": {"pivot": Vector2(81.0, -199.5), "offset": Vector2(-21.5, -22.3), "role": "eye", "side": 1},
	"eye_3": {"pivot": Vector2(218.5, -101.7), "offset": Vector2(-21.6, -22.3), "role": "eye", "side": 1},
	"eye_4": {"pivot": Vector2(-218.5, -101.7), "offset": Vector2(-21.6, -22.3), "role": "eye", "side": -1},
	"eye_5": {"pivot": Vector2(-208.1, 104.5), "offset": Vector2(-21.5, -22.4), "role": "eye", "side": -1},
	"eye_6": {"pivot": Vector2(208.1, 104.5), "offset": Vector2(-21.5, -22.4), "role": "eye", "side": 1},
	"eye_7": {"pivot": Vector2(29.3, 117.7), "offset": Vector2(-65.4, -28.6), "role": "body", "side": 1},
	"eye_8": {"pivot": Vector2(-64.6, 118.2), "offset": Vector2(-30.1, -27.5), "role": "body", "side": -1},
}
const FLAMES := []
