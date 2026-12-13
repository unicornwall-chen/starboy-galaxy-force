extends CanvasLayer
## 戰鬥 HUD、暫停、頭目警告、過關／失敗面板

var stage
var root: Control
var score_l: Label
var hi_l: Label
var pow_l: Label
var hp_segs: Array = []
var bomb_b: TextureButton
var bomb_l: Label
var shield_b: TextureButton
var shield_l: Label
var portrait: TextureRect
var expr_t := 0.0
var boss_box: Control
var boss_bar: ColorRect
var boss_name_l: Label
var red: ColorRect
var white: ColorRect
var pause_panel: Control
var center_l: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.size = Vector2(720, Game.H)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	red = _rect(Color(1, 0, 0, 0), Vector2(720, Game.H), Vector2.ZERO)
	white = _rect(Color(1, 1, 1, 0), Vector2(720, Game.H), Vector2.ZERO)

	var top := _rect(Color(0.02, 0.06, 0.16, 0.55), Vector2(720, 112), Vector2.ZERO)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_l = Game.label("SCORE 0", 32, Color.WHITE)
	score_l.position = Vector2(20, 8)
	root.add_child(score_l)
	hi_l = Game.label("HI %d" % Game.high_score, 20, Color(1, 0.85, 0.4), 4)
	hi_l.position = Vector2(22, 50)
	root.add_child(hi_l)
	pow_l = Game.label("POW Lv.1", 22, Color(1, 0.75, 0.3), 4)
	pow_l.position = Vector2(22, 76)
	root.add_child(pow_l)
	for i in 5:
		var s := _rect(Color(0.2, 1, 0.5), Vector2(38, 16), Vector2(380 + i * 44, 30))
		hp_segs.append(s)
	var hpl := Game.label("HP", 20, Color(0.6, 1, 0.7), 4)
	hpl.position = Vector2(342, 24)
	root.add_child(hpl)
	var pb := Game.icon_button("ui_icon_pause", 76)
	pb.position = Vector2(630, 18)
	pb.pressed.connect(func(): set_paused(true))
	root.add_child(pb)

	boss_box = Control.new()
	boss_box.position = Vector2(60, 124)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_box)
	var bb := ColorRect.new()
	bb.color = Color(0.1, 0.02, 0.05, 0.8)
	bb.size = Vector2(600, 22)
	bb.position = Vector2(0, 30)
	boss_box.add_child(bb)
	boss_bar = ColorRect.new()
	boss_bar.color = Color(1, 0.25, 0.3)
	boss_bar.size = Vector2(596, 18)
	boss_bar.position = Vector2(2, 32)
	boss_box.add_child(boss_bar)
	boss_name_l = Game.label("BOSS", 24, Color(1, 0.6, 0.6), 5)
	boss_box.add_child(boss_name_l)

	portrait = TextureRect.new()
	portrait.texture = Game.tex("eric_expr_determined")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size = Vector2(112, 108)
	portrait.position = Vector2(12, Game.H - 120)
	portrait.modulate = Color(1, 1, 1, 0.85)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait)

	bomb_b = Game.icon_button("icon_mega_bomb", 112)
	bomb_b.position = Vector2(470, Game.H - 130)
	bomb_b.pressed.connect(func(): stage.use_bomb())
	root.add_child(bomb_b)
	bomb_l = Game.label("x2", 26, Color.WHITE)
	bomb_l.position = Vector2(548, Game.H - 54)
	root.add_child(bomb_l)
	shield_b = Game.icon_button("icon_shield", 112)
	shield_b.position = Vector2(592, Game.H - 130)
	shield_b.pressed.connect(func(): stage.use_shield())
	root.add_child(shield_b)
	shield_l = Game.label("x1", 26, Color.WHITE)
	shield_l.position = Vector2(670, Game.H - 54)
	root.add_child(shield_l)

	center_l = Game.label("", 52, Color(1, 0.9, 0.5), 10)
	center_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_l.size = Vector2(720, 200)
	center_l.position = Vector2(0, Game.H * 0.4)
	root.add_child(center_l)

	_build_pause()

func _rect(c: Color, s: Vector2, p: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.size = s
	r.position = p
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	return r

func _process(d: float) -> void:
	if expr_t > 0.0:
		expr_t -= d
		if expr_t <= 0.0:
			portrait.texture = Game.tex("eric_expr_determined")

func refresh() -> void:
	var pl = stage.player
	score_l.text = "SCORE %d" % stage.score
	pow_l.text = "POW Lv.%d%s" % [pl.power, " MAX" if pl.power >= 5 else ""]
	for i in hp_segs.size():
		var s: ColorRect = hp_segs[i]
		s.color = (Color(1, 0.35, 0.3) if pl.hp <= 2 else Color(0.2, 1, 0.5)) if i < pl.hp else Color(0.2, 0.2, 0.3, 0.8)
	bomb_l.text = "x%d" % pl.bombs
	shield_l.text = "x%d" % pl.shields
	bomb_b.modulate = Color.WHITE if pl.bombs > 0 else Color(0.4, 0.4, 0.4, 0.7)
	shield_b.modulate = Color.WHITE if pl.shields > 0 else Color(0.4, 0.4, 0.4, 0.7)

func set_expr(name: String, dur := 1.2) -> void:
	portrait.texture = Game.tex("eric_expr_" + name)
	expr_t = dur

func flash_red() -> void:
	red.color.a = 0.35
	create_tween().tween_property(red, "color:a", 0.0, 0.4)

func flash_white() -> void:
	white.color.a = 0.8
	create_tween().tween_property(white, "color:a", 0.0, 0.6)

func show_center(text: String, dur := 1.6, size := 52) -> void:
	center_l.text = text
	center_l.add_theme_font_size_override("font_size", size)
	center_l.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_property(center_l, "modulate:a", 0.0, 0.4)

func show_boss_bar(name: String) -> void:
	boss_name_l.text = name
	boss_box.visible = true

func set_boss_hp(r: float) -> void:
	boss_bar.size.x = 596.0 * clampf(r, 0.0, 1.0)

func hide_boss_bar() -> void:
	boss_box.visible = false

func show_warning() -> void:
	var w := TextureRect.new()
	w.texture = Game.tex("ui_boss_warning_banner")
	w.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	w.size = Vector2(680, 128)
	w.position = Vector2(760, Game.H * 0.4)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(w)
	var tw := create_tween()
	tw.tween_property(w, "position:x", 20.0, 0.35).set_trans(Tween.TRANS_BACK)
	for i in 4:
		tw.tween_property(w, "modulate:a", 0.3, 0.2)
		tw.tween_property(w, "modulate:a", 1.0, 0.2)
	tw.tween_property(w, "position:x", -760.0, 0.35)
	tw.tween_callback(w.queue_free)

# ---------- 暫停 ----------
func _build_pause() -> void:
	pause_panel = Control.new()
	pause_panel.size = Vector2(720, Game.H)
	pause_panel.visible = false
	root.add_child(pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(720, Game.H)
	pause_panel.add_child(dim)
	var p := Game.panel(520, 620)
	p.position = Vector2(100, (Game.H - 620) / 2)
	pause_panel.add_child(p)
	var t := Game.label("PAUSED", 48, Color(1, 0.85, 0.35))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(520, 70)
	t.position = Vector2(0, 30)
	p.add_child(t)
	var items := [["RESUME", true, func(): set_paused(false)],
		["RETRY", false, func(): stage.main.goto_stage(stage.stage_index)],
		["TITLE", false, func(): stage.main.goto_title()]]
	for i in items.size():
		var b := Game.button(items[i][0], items[i][1], 400, 80, 32)
		b.position = Vector2(60, 130 + i * 100)
		b.pressed.connect(items[i][2])
		p.add_child(b)
	var bgm_b := Game.icon_button("ui_icon_bgm", 80)
	bgm_b.position = Vector2(150, 460)
	bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4)
	bgm_b.pressed.connect(func():
		Game.set_bgm_on(not Game.bgm_on)
		bgm_b.modulate = Color.WHITE if Game.bgm_on else Color(0.4, 0.4, 0.4))
	p.add_child(bgm_b)
	var sfx_b := Game.icon_button("ui_icon_sfx", 80)
	sfx_b.position = Vector2(290, 460)
	sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4)
	sfx_b.pressed.connect(func():
		Game.set_sfx_on(not Game.sfx_on)
		sfx_b.modulate = Color.WHITE if Game.sfx_on else Color(0.4, 0.4, 0.4))
	p.add_child(sfx_b)

func set_paused(v: bool) -> void:
	if stage.state in ["clear", "dead"]:
		return
	pause_panel.visible = v
	stage.get_tree().paused = v

# ---------- 結算 ----------
func show_result(win: bool, stats: Dictionary) -> void:
	var c := Control.new()
	c.size = Vector2(720, Game.H)
	root.add_child(c)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.size = Vector2(720, Game.H)
	c.add_child(dim)
	var p := Game.panel(620, 760)
	p.position = Vector2(50, (Game.H - 760) / 2)
	c.add_child(p)
	var title := Game.label("STAGE CLEAR!" if win else "MISSION FAILED", 54, Color(1, 0.85, 0.3) if win else Color(1, 0.4, 0.4), 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(620, 80)
	title.position = Vector2(0, 26)
	p.add_child(title)
	if win:
		var st := Game.label("*".repeat(stats.stars) + "-".repeat(3 - stats.stars), 60, Color(1, 0.85, 0.2), 8)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.size = Vector2(620, 70)
		st.position = Vector2(0, 100)
		p.add_child(st)
	var pic := TextureRect.new()
	pic.texture = Game.tex("eric_expr_smiling" if win else "eric_expr_shocked")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size = Vector2(200, 194)
	pic.position = Vector2(30, 190)
	p.add_child(pic)
	var lines := [
		["SCORE", "%d" % stats.score],
		["TIME", "%02d:%02d" % [int(stats.time) / 60, int(stats.time) % 60]],
		["ENEMIES", "%d%%" % stats.kill_pct],
		["COINS", "+%d" % stats.coins],
		["HI-SCORE", "%d" % Game.high_score],
	]
	for i in lines.size():
		var a := Game.label(lines[i][0], 26, Color(0.6, 0.85, 1.0), 4)
		a.position = Vector2(260, 200 + i * 44)
		p.add_child(a)
		var b := Game.label(lines[i][1], 28, Color(1, 0.9, 0.5), 4)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.size = Vector2(200, 40)
		b.position = Vector2(390, 198 + i * 44)
		p.add_child(b)
	var y := 470
	if win and stage.stage_index < Game.STAGES.size() - 1:
		var nb := Game.button("NEXT STAGE", true, 460, 84, 34)
		nb.position = Vector2(80, y)
		nb.pressed.connect(func(): stage.main.goto_stage(stage.stage_index + 1))
		p.add_child(nb)
		y += 100
	elif win:
		var fin := Game.label("ALL STAGES CLEARED!", 32, Color(0.6, 1, 0.8), 6)
		fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fin.size = Vector2(620, 50)
		fin.position = Vector2(0, y + 10)
		p.add_child(fin)
		y += 80
	var rb := Game.button("RETRY", not win, 460, 76, 30)
	rb.position = Vector2(80, y)
	rb.pressed.connect(func(): stage.main.goto_stage(stage.stage_index))
	p.add_child(rb)
	var tb := Game.button("TITLE", false, 460, 76, 30)
	tb.position = Vector2(80, y + 92)
	tb.pressed.connect(func(): stage.main.goto_title())
	p.add_child(tb)
	p.scale = Vector2(0.6, 0.6)
	p.pivot_offset = p.size / 2
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
