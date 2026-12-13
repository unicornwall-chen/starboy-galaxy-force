extends Control
## 標題畫面＋關卡選擇

var main
var select_panel: Control
var hi_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.texture = Game.bg_tex("bg_stage_03_nebula_citadel")
	bg.size = Vector2(720, Game.H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.75, 0.75, 0.85)
	add_child(bg)

	var logo := TextureRect.new()
	logo.texture = Game.tex("game_logo_starboy")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(680, 70)
	logo.position = Vector2(20, 90)
	add_child(logo)
	var sub := Game.label("PILOT %s  //  %s" % [Game.pilot_def().name, Game.ship_def().name], 26, Color(0.6, 0.9, 1.0))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(720, 40)
	sub.position = Vector2(0, 170)
	add_child(sub)

	var eric := TextureRect.new()
	var is_ariel: bool = Game.pilot == "ariel"
	eric.texture = Game.tex(Game.pilot_def().cockpit)
	eric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eric.size = Vector2(480, 465)
	# ERIC 放左下角；ARIEL（鏡像立繪）放右下角
	eric.position = Vector2(240 if is_ariel else 0, Game.H - 465)
	add_child(eric)

	var ship := TextureRect.new()
	ship.texture = Game.tex(Game.ship_def().tex)
	ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ship.size = Vector2(210, 236)
	var btn_y := maxf(560.0, Game.H * 0.40)  # 選項放畫面中間
	var ship_y := (210.0 + btn_y) / 2.0 - 128.0
	ship.position = Vector2(255, ship_y)
	ship.pivot_offset = ship.size / 2
	ship.flip_v = Game.ship_def().flip
	ship.rotation = 0.0
	add_child(ship)
	var tw := create_tween().set_loops()
	tw.tween_property(ship, "position:y", ship_y - 22.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ship, "position:y", ship_y + 22.0, 1.4).set_trans(Tween.TRANS_SINE)

	var start := Game.button("START MISSION", true, 480, 96, 40)
	start.position = Vector2(120, btn_y)
	start.pressed.connect(func(): main.goto_hangar(Game.unlocked - 1))
	add_child(start)
	var sel := Game.button("STAGES / CAMPAIGN", false, 480, 84, 32)
	sel.position = Vector2(120, btn_y + 120)
	sel.pressed.connect(func(): select_panel.visible = true)
	add_child(sel)

	hi_label = Game.label("HI-SCORE  %d      COINS  %d" % [Game.high_score, Game.coins], 26, Color(1, 0.85, 0.4))
	hi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hi_label.size = Vector2(720, 40)
	hi_label.position = Vector2(0, btn_y + 225)
	add_child(hi_label)

	var bgm_b := Game.icon_button("ui_icon_bgm", 80)
	bgm_b.position = Vector2(20 if is_ariel else 500, Game.H - 190)
	bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4)
	bgm_b.pressed.connect(func():
		Game.set_bgm_on(not Game.bgm_on)
		bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4))
	add_child(bgm_b)
	var sfx_b := Game.icon_button("ui_icon_sfx", 80)
	sfx_b.position = Vector2(130 if is_ariel else 610, Game.H - 190)
	sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4)
	sfx_b.pressed.connect(func():
		Game.set_sfx_on(not Game.sfx_on)
		sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4))
	add_child(sfx_b)

	var ver := Game.label("v0.3  PROTOTYPE", 18, Color(0.7, 0.75, 0.9), 4)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if is_ariel else HORIZONTAL_ALIGNMENT_RIGHT
	ver.size = Vector2(690, 30)
	ver.position = Vector2(24 if is_ariel else 0, Game.H - 60)
	add_child(ver)

	_build_select()
	Game.play_bgm("bgm_01_title_theme")

func _build_select() -> void:
	select_panel = Control.new()
	select_panel.size = Vector2(720, Game.H)
	select_panel.visible = false
	add_child(select_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(720, Game.H)
	select_panel.add_child(dim)
	var p := Game.panel(640, 1020)
	p.position = Vector2(40, (Game.H - 1020) / 2)
	select_panel.add_child(p)
	var t := Game.label("GALACTIC CAMPAIGN", 40, Color(1, 0.85, 0.35))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(640, 60)
	t.position = Vector2(0, 24)
	p.add_child(t)
	for i in Game.STAGES.size():
		var d: Dictionary = Game.STAGES[i]
		var locked := i >= Game.unlocked
		var st := int(Game.stars.get(str(i), 0))
		var txt := "%02d  %s" % [i + 1, d.name]
		if locked:
			txt = "%02d  LOCKED" % (i + 1)
		elif st > 0:
			txt += "   " + "*".repeat(st)
		var b := Game.button(txt, i == Game.unlocked - 1, 560, 74, 26)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.position = Vector2(40, 100 + i * 84)
		b.disabled = locked
		var idx := i
		b.pressed.connect(func(): main.goto_hangar(idx))
		p.add_child(b)
	var close := Game.button("BACK", false, 240, 64, 28)

	close.position = Vector2(200, 940)
	close.pressed.connect(func(): select_panel.visible = false)
	p.add_child(close)
