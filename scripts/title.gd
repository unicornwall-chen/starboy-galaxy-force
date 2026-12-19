extends Control
## 標題畫面＋關卡選擇

var main
var select_panel: Control
var sel_box: Panel
var sel_rows: Array = []
var hi_label: Label
static var _seen := false   # 第一次進來播完整開場，之後播快速版

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.texture = Game.bg_tex("bg_stage_03_nebula_citadel")
	bg.size = Vector2(720, Game.H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.75, 0.75, 0.85)
	bg.pivot_offset = Vector2(360, Game.H / 2.0)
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
	var names: Array = []
	for pid in order:
		var on: bool = pid == Game.pilot
		var nm := Game.label(Game.PILOTS[pid].name, 20 if not on else 24, Color(1, 0.9, 0.6) if on else Color(0.7, 0.8, 0.95), 5)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.size = Vector2(180, 30)
		nm.position = Vector2(xs[pid] + 35.0, Game.H - sz.y - 30.0)
		add_child(nm)
		names.append(nm)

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

	var start := Game.button("START MISSION", true, 480, 104, 40)
	start.position = Vector2(120, btn_y)
	start.pressed.connect(func(): main.goto_hangar(Game.unlocked - 1))
	add_child(start)
	var sel := Game.button("STAGES", false, 232, 92, 30)
	sel.position = Vector2(120, btn_y + 120)
	sel.pressed.connect(_open_select)
	add_child(sel)
	var co := Game.button("CO-OP", false, 232, 92, 30)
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

	var ver := Game.label("v0.18.1", 18, Color(0.7, 0.75, 0.9), 4)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.size = Vector2(690, 30)
	ver.position = Vector2(0, 14)
	add_child(ver)

	_build_select()
	Game.play_bgm("bgm_01_title_theme")
	_intro(bg, logo, sub, ship, ship_y, pics, [start, sel, co], [hi_label, bgm_b, sfx_b] + names)

## 開場動畫：曲速線 → 背景拉近 → LOGO 彈出＋閃光 → 機體從下方衝上來 → 駕駛員依序升起 → 按鈕一顆顆彈出
func _intro(bg: Control, logo: Control, sub: Control, ship: Control, ship_y: float, pics: Array, btns: Array, misc: Array) -> void:
	var k := 1.0 if not _seen else 0.45
	_seen = true
	var warp := preload("res://scripts/warp_fx.gd").new()
	warp.size = Vector2(720, Game.H)
	warp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warp)
	move_child(warp, 1)
	warp.life = 1.3 * k
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(720, Game.H)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var tb := create_tween()
	tb.tween_property(black, "modulate:a", 0.0, 0.5 * k)
	tb.tween_callback(black.queue_free)
	bg.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(bg, "scale", Vector2.ONE, 1.6 * k).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# LOGO
	logo.pivot_offset = logo.size / 2
	logo.scale = Vector2(0.2, 0.2)
	logo.modulate.a = 0.0
	var tl := create_tween()
	tl.tween_interval(0.45 * k)
	tl.tween_property(logo, "modulate:a", 1.0, 0.12)
	tl.parallel().tween_property(logo, "scale", Vector2(1.15, 1.15), 0.28 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tl.tween_callback(func(): _flash(Vector2(360, 125)))
	tl.tween_property(logo, "scale", Vector2.ONE, 0.2)
	sub.modulate.a = 0.0
	var tsub := create_tween()
	tsub.tween_interval(0.85 * k)
	tsub.tween_property(sub, "modulate:a", 1.0, 0.3)
	# 機體：從畫面下方衝上，過頭一點再回來，然後開始上下漂浮
	ship.position.y = Game.H + 80.0
	var ts := create_tween()
	ts.tween_interval(0.6 * k)
	ts.tween_property(ship, "position:y", ship_y - 60.0, 0.55 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ts.tween_property(ship, "position:y", ship_y, 0.4).set_trans(Tween.TRANS_SINE)
	ts.tween_callback(func():
		var tw := create_tween().set_loops()
		tw.tween_property(ship, "position:y", ship_y - 22.0, 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(ship, "position:y", ship_y + 22.0, 1.4).set_trans(Tween.TRANS_SINE))
	# 駕駛員從底部依序升起
	for n in pics.size():
		var pic: Control = pics[n]
		var y0 := pic.position.y
		pic.position.y = Game.H + 10.0
		var tp := create_tween()
		tp.tween_interval((0.9 + n * 0.1) * k)
		tp.tween_property(pic, "position:y", y0, 0.45 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 按鈕彈出
	for n in btns.size():
		var b: Control = btns[n]
		b.pivot_offset = b.size / 2
		b.scale = Vector2(0.3, 0.3)
		b.modulate.a = 0.0
		var tbn := create_tween()
		tbn.tween_interval((1.15 + n * 0.12) * k)
		tbn.tween_property(b, "modulate:a", 1.0, 0.1)
		tbn.parallel().tween_property(b, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for n in misc.size():
		var m: Control = misc[n]
		m.modulate.a = 0.0
		var tm := create_tween()
		tm.tween_interval((1.5 + n * 0.08) * k)
		tm.tween_property(m, "modulate:a", m.modulate.a if false else 1.0, 0.3)
	# 主按鈕呼吸光暈
	var glow := btns[0] as Control
	var tg := create_tween().set_loops()
	tg.tween_interval(2.0 * k)
	tg.tween_property(glow, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	tg.tween_property(glow, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)

func _flash(at: Vector2) -> void:
	var f := TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.9))
	gr.set_color(1, Color(0.6, 0.85, 1.0, 0.0))
	g.gradient = gr
	g.width = 256
	g.height = 256
	f.texture = g
	f.size = Vector2(900, 420)
	f.position = at - f.size / 2
	f.pivot_offset = f.size / 2
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	f.scale = Vector2(0.3, 0.3)
	var t := create_tween()
	t.tween_property(f, "scale", Vector2(1.2, 1.2), 0.35).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f, "modulate:a", 0.0, 0.45)
	t.tween_callback(f.queue_free)
	Game.sfx("sfx_14_ui_click", -2)

func _open_select() -> void:
	select_panel.visible = true
	select_panel.modulate.a = 0.0
	create_tween().tween_property(select_panel, "modulate:a", 1.0, 0.18)
	sel_box.pivot_offset = sel_box.size / 2
	sel_box.scale = Vector2(0.85, 0.85)
	create_tween().tween_property(sel_box, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for n in sel_rows.size():
		var b: Control = sel_rows[n]
		var x0 := 40.0
		b.position.x = x0 + 640.0
		var t := create_tween()
		t.tween_interval(0.05 + n * 0.045)
		t.tween_property(b, "position:x", x0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_select() -> void:
	select_panel = Control.new()
	select_panel.size = Vector2(720, Game.H)
	select_panel.visible = false
	add_child(select_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(720, Game.H)
	select_panel.add_child(dim)
	var p := Game.panel(640, 1080)
	p.position = Vector2(40, (Game.H - 1080) / 2)
	p.clip_contents = true
	sel_box = p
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
		var b := Game.button(txt, i == Game.unlocked - 1, 560, 82, 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.thumb = Game.bg_tex(d.bg)
		if st > 0 and not locked:
			b.badge = "*".repeat(st)
		b.position = Vector2(40, 96 + i * 88)
		sel_rows.append(b)
		b.disabled = locked
		var idx := i
		b.pressed.connect(func(): main.goto_hangar(idx))
		p.add_child(b)
	var close := Game.button("BACK", false, 240, 64, 28)

	close.position = Vector2(200, 990)
	close.pressed.connect(func(): select_panel.visible = false)
	p.add_child(close)
