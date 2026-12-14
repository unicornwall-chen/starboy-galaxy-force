extends Control
## 機庫（出擊前）：選駕駛員 ERIC／ARIEL／WALLACE／MANDY、選戰機 SF-01～08、看絕招、購買起始武器與加裝，然後出擊

var main
var target_stage := 0
var ship_ids: Array = []
var ship_i := 0
var sortie := {"pow": 1, "shield": false, "ult": false, "magnet": false}

var pilot_cards := {}
var ship_tex: TextureRect
var ship_name: Label
var ship_role: Label
var stat_bars: Array = []
var weapon_l: Label
var ult_card: TextureRect
var ult_title: Label
var ult_desc: Label
var shop_btns := {}
var cost_l: Label
var coins_l: Label
var launch_b: Button
var lock_l: Label
var pilot_info: Label
var view_ship := "sf01"   # 正在看的戰機（未購買時不會變成出擊機）

func _ready() -> void:
	size = Vector2(720, Game.H)
	ship_ids = Game.SHIPS.keys()
	ship_i = maxi(0, ship_ids.find(Game.ship))

	var bg := TextureRect.new()
	bg.texture = Game.bg_tex("bg_stage_06_abandoned_shipyard")
	bg.size = Vector2(720, Game.H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.4, 0.42, 0.5)
	add_child(bg)

	var y := maxf(10.0, (Game.H - 1260.0) / 2.0)
	var t := Game.label("HANGAR", 46, Color(1, 0.85, 0.35), 8)
	t.position = Vector2(24, y)
	add_child(t)
	var st := Game.label("STAGE %02d  %s" % [target_stage + 1, Game.STAGES[target_stage].name], 20, Color(0.7, 0.9, 1), 4)
	st.position = Vector2(28, y + 56)
	add_child(st)
	coins_l = Game.label("", 26, Color(1, 0.85, 0.35), 5)
	coins_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coins_l.size = Vector2(300, 36)
	coins_l.position = Vector2(400, y + 14)
	add_child(coins_l)

	# ----- 駕駛員（4 位一排，下方顯示選中者的被動） -----
	y += 92
	var px := 20.0
	for pid in Game.PILOTS.keys():
		var d: Dictionary = Game.PILOTS[pid]
		var card := Button.new()
		card.position = Vector2(px, y)
		card.size = Vector2(160, 150)
		var face := TextureRect.new()
		face.texture = Game.tex(d.expr + "determined")
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.size = Vector2(112, 108)
		face.position = Vector2(24, 8)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(face)
		var n := Game.label(d.name, 20, Color.WHITE, 5)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size = Vector2(160, 26)
		n.position = Vector2(0, 116)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(n)
		var pidc: String = pid
		card.pressed.connect(func(): _select_pilot(pidc))
		add_child(card)
		pilot_cards[pid] = card
		px += 172
	pilot_info = Game.label("", 16, Color(0.85, 0.9, 1), 3)
	pilot_info.position = Vector2(26, y + 154)
	pilot_info.size = Vector2(670, 36)
	add_child(pilot_info)
	_select_pilot(Game.pilot, false)

	# ----- 戰機 -----
	y += 192
	var sp := Game.panel(680, 330)
	sp.position = Vector2(20, y)
	add_child(sp)
	ship_tex = TextureRect.new()
	ship_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ship_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ship_tex.size = Vector2(200, 220)
	ship_tex.position = Vector2(60, 60)
	ship_tex.pivot_offset = ship_tex.size / 2
	sp.add_child(ship_tex)
	var tw := ship_tex.create_tween().set_loops()
	tw.tween_property(ship_tex, "position:y", 44.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ship_tex, "position:y", 72.0, 1.2).set_trans(Tween.TRANS_SINE)
	lock_l = Game.label("", 26, Color(1, 0.85, 0.35), 8)
	lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_l.size = Vector2(200, 80)
	lock_l.position = Vector2(60, 130)
	sp.add_child(lock_l)
	var lb := Game.button("<", false, 56, 80, 36)
	lb.position = Vector2(8, 120)
	lb.pressed.connect(func(): _select_ship(ship_i - 1))
	sp.add_child(lb)
	var rb := Game.button(">", false, 56, 80, 36)
	rb.position = Vector2(256, 120)
	rb.pressed.connect(func(): _select_ship(ship_i + 1))
	sp.add_child(rb)
	ship_name = Game.label("", 26, Color.WHITE, 6)
	ship_name.position = Vector2(330, 16)
	sp.add_child(ship_name)
	ship_role = Game.label("", 15, Color(1, 0.8, 0.4), 4)
	ship_role.position = Vector2(332, 54)
	sp.add_child(ship_role)
	var names := ["POWER", "SPEED", "ARMOR"]
	for i in 3:
		var l := Game.label(names[i], 16, Color(0.6, 0.85, 1), 3)
		l.position = Vector2(332, 88 + i * 30)
		sp.add_child(l)
		var pips: Array = []
		for k in 5:
			var r := ColorRect.new()
			r.size = Vector2(36, 14)
			r.position = Vector2(430 + k * 42, 94 + i * 30)
			sp.add_child(r)
			pips.append(r)
		stat_bars.append(pips)
	weapon_l = Game.label("", 15, Color(0.88, 0.92, 1), 3)
	weapon_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_l.size = Vector2(330, 120)
	weapon_l.position = Vector2(332, 186)
	sp.add_child(weapon_l)

	# ----- 絕招 -----
	y += 346
	var up := Game.panel(680, 240)
	up.position = Vector2(20, y)
	add_child(up)
	ult_card = TextureRect.new()
	ult_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ult_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ult_card.size = Vector2(124, 214)
	ult_card.position = Vector2(14, 13)
	up.add_child(ult_card)
	var ul := Game.label("ULTIMATE SKILL", 16, Color(0.6, 0.85, 1), 3)
	ul.position = Vector2(156, 18)
	up.add_child(ul)
	ult_title = Game.label("", 24, Color(1, 0.85, 0.35), 6)
	ult_title.position = Vector2(156, 42)
	up.add_child(ult_title)
	ult_desc = Game.label("", 16, Color(0.9, 0.93, 1), 3)
	ult_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ult_desc.size = Vector2(500, 150)
	ult_desc.position = Vector2(156, 84)
	up.add_child(ult_desc)

	# ----- 出擊前購買 -----
	y += 256
	var sl := Game.label("LOADOUT  (paid per sortie)", 18, Color(0.6, 0.85, 1), 4)
	sl.position = Vector2(24, y)
	add_child(sl)
	cost_l = Game.label("", 20, Color(1, 0.85, 0.35), 4)
	cost_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_l.size = Vector2(300, 30)
	cost_l.position = Vector2(400, y - 2)
	add_child(cost_l)
	y += 32
	var items := [["pow1", "POW Lv.1\nFREE"], ["pow2", "POW Lv.2\n%d" % Game.SHOP.pow2.cost], ["pow3", "POW Lv.3\n%d" % Game.SHOP.pow3.cost]]
	for i in items.size():
		var b := _shop_button(items[i][1])
		b.position = Vector2(20 + i * 230, y)
		var key: String = items[i][0]
		b.pressed.connect(func(): _set_pow(int(key.substr(3))))
		add_child(b)
		shop_btns[key] = b
	y += 82
	var adds := [["shield", "SHIELD +1\n%d" % Game.SHOP.shield.cost], ["ult", "ULTIMATE +1\n%d" % Game.SHOP.ult.cost], ["magnet", "ITEM MAGNET\n%d" % Game.SHOP.magnet.cost]]
	for i in adds.size():
		var b := _shop_button(adds[i][1])
		b.position = Vector2(20 + i * 230, y)
		var key: String = adds[i][0]
		b.pressed.connect(func(): _toggle(key))
		add_child(b)
		shop_btns[key] = b

	# ----- 出擊 -----
	y += 96
	var back := Game.button("BACK", false, 200, 88, 30)
	back.position = Vector2(20, y)
	back.pressed.connect(func(): main.goto_title())
	add_child(back)
	launch_b = Game.button("LAUNCH!", true, 460, 88, 40)
	launch_b.position = Vector2(240, y)
	launch_b.pressed.connect(_launch)
	add_child(launch_b)

	_select_ship(ship_i, false)
	_refresh_shop()
	Game.play_bgm("bgm_02_hangar_shop")

func _shop_button(txt: String) -> Button:
	var b := Game.button(txt, false, 216, 72, 18)
	return b

func _style_selected(b: Button, on: bool) -> void:
	if b.has_method("set_selected"):
		b.set_selected(on)
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.12, 0.25, 0.9) if not on else Color(0.3, 0.22, 0.05, 0.95)
	sb.border_color = Color(1, 0.85, 0.3) if on else Color(0.35, 0.55, 0.8)
	sb.set_border_width_all(5 if on else 3)
	sb.set_corner_radius_all(16)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)

func _select_pilot(pid: String, sound := true) -> void:
	Game.pilot = pid
	for k in pilot_cards:
		_style_selected(pilot_cards[k], k == pid)
	var d: Dictionary = Game.PILOTS[pid]
	if pilot_info:
		pilot_info.text = "%s  [%s]   %s" % [d.call, d.passive, d.desc.replace("\n", "  /  ")]
	if sound:
		Game.sfx("sfx_14_ui_click", -4)

func _select_ship(i: int, sound := true) -> void:
	ship_i = wrapi(i, 0, ship_ids.size())
	view_ship = ship_ids[ship_i]
	if Game.owns(view_ship):
		Game.ship = view_ship
	var d: Dictionary = Game.SHIPS[view_ship]
	var own := Game.owns(view_ship)
	ship_tex.texture = Game.tex(d.tex)
	ship_tex.modulate = Color.WHITE if own else Color(0.35, 0.35, 0.45)
	lock_l.text = "" if own else "LOCKED\n%d COINS" % d.price
	ship_tex.flip_v = d.flip
	ship_name.text = d.name
	ship_role.text = d.role
	for s in 3:
		for k in 5:
			stat_bars[s][k].color = Color(1, 0.8, 0.25) if k < d.stats[s] else Color(0.2, 0.25, 0.35)
	weapon_l.text = "MAIN WEAPON\n" + d.weapon
	ult_card.texture = Game.card_tex(d.card)
	ult_title.text = d.ult
	ult_desc.text = d.ult_desc
	if sound:
		Game.sfx("sfx_15_ui_upgrade", -6)

func _set_pow(n: int) -> void:
	sortie.pow = n
	_refresh_shop()

func _toggle(k: String) -> void:
	sortie[k] = not sortie[k]
	_refresh_shop()

func _refresh_shop() -> void:
	for n in [1, 2, 3]:
		_style_selected(shop_btns["pow%d" % n], sortie.pow == n)
	for k in ["shield", "ult", "magnet"]:
		_style_selected(shop_btns[k], sortie[k])
	var cost := Game.sortie_cost(sortie)
	coins_l.text = "COINS  %d" % Game.coins
	cost_l.text = "COST  %d" % cost
	var ok := cost <= Game.coins
	cost_l.add_theme_color_override("font_color", Color(1, 0.85, 0.35) if ok else Color(1, 0.35, 0.3))
	if not Game.owns(view_ship):
		# 未購買的戰機：出擊鈕變成購買鈕
		var price: int = Game.SHIPS[view_ship].price
		launch_b.disabled = Game.coins < price
		launch_b.text = ("UNLOCK  %d COINS" if Game.coins >= price else "NEED %d COINS") % price
		return
	launch_b.disabled = not ok
	launch_b.text = "LAUNCH!" if ok else "NOT ENOUGH COINS"

func _launch() -> void:
	if not Game.owns(view_ship):
		if Game.buy_ship(view_ship):
			Game.sfx("sfx_15_ui_upgrade", 0)
			_select_ship(ship_i, false)
			_refresh_shop()
		return
	var cost := Game.sortie_cost(sortie)
	if cost > Game.coins:
		return
	Game.coins -= cost
	Game.sortie = sortie.duplicate()
	Game.save()
	main.goto_stage(target_stage)
