extends CanvasLayer
## 戰鬥 HUD（v3：3D 立體血量條／武器等級條、POW 升降級特效、魔王降臨演出、誇張結算）

var stage
var root: Control
var score_l: Label
var hi_l: Label
var hp_box: Control
var hp_clip: Control
var hp_low: TextureRect
var pow_box: Control
var pow_clip: Control
var pow_lv: Label
var ult_b: TextureButton
var ult_l: Label
var ult_name: Label
var ult_bar: ColorRect
var shield_b: TextureButton
var shield_l: Label
var portrait: TextureRect
var expr_t := 0.0
var boss_box: Control
var boss_bar: TextureRect
var boss_name_l: Label
var red: ColorRect
var white: ColorRect
var edges: Array = []
var edge_tw: Tween
var pause_panel: Control
var center_l: Label
var _low_t := 0.0
var alarm_frame: Control
var mate_l: Label

const HP_W := 300.0
const POW_W := 250.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.size = Vector2(720, Game.H)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	red = _rect(Color(1, 0, 0, 0), Vector2(720, Game.H), Vector2.ZERO)
	white = _rect(Color(1, 1, 1, 0), Vector2(720, Game.H), Vector2.ZERO)
	for e in [[Vector2(0, 0), Vector2(26, Game.H)], [Vector2(694, 0), Vector2(26, Game.H)],
			[Vector2(0, 0), Vector2(720, 18)], [Vector2(0, Game.H - 18), Vector2(720, 18)]]:
		var r := _rect(Color(1, 0.05, 0.05, 0), e[1], e[0])
		edges.append(r)

	# ----- 分數面板（左上，斜切金屬框） -----
	var sp := Panel.new()
	sp.position = Vector2(8, 8)
	sp.size = Vector2(300, 84)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.1, 0.18, 0.82)
	sb.border_color = Color(0.55, 0.62, 0.7)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.skew = Vector2(0.18, 0)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 5
	sp.add_theme_stylebox_override("panel", sb)
	root.add_child(sp)
	score_l = Game.label("SCORE 0", 30, Color.WHITE)
	score_l.position = Vector2(24, 10)
	root.add_child(score_l)
	hi_l = Game.label("HI %d" % Game.high_score, 20, Color(0.75, 0.85, 1.0), 4)
	hi_l.position = Vector2(26, 54)
	root.add_child(hi_l)

	# ----- 3D 血量條 -----
	hp_box = Control.new()
	hp_box.position = Vector2(318, 6)
	hp_box.size = Vector2(HP_W, HP_W * 234.0 / 915.0)
	hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_box)
	hp_box.add_child(_tex("hud_hp_empty", hp_box.size))
	hp_clip = Control.new()
	hp_clip.clip_contents = true
	hp_clip.size = hp_box.size
	hp_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_box.add_child(hp_clip)
	hp_clip.add_child(_tex("hud_hp_full", hp_box.size))
	hp_low = _tex("hud_hp_low", Vector2(HP_W, HP_W * 160.0 / 605.0))
	hp_low.position = Vector2(318, 4)
	hp_low.visible = false
	root.add_child(hp_low)

	var pb := Game.icon_button("ui_icon_pause", 72)
	pb.position = Vector2(638, 12)
	pb.pressed.connect(func(): set_paused(true))
	root.add_child(pb)

	# ----- 3D 武器等級條 -----
	pow_box = Control.new()
	pow_box.position = Vector2(8, 98)
	pow_box.size = Vector2(POW_W, POW_W * 250.0 / 891.0)
	pow_box.pivot_offset = pow_box.size / 2
	pow_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pow_box)
	pow_box.add_child(_tex("hud_pow_empty", pow_box.size))
	pow_clip = Control.new()
	pow_clip.clip_contents = true
	pow_clip.size = pow_box.size
	pow_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pow_box.add_child(pow_clip)
	pow_clip.add_child(_tex("hud_pow_full", pow_box.size))
	var bc := Vector2(126.0 / 891.0 * POW_W, 124.0 / 250.0 * pow_box.size.y)
	var pl1 := Game.label("POW", 13, Color(1, 0.92, 0.6), 4)
	pl1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl1.size = Vector2(70, 18)
	pl1.position = bc - Vector2(35, 22)
	pow_box.add_child(pl1)
	pow_lv = Game.label("Lv.1", 20, Color(1, 0.95, 0.75), 5)
	pow_lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pow_lv.size = Vector2(70, 26)
	pow_lv.position = bc - Vector2(35, 6)
	pow_box.add_child(pow_lv)

	# ----- 頭目血條 -----
	boss_box = Control.new()
	boss_box.position = Vector2(40, 178)
	boss_box.size = Vector2(640, 64)
	boss_box.pivot_offset = Vector2(320, 40)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_box)
	var frame := Panel.new()
	frame.position = Vector2(0, 30)
	frame.size = Vector2(640, 30)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.12, 0.03, 0.06, 0.9)
	fsb.border_color = Color(0.7, 0.72, 0.78)
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(6)
	fsb.skew = Vector2(0.25, 0)
	frame.add_theme_stylebox_override("panel", fsb)
	boss_box.add_child(frame)
	boss_bar = TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.55, 0.2))
	gr.set_color(1, Color(0.85, 0.05, 0.25))
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	boss_bar.texture = gt
	boss_bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_bar.stretch_mode = TextureRect.STRETCH_SCALE
	boss_bar.position = Vector2(8, 35)
	boss_bar.size = Vector2(624, 20)
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_bar)
	boss_name_l = Game.label("BOSS", 24, Color(1, 0.7, 0.6), 6)
	boss_name_l.position = Vector2(6, 0)
	boss_box.add_child(boss_name_l)

	# ----- 下方：駕駛員、絕招、護盾 -----
	portrait = _tex(Game.pilot_def().expr + "determined", Vector2(116, 112))
	portrait.position = Vector2(10, Game.H - 158)
	portrait.modulate = Color(1, 1, 1, 0.92)
	root.add_child(portrait)
	var pn := Game.label("PILOT: " + Game.pilot_def().name, 17, Color(0.7, 0.9, 1.0), 4)
	pn.position = Vector2(14, Game.H - 42)
	root.add_child(pn)

	var sd: Dictionary = Game.ship_def()
	ult_b = Game.icon_button(sd.ult_icon, 108)
	ult_b.position = Vector2(470, Game.H - 158)
	ult_b.pressed.connect(func(): stage.use_ult())
	root.add_child(ult_b)
	ult_l = Game.label("x2", 26, Color.WHITE)
	ult_l.position = Vector2(548, Game.H - 82)
	root.add_child(ult_l)
	ult_bar = _rect(Color(1, 0.8, 0.3), Vector2(0, 6), Vector2(484, Game.H - 46))
	ult_name = Game.label(sd.ult_short, 15, Color(1, 0.85, 0.4), 4)
	ult_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ult_name.size = Vector2(140, 20)
	ult_name.position = Vector2(454, Game.H - 38)
	root.add_child(ult_name)

	var is4: bool = Game.ship == "sf04"
	shield_b = Game.icon_button("icon_prism_barrier" if is4 else "icon_shield", 108)
	shield_b.position = Vector2(594, Game.H - 158)
	shield_b.pressed.connect(func(): stage.use_shield())
	root.add_child(shield_b)
	shield_l = Game.label("x1", 26, Color.WHITE)
	shield_l.position = Vector2(672, Game.H - 82)
	root.add_child(shield_l)
	var sn := Game.label("BARRIER" if is4 else "SHIELD", 15, Color(0.6, 0.9, 1.0), 4)
	sn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sn.size = Vector2(120, 20)
	sn.position = Vector2(588, Game.H - 38)
	root.add_child(sn)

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

func _tex(name: String, s: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Game.tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = s
	t.pivot_offset = s / 2
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _process(d: float) -> void:
	if expr_t > 0.0:
		expr_t -= d
		if expr_t <= 0.0:
			portrait.texture = Game.tex(Game.pilot_def().expr + "determined")
	if stage and stage.player:
		var pl = stage.player
		ult_bar.size.x = 0.0 if pl.ults >= pl.max_ults else 80.0 * pl.ult_charge
		if hp_low.visible:
			_low_t += d
			hp_low.modulate.a = 0.6 + 0.4 * absf(sin(_low_t * 5.0))

func refresh() -> void:
	var pl = stage.player
	if not stage.mates.is_empty():
		if mate_l == null:
			mate_l = Game.label("", 17, Color(0.7, 0.95, 1), 4)
			mate_l.position = Vector2(14, 148)
			mate_l.add_theme_constant_override("line_spacing", -4)
			root.add_child(mate_l)
		var lines: Array = []
		for mt in stage.mates:
			lines.append("%dP %s  %s" % [mt.slot + 1, Game.PILOTS[mt.pilot_id].name,
				"DOWN!" if mt.down else "HP " + "|".repeat(maxi(0, mt.hp))])
		mate_l.text = "\n".join(lines)
		if boss_box:
			boss_box.position.y = 178.0 + 24.0 * stage.mates.size()   # 隊友名單下方才放魔王血條
	elif mate_l:
		mate_l.text = ""
	score_l.text = "SCORE %d" % stage.score
	hi_l.text = "HI %d" % maxi(Game.high_score, stage.score)
	# 血量：亮格依比例裁切；低血量切換警戒條
	var x0 := 257.0 / 915.0 * HP_W
	var x1 := 829.0 / 915.0 * HP_W
	hp_clip.size.x = x0 + (x1 - x0) * clampf(float(pl.hp) / pl.max_hp, 0.0, 1.0)
	var low: bool = pl.hp > 0 and float(pl.hp) / pl.max_hp <= 0.4
	hp_low.visible = low
	hp_box.visible = not low
	# 武器等級
	var p0 := 294.0 / 891.0 * POW_W
	var p1 := 834.0 / 891.0 * POW_W
	pow_clip.size.x = p0 + (p1 - p0) * pl.power / 5.0
	pow_lv.text = "Lv.%d" % pl.power
	ult_l.text = "x%d" % pl.ults
	shield_l.text = "x%d" % pl.shields
	ult_b.modulate.a = 1.0 if pl.can_ult() else 0.45
	shield_b.modulate = Color.WHITE if pl.shields > 0 else Color(0.4, 0.4, 0.4, 0.7)

func set_expr(name: String, dur := 1.2) -> void:
	portrait.texture = Game.tex(Game.pilot_def().expr + name)
	expr_t = dur

func flash_red() -> void:
	red.color.a = 0.35
	create_tween().tween_property(red, "color:a", 0.0, 0.4)

## 招式結算：「18 HIT!!」＋分數，彈出後往上飄走
func ult_result(hits: int, pts: int, col: Color) -> void:
	var box := Control.new()
	box.size = Vector2(720, 200)
	box.position = Vector2(0, Game.H * 0.36)
	box.pivot_offset = Vector2(360, 100)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var big := Game.label("%d HIT!!" % hits, 88, Color(1, 0.92, 0.45), 14)
	big.size = Vector2(720, 110)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_color_override("font_outline_color", col.darkened(0.55))
	box.add_child(big)
	var sc := Game.label("+%d" % pts, 44, Color.WHITE, 10)
	sc.size = Vector2(720, 60)
	sc.position.y = 110
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc.add_theme_color_override("font_outline_color", col.darkened(0.55))
	box.add_child(sc)
	box.scale = Vector2(2.4, 2.4)
	box.modulate.a = 0.0
	box.rotation = -0.08
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box, "rotation", 0.0, 0.25)
	tw.tween_interval(0.7)
	tw.tween_property(box, "position:y", box.position.y - 140.0, 0.45).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(box, "modulate:a", 0.0, 0.45)
	tw.tween_callback(box.queue_free)
	Game.sfx("sfx_15_ui_upgrade", -4)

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

# ---------- POW 升／降級特效 ----------
func pow_popup(up: bool) -> void:
	var pp: Vector2 = stage.player.position
	var t := _tex("vfx_pow_up_text" if up else "vfx_pow_down_text", Vector2(150, 140))
	t.position = pp + Vector2(-75, -230 if up else -200)
	t.scale = Vector2(0.4, 0.4)
	root.add_child(t)
	var tw := create_tween()
	tw.tween_property(t, "scale", Vector2(1.1, 1.1), 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_property(t, "scale", Vector2.ONE, 0.1)
	tw.parallel().tween_property(t, "position:y", t.position.y + (-60.0 if up else 50.0), 0.8)
	tw.tween_property(t, "modulate:a", 0.0, 0.3)
	tw.tween_callback(t.queue_free)
	# 機身光環（升級金藍／降級紅橘）
	var ring := Sprite2D.new()
	ring.texture = Game.tex("ring")
	ring.modulate = Color(1, 0.85, 0.35) if up else Color(1, 0.25, 0.1)
	ring.position = pp
	ring.scale = Vector2(0.2, 0.2)
	stage.lay_fx.add_child(ring)
	var rt: Tween = stage.create_tween().set_parallel()
	rt.tween_property(ring, "scale", Vector2(1.3, 1.3), 0.45)
	rt.tween_property(ring, "modulate:a", 0.0, 0.45)
	rt.chain().tween_callback(ring.queue_free)
	# 等級條閃光
	pow_box.modulate = Color(2, 2, 1.4) if up else Color(2, 0.4, 0.3)
	pow_box.scale = Vector2(1.12, 1.12)
	var gt := create_tween().set_parallel()
	gt.tween_property(pow_box, "modulate", Color.WHITE, 0.5)
	gt.tween_property(pow_box, "scale", Vector2.ONE, 0.3)
	refresh()

# ---------- 絕招發動：駕駛員插畫條 ----------
func ult_cutin() -> void:
	# 絕招卡：從右邊斜斜滑進來，再淡出
	var card := TextureRect.new()
	card.texture = Game.card_tex(Game.ship_def().card)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.size = Vector2(360, 640)
	card.pivot_offset = card.size / 2.0
	card.position = Vector2(760, Game.H * 0.5 - 320)
	card.rotation = 0.08
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	var ctw := create_tween()
	ctw.tween_property(card, "position:x", 330.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctw.parallel().tween_property(card, "rotation", 0.03, 0.2)
	ctw.tween_property(card, "scale", Vector2(1.04, 1.04), 0.5)
	ctw.tween_property(card, "modulate:a", 0.0, 0.2)
	ctw.parallel().tween_property(card, "position:x", 420.0, 0.2)
	ctw.tween_callback(card.queue_free)
	var band := Panel.new()
	band.size = Vector2(760, 150)
	band.position = Vector2(760, Game.H * 0.5 - 75)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.12, 0.85)
	sb.border_color = Color(1, 0.8, 0.3)
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	sb.skew = Vector2(0.3, 0)
	band.add_theme_stylebox_override("panel", sb)
	root.add_child(band)
	var face := _tex(Game.pilot_def().expr + "determined", Vector2(150, 144))
	face.position = Vector2(60, 3)
	band.add_child(face)
	var nm := Game.label(Game.ship_def().ult, 30, Color(1, 0.88, 0.4), 8)
	nm.position = Vector2(225, 40)
	nm.size = Vector2(500, 50)
	band.add_child(nm)
	var sub := Game.label(Game.pilot_def().name + "  //  ULTIMATE", 18, Color(0.7, 0.9, 1), 4)
	sub.position = Vector2(228, 88)
	band.add_child(sub)
	var tw := create_tween()
	tw.tween_property(band, "position:x", -20.0, 0.18).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.55)
	tw.tween_property(band, "position:x", -800.0, 0.18)
	tw.tween_callback(band.queue_free)

# ---------- 頭目 ----------
func show_boss_bar(name: String) -> void:
	boss_name_l.text = name
	boss_box.visible = true
	boss_box.scale = Vector2(1.6, 1.6)
	boss_box.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(boss_box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_property(boss_box, "modulate:a", 1.0, 0.15)

func set_boss_hp(r: float) -> void:
	boss_bar.size.x = 624.0 * clampf(r, 0.0, 1.0)

func hide_boss_bar() -> void:
	boss_box.visible = false

func edge_alarm(on: bool) -> void:
	if alarm_frame == null:
		alarm_frame = preload("res://scripts/alarm_frame.gd").new()
		alarm_frame.size = Vector2(720, Game.H)
		root.add_child(alarm_frame)
	alarm_frame.size = Vector2(720, Game.H)
	alarm_frame.set_on(on)
	if edge_tw:
		edge_tw.kill()
	if on:
		edge_tw = create_tween().set_loops()
		for e in edges:
			edge_tw.parallel().tween_property(e, "color:a", 0.45, 0.25)
		edge_tw.chain().tween_interval(0.01)
		for e in edges:
			edge_tw.parallel().tween_property(e, "color:a", 0.1, 0.25)
	else:
		for e in edges:
			create_tween().tween_property(e, "color:a", 0.0, 0.4)

func boss_intro_banner(boss_name: String, stage_no: int) -> void:
	var b := _tex("banner_boss_warning_incoming", Vector2(660, 371))
	b.position = Vector2(30, Game.H * 0.3 - 185)
	b.scale = Vector2(2.6, 2.6)
	b.rotation = -0.3
	b.modulate.a = 0.0
	root.add_child(b)
	var tw := create_tween()
	tw.tween_property(b, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(b, "rotation", -0.1, 0.25)
	tw.tween_interval(1.25)
	tw.tween_property(b, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(b, "scale", Vector2(0.7, 0.7), 0.25)
	tw.tween_callback(b.queue_free)
	# 側邊快閃：駕駛員驚慌插畫
	var face := _tex(Game.pilot_def().expr + "shocked", Vector2(200, 194))
	face.position = Vector2(-220, Game.H * 0.62)
	root.add_child(face)
	var ft := create_tween()
	ft.tween_interval(0.2)
	ft.tween_property(face, "position:x", 14.0, 0.15)
	ft.tween_interval(0.8)
	ft.tween_property(face, "position:x", -220.0, 0.15)
	ft.tween_callback(face.queue_free)
	set_expr("shocked", 2.5)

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
	if not Game.coop.is_empty():
		# 連線中不能真的暫停（隊友還在打），只能離開
		items = [["RESUME", true, func(): set_paused(false)],
			["LEAVE GAME", false, func(): stage.main.goto_title()]]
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
	if Game.coop.is_empty():
		stage.get_tree().paused = v

# ================= 結算：MISSION CLEAR! =================
func _overlay(col: Color) -> Control:
	var c := Control.new()
	c.size = Vector2(720, Game.H)
	root.add_child(c)
	var dim := ColorRect.new()
	dim.color = col
	dim.size = Vector2(720, Game.H)
	c.add_child(dim)
	return c

func _stat_rows(parent: Control, lines: Array, y: float) -> void:
	for i in lines.size():
		var a := Game.label(lines[i][0], 26, Color(0.6, 0.85, 1.0), 4)
		a.position = Vector2(60, y + i * 44)
		parent.add_child(a)
		var b := Game.label(lines[i][1], 30, Color(1, 0.9, 0.5), 5)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.size = Vector2(260, 40)
		b.position = Vector2(320, y - 2 + i * 44)
		parent.add_child(b)

func show_clear(st: Dictionary) -> void:
	var c := _overlay(Color(0, 0, 0, 0.55))
	var y0 := maxf(20.0, (Game.H - 1180.0) / 2.0)
	_confetti(c)
	_fireworks(c, 8)
	var ban := _tex("banner_mission_clear", Vector2(640, 354))
	ban.position = Vector2(40, y0)
	ban.scale = Vector2(0.2, 0.2)
	ban.rotation = -0.3
	c.add_child(ban)
	var bt := create_tween()
	bt.tween_property(ban, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK)
	bt.parallel().tween_property(ban, "rotation", -0.08, 0.45)
	# 3 顆立體星星
	for i in 3:
		var s := _tex("star_gold" if i < st.stars else "star_gray", Vector2(96, 96))
		s.position = Vector2(200 + i * 112, y0 + 318)
		s.scale = Vector2.ZERO
		c.add_child(s)
		var stw := create_tween()
		stw.tween_interval(0.5 + i * 0.25)
		stw.tween_callback(func(): Game.sfx("sfx_15_ui_upgrade", -6, 0.0))
		stw.tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var p := Game.panel(640, 440)
	p.position = Vector2(40, y0 + 430)
	c.add_child(p)
	# 出擊駕駛員燦笑比讚＋評級徽章
	var e1 := _tex(Game.pilot_def().expr + "smiling", Vector2(170, 164))
	e1.position = Vector2(40, 10)
	p.add_child(e1)
	var pn := Game.label("PILOT " + Game.pilot_def().name, 20, Color(0.7, 0.9, 1.0), 4)
	pn.position = Vector2(232, 70)
	p.add_child(pn)
	var rk := Panel.new()
	rk.size = Vector2(150, 150)
	rk.position = Vector2(450, 14)
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.35, 0.2, 0.02)
	rsb.border_color = Color(1, 0.85, 0.3)
	rsb.set_border_width_all(6)
	rsb.set_corner_radius_all(75)
	rsb.shadow_color = Color(1, 0.8, 0.2, 0.5)
	rsb.shadow_size = 14
	rk.add_theme_stylebox_override("panel", rsb)
	p.add_child(rk)
	var rl := Game.label("RANK", 20, Color(1, 0.9, 0.6), 4)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.size = Vector2(150, 26)
	rl.position = Vector2(0, 14)
	rk.add_child(rl)
	var rv := Game.label(st.rank, 84, Color(1, 0.88, 0.25), 10)
	rv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.size = Vector2(150, 100)
	rv.position = Vector2(0, 30)
	rk.add_child(rv)
	_stat_rows(p, [
		["SCORE", "%d" % st.score],
		["TIME", "%02d:%02d" % [int(st.time) / 60, int(st.time) % 60]],
		["ENEMIES", "%d%%" % st.kill_pct],
		["COINS", "+%d" % st.coins],
		["HI-SCORE", "%d" % Game.high_score],
	], 190)
	var by := y0 + 890
	if stage.stage_index < Game.STAGES.size() - 1:
		var nb := Game.button("NEXT STAGE", true, 460, 84, 34)
		nb.position = Vector2(130, by)
		nb.pressed.connect(func():
			if Game.coop.is_empty():
				stage.main.goto_hangar(stage.stage_index + 1)
			else:
				stage.main.goto_lobby())
		c.add_child(nb)
	else:
		var fin := Game.label("ALL STAGES CLEARED!", 34, Color(0.6, 1, 0.8), 6)
		fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fin.size = Vector2(720, 50)
		fin.position = Vector2(0, by + 14)
		c.add_child(fin)
	_small_buttons(c, by + 100)
	p.scale = Vector2(0.7, 0.7)
	p.pivot_offset = p.size / 2
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)

func _small_buttons(c: Control, y: float) -> void:
	var items := [["RETRY", func(): stage.main.goto_stage(stage.stage_index)],
		["HANGAR", func(): stage.main.goto_hangar(stage.stage_index)],
		["TITLE", func(): stage.main.goto_title()]]
	if not Game.coop.is_empty():
		items = [["LOBBY", func(): stage.main.goto_lobby()], ["TITLE", func(): stage.main.goto_title()]]
	for i in items.size():
		var b := Game.button(items[i][0], false, 196, 70, 28)
		b.position = Vector2(48 + i * 212, y)
		b.pressed.connect(items[i][1])
		c.add_child(b)

func _confetti(c: Control) -> void:
	var p := CPUParticles2D.new()
	p.texture = Game.tex("confetti")
	p.amount = 140
	p.lifetime = 3.2
	p.position = Vector2(360, -20)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 10)
	p.direction = Vector2.DOWN
	p.spread = 25.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 240.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 0.85, 0.2), Color(0.3, 0.8, 1), Color(1, 0.35, 0.6), Color(0.4, 1, 0.5), Color(1, 1, 1)])
	p.color_initial_ramp = g
	c.add_child(p)

func _fireworks(c: Control, n: int) -> void:
	for i in n:
		var tw := create_tween()
		tw.tween_interval(0.2 + i * 0.35)
		tw.tween_callback(func():
			var f := CPUParticles2D.new()
			f.texture = Game.tex("spark")
			f.position = Vector2(randf_range(80, 640), randf_range(80, Game.H * 0.45))
			f.one_shot = true
			f.explosiveness = 1.0
			f.amount = 40
			f.lifetime = 1.0
			f.spread = 180.0
			f.gravity = Vector2(0, 120)
			f.initial_velocity_min = 120.0
			f.initial_velocity_max = 320.0
			f.scale_amount_min = 0.15
			f.scale_amount_max = 0.35
			f.color = Color.from_hsv(randf(), 0.6, 1.0)
			f.emitting = true
			c.add_child(f)
			Game.sfx("sfx_08_explosion_small", -14, 0.1))

# ================= 結算：MISSION FAILED! ＋ CONTINUE? =================
func show_failed(st: Dictionary) -> void:
	var c := _overlay(Color(0, 0, 0, 0.5))
	var emer := ColorRect.new()
	emer.color = Color(1, 0, 0, 0.12)
	emer.size = Vector2(720, Game.H)
	emer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(emer)
	var et := emer.create_tween().set_loops()
	et.tween_property(emer, "color:a", 0.32, 0.45)
	et.tween_property(emer, "color:a", 0.08, 0.45)
	stage.shake = 30.0
	var y0 := maxf(20.0, (Game.H - 1120.0) / 2.0)
	var ban := _tex("banner_mission_failed", Vector2(660, 371))
	ban.position = Vector2(30, y0)
	ban.scale = Vector2(2.4, 2.4)
	ban.rotation = 0.25
	ban.modulate.a = 0.0
	c.add_child(ban)
	var bt := create_tween()
	bt.tween_property(ban, "modulate:a", 1.0, 0.06)
	bt.parallel().tween_property(ban, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	bt.parallel().tween_property(ban, "rotation", 0.07, 0.22)
	bt.tween_callback(func(): Game.sfx("sfx_09_explosion_boss", -4))
	var p := Game.panel(640, 300)
	p.position = Vector2(40, y0 + 380)
	c.add_child(p)
	var face := _tex(Game.pilot_def().expr + "shocked", Vector2(200, 194))
	face.position = Vector2(20, 24)
	p.add_child(face)
	var pl := Game.label("STAGE PROGRESS", 22, Color(0.6, 0.85, 1.0), 4)
	pl.position = Vector2(250, 26)
	p.add_child(pl)
	var pv := Game.label("%d%%" % st.progress, 56, Color(1, 0.5, 0.4), 8)
	pv.position = Vector2(250, 52)
	p.add_child(pv)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.15, 0.05, 0.08)
	bar_bg.size = Vector2(350, 18)
	bar_bg.position = Vector2(250, 130)
	p.add_child(bar_bg)
	var bar := ColorRect.new()
	bar.color = Color(1, 0.4, 0.3)
	bar.size = Vector2(350.0 * st.progress / 100.0, 18)
	bar.position = Vector2(250, 130)
	p.add_child(bar)
	var sl := Game.label("SCORE  %d" % st.score, 26, Color(1, 0.9, 0.5), 5)
	sl.position = Vector2(250, 164)
	p.add_child(sl)
	var cl := Game.label("COINS  +%d" % st.coins, 22, Color(1, 0.85, 0.4), 4)
	cl.position = Vector2(250, 204)
	p.add_child(cl)
	var hl := Game.label("HI-SCORE  %d" % Game.high_score, 20, Color(0.7, 0.85, 1.0), 4)
	hl.position = Vector2(250, 240)
	p.add_child(hl)

	# CONTINUE? 09 倒數
	var box := Control.new()
	box.position = Vector2(0, y0 + 710)
	box.size = Vector2(720, 300)
	c.add_child(box)
	var cq := Game.label("CONTINUE?", 46, Color(1, 0.9, 0.4), 8)
	cq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cq.size = Vector2(720, 60)
	box.add_child(cq)
	var num := Game.label("09", 96, Color(1, 0.35, 0.3), 12)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.size = Vector2(720, 110)
	num.position = Vector2(0, 54)
	num.pivot_offset = Vector2(360, 55)
	box.add_child(num)
	var yes := Game.button("CONTINUE", true, 300, 84, 32)
	yes.position = Vector2(50, 180)
	box.add_child(yes)
	var no := Game.button("GIVE UP", false, 300, 84, 32)
	no.position = Vector2(370, 180)
	box.add_child(no)
	var cd := {"n": 9, "done": false}
	var timer := Timer.new()
	timer.wait_time = 1.0
	c.add_child(timer)
	var give_up := func():
		if cd.done:
			return
		cd.done = true
		timer.stop()
		box.queue_free()
		var go := Game.label("GAME OVER", 52, Color(1, 0.4, 0.35), 10)
		go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		go.size = Vector2(720, 70)
		go.position = Vector2(0, y0 + 720)
		c.add_child(go)
		_small_buttons(c, y0 + 820)
	timer.timeout.connect(func():
		cd.n -= 1
		num.text = "%02d" % cd.n
		num.scale = Vector2(1.4, 1.4)
		create_tween().tween_property(num, "scale", Vector2.ONE, 0.2)
		Game.sfx("sfx_14_ui_click", -2, 0.0)
		if cd.n <= 0:
			give_up.call())
	if not Game.coop.is_empty():
		give_up.call()   # 連線雙打沒有接關，回大廳再挑戰
	else:
		timer.start()
	yes.pressed.connect(func():
		if cd.done:
			return
		cd.done = true
		timer.stop()
		c.queue_free()
		stage.continue_game())
	no.pressed.connect(give_up)
