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

	# 四位駕駛員在下方排成一排（像合照），目前選擇的駕駛員放最前面、較亮
	var order := ["eric", "wallace", "mandy", "ariel"]
	var xs := {"eric": -20.0, "wallace": 150.0, "mandy": 320.0, "ariel": 490.0}
	var sz := Vector2(250, 241)
	var pics: Array = []
	for pid in order:
		var pic := TextureRect.new()
		pic.texture = Game.tex(Game.PILOTS[pid].cockpit)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = sz
		pic.position = Vector2(xs[pid], Game.H - sz.y)
		if pid != Game.pilot:
			pic.modulate = Color(0.62, 0.62, 0.7)
		pics.append(pic)
		add_child(pic)
	move_child(pics[order.find(Game.pilot)], -1)  # 選中的放最上層
	for pid in order:
		var on: bool = pid == Game.pilot
		var nm := Game.label(Game.PILOTS[pid].name, 20 if not on else 24, Color(1, 0.9, 0.6) if on else Color(0.7, 0.8, 0.95), 5)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.size = Vector2(180, 30)
		nm.position = Vector2(xs[pid] + 35.0, Game.H - sz.y - 30.0)
		add_child(nm)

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
	var sel := Game.button("STAGES", false, 232, 84, 30)
	sel.position = Vector2(120, btn_y + 120)
	sel.pressed.connect(func(): select_panel.visible = true)
	add_child(sel)
	var co := Game.button("CO-OP", false, 232, 84, 30)
	co.position = Vector2(368, btn_y + 120)
	co.pressed.connect(func(): main.goto_lobby())
	add_child(co)

	hi_label = Game.label("HI-SCORE  %d      COINS  %d" % [Game.high_score, Game.coins], 26, Color(1, 0.85, 0.4))
	hi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hi_label.size = Vector2(720, 40)
	hi_label.position = Vector2(0, btn_y + 225)
	add_child(hi_label)

	var bgm_b := Game.icon_button("ui_icon_bgm", 80)
	bgm_b.position = Vector2(260, btn_y + 280)
	bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4)
	bgm_b.pressed.connect(func():
		Game.set_bgm_on(not Game.bgm_on)
		bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4))
	add_child(bgm_b)
	var sfx_b := Game.icon_button("ui_icon_sfx", 80)
	sfx_b.position = Vector2(380, btn_y + 280)
	sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4)
	sfx_b.pressed.connect(func():
		Game.set_sfx_on(not Game.sfx_on)
		sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4))
	add_child(sfx_b)

	# Android 瀏覽器：全螢幕按鈕（已從主畫面以 App 開啟時不顯示）
	if Game.can_fullscreen():
		var fs := Game.button("FULLSCREEN", false, 260, 60, 24)
		fs.position = Vector2(230, btn_y + 372)
		fs.pressed.connect(func(): Game.go_fullscreen())
		add_child(fs)
	start.pressed.connect(func(): Game.go_fullscreen(), CONNECT_ONE_SHOT)

	var ver := Game.label("v0.10.1", 18, Color(0.7, 0.75, 0.9), 4)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.size = Vector2(690, 30)
	ver.position = Vector2(0, 14)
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
