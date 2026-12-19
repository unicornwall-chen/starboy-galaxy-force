extends Control
## 連線大廳（最多 4 人）：開房／輸入房號加入 → 每人選駕駛員與戰機 → 全員準備後房主選關卡出擊
## 名單由房主管理：加入方送自己的選擇（sel），房主整理後廣播完整名單（roster）

var main
var page: Control
var info_l: Label
var code_l: Label
var typed := ""
var my := {"pilot": "eric", "ship": "sf01", "ready": false}
var roster := {}   # slot → {"pilot", "ship", "ready"}（含自己）
const SLOT_COL := [Color(0.35, 0.7, 1.0), Color(1.0, 0.4, 0.4), Color(0.4, 1.0, 0.5), Color(1.0, 0.85, 0.3)]
var stage_i := 0
var ui := {}
var auto := ""   # 自動測試：host / guest

func _ready() -> void:
	size = Vector2(720, Game.H)
	my.pilot = Game.pilot
	my.ship = Game.ship
	stage_i = clampi(Game.unlocked - 1, 0, Game.STAGES.size() - 1)
	if Game.autotest > 0:
		stage_i = Game.autotest - 1   # 自動測試：直接打指定關卡
	var bg := TextureRect.new()
	bg.texture = Game.bg_tex("bg_stage_07_tempest_gas_giant")
	bg.size = Vector2(720, Game.H)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.47, 0.58)
	add_child(bg)
	var t := Game.label("CO-OP ONLINE", 50, Color(1, 0.85, 0.35), 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(720, 70)
	t.position = Vector2(0, maxf(30.0, (Game.H - 1240.0) / 2.0))
	add_child(t)
	info_l = Game.label("", 20, Color(0.75, 0.9, 1), 4)
	info_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_l.size = Vector2(680, 60)
	info_l.position = Vector2(20, t.position.y + 70)
	add_child(info_l)
	Net.status_changed.connect(_on_status)
	Net.message.connect(_on_msg)
	Net.peer_joined.connect(_on_join)
	Net.peer_left.connect(_on_left)
	Net.set_locked(false)
	Game.play_bgm("bgm_02_hangar_shop")
	if Net.is_online():
		_page_team()
		_send_sel()
	else:
		_page_menu()

func _exit_tree() -> void:
	Net.status_changed.disconnect(_on_status)
	Net.message.disconnect(_on_msg)
	Net.peer_joined.disconnect(_on_join)
	Net.peer_left.disconnect(_on_left)

func _top() -> float:
	return maxf(30.0, (Game.H - 1240.0) / 2.0) + 150.0

func _new_page() -> Control:
	if page:
		page.queue_free()
	ui.clear()
	page = Control.new()
	page.size = Vector2(720, Game.H)
	add_child(page)
	return page

# ---------- 第一頁：開房或加入 ----------
func _page_menu() -> void:
	var p := _new_page()
	var y := _top() + 80
	info_l.text = "Play the campaign together, up to 4 players.\nOne creates a room, the others join with the room code."
	var c := Game.button("CREATE ROOM", true, 480, 100, 38)
	c.position = Vector2(120, y)
	c.pressed.connect(func(): _create())
	p.add_child(c)
	var j := Game.button("JOIN ROOM", false, 480, 100, 38)
	j.position = Vector2(120, y + 130)
	j.pressed.connect(_page_join)
	p.add_child(j)
	var b := Game.button("BACK", false, 260, 80, 30)
	b.position = Vector2(230, y + 300)
	b.pressed.connect(func():
		Net.close()
		main.goto_title())
	p.add_child(b)
	if auto == "host":
		_create("1234")
	elif auto == "guest":
		typed = "1234"
		_join()

func _create(code := "") -> void:
	Net.host(code if code != "" else Net.new_code())
	var p := _new_page()
	var y := _top() + 40
	var l := Game.label("ROOM CODE", 26, Color(0.7, 0.85, 1), 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(720, 40)
	l.position = Vector2(0, y)
	p.add_child(l)
	code_l = Game.label(Net.room, 130, Color(1, 0.9, 0.45), 14)
	code_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_l.size = Vector2(720, 170)
	code_l.position = Vector2(0, y + 40)
	p.add_child(code_l)
	var w := Game.label("Tell your friends this code (up to 3 can join).\nWaiting for players...", 22, Color(0.85, 0.9, 1), 4)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w.size = Vector2(720, 70)
	w.position = Vector2(0, y + 220)
	p.add_child(w)
	if OS.has_feature("web"):
		var sh := Game.button("SHARE INVITE LINK", true, 480, 90, 32)
		sh.position = Vector2(120, y + 320)
		sh.pressed.connect(_share)
		p.add_child(sh)
	var b := Game.button("CANCEL", false, 260, 80, 30)
	b.position = Vector2(230, y + 440)
	b.pressed.connect(func():
		Net.close()
		_page_menu())
	p.add_child(b)
	info_l.text = "Opening room..."

func _page_join() -> void:
	typed = ""
	var p := _new_page()
	var y := _top() + 20
	info_l.text = "Enter the 4-digit room code."
	code_l = Game.label("_ _ _ _", 110, Color(1, 0.9, 0.45), 12)
	code_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_l.size = Vector2(720, 140)
	code_l.position = Vector2(0, y)
	p.add_child(code_l)
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", "OK"]
	for i in keys.size():
		var k: String = keys[i]
		var b := Game.button(k, k == "OK", 180, 96, 40)
		b.position = Vector2(80 + (i % 3) * 196, y + 160 + (i / 3) * 110)
		b.pressed.connect(func(): _key(k))
		p.add_child(b)
	var back := Game.button("BACK", false, 260, 80, 30)
	back.position = Vector2(230, y + 620)
	back.pressed.connect(_page_menu)
	p.add_child(back)

func _key(k: String) -> void:
	Game.sfx("sfx_14_ui_click", -6)
	if k == "<":
		typed = typed.substr(0, maxi(0, typed.length() - 1))
	elif k == "OK":
		if typed.length() == 4:
			_join()
		return
	elif typed.length() < 4:
		typed += k
	var s := ""
	for i in 4:
		s += (typed[i] if i < typed.length() else "_") + (" " if i < 3 else "")
	code_l.text = s

# 從邀請連結進來：直接加入
func join_code(code: String) -> void:
	typed = code
	_join()

# 分享邀請連結（LINE 等），不支援分享的瀏覽器就複製到剪貼簿
func _share() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""(function(){var u=location.origin+location.pathname+'?room=%s';
		var t='Join my STAR BOY co-op room %s!';
		if(navigator.share){navigator.share({title:'STAR BOY CO-OP',text:t,url:u}).catch(function(){});}
		else if(navigator.clipboard){navigator.clipboard.writeText(t+' '+u);}})()""" % [Net.room, Net.room])
	info_l.text = "Invite link ready: send it to your friends."

func _join() -> void:
	Net.join(typed)
	info_l.text = "Connecting to room %s..." % typed

# ---------- 連線狀態 ----------
func _on_status(s: String) -> void:
	match s:
		"waiting":
			if ui.has("card0"):
				return   # 組隊頁：最後一位離開時名單會自己更新
			info_l.text = "Room open. Waiting for players..."
		"connecting":
			info_l.text = "Connecting to room %s..." % Net.room
		"connected":
			if ui.has("card0"):
				return
			Game.sfx("sfx_15_ui_upgrade", 0)
			_page_team()
			_send_sel()
		"error":
			if Net.role == "host" and Net.err == "unavailable-id":
				_create()   # 房號撞到別人，換一個
				return
			var why := "Could not connect."
			if Net.err == "peer-unavailable":
				why = "Room %s not found. Check the code." % Net.room
			elif Net.err == "network" or Net.err == "server-error":
				why = "Cannot reach the matchmaking server. Check your internet."
			elif Net.err == "timeout":
				why = "Connection timed out. This network may block direct connections."
			Net.close()
			_page_menu()
			info_l.text = why
		"closed":
			Net.close()
			_page_menu()
			info_l.text = "The host closed the room."

# ---------- 第二頁：組隊 ----------
func _page_team() -> void:
	var p := _new_page()
	var y := _top() - 40
	info_l.text = "ROOM %s   CONNECTED" % Net.room
	if Net.role == "host":
		for sl in Net.peers:
			if not roster.has(sl):
				roster[sl] = {"pilot": "", "ship": "", "ready": false}
	# 四張隊員卡（2×2）
	for k in 4:
		var card := Game.panel(330, 212)
		card.position = Vector2(20 + (k % 2) * 350, y + (k / 2) * 226)
		p.add_child(card)
		var tag := Game.label("%dP%s" % [k + 1, "  HOST" if k == 0 else ""], 20, SLOT_COL[k], 4)
		tag.position = Vector2(16, 8)
		card.add_child(tag)
		var face := TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.size = Vector2(110, 106)
		face.position = Vector2(10, 38)
		card.add_child(face)
		var nm := Game.label("", 22, Color.WHITE, 5)
		nm.position = Vector2(16, 150)
		card.add_child(nm)
		var shp := TextureRect.new()
		shp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shp.size = Vector2(120, 120)
		shp.position = Vector2(190, 30)
		card.add_child(shp)
		var sn := Game.label("", 12, Color(1, 0.8, 0.4), 3)
		sn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sn.size = Vector2(170, 22)
		sn.position = Vector2(160, 152)
		card.add_child(sn)
		var rd := Game.label("", 20, Color(0.5, 1, 0.6), 5)
		rd.position = Vector2(16, 178)
		card.add_child(rd)
		ui["card%d" % k] = {"panel": card, "face": face, "name": nm, "ship": shp, "sname": sn, "ready": rd}
	y += 456
	# 自己的駕駛員
	var pl := Game.label("YOUR PILOT", 18, Color(0.6, 0.85, 1), 4)
	pl.position = Vector2(26, y)
	p.add_child(pl)
	var px := 20.0
	for pid in Game.PILOTS.keys():
		var b := Button.new()
		b.size = Vector2(160, 120)
		b.position = Vector2(px, y + 28)
		var f := TextureRect.new()
		f.texture = Game.tex(Game.PILOTS[pid].expr + "determined")
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.size = Vector2(100, 96)
		f.position = Vector2(30, 4)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(f)
		var n := Game.label(Game.PILOTS[pid].name, 16, Color.WHITE, 4)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size = Vector2(160, 20)
		n.position = Vector2(0, 98)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		var pidc: String = pid
		b.pressed.connect(func():
			my.pilot = pidc
			my.ready = false
			_send_sel())
		p.add_child(b)
		ui["pilot_" + pid] = b
		px += 172
	y += 156
	# 自己的戰機（只能選已購買的）
	var sl := Game.label("YOUR SHIP", 18, Color(0.6, 0.85, 1), 4)
	sl.position = Vector2(26, y)
	p.add_child(sl)
	var lb := Game.button("<", false, 80, 70, 34)
	lb.position = Vector2(20, y + 28)
	lb.pressed.connect(func(): _cycle_ship(-1))
	p.add_child(lb)
	var shl := Game.label("", 22, Color.WHITE, 5)
	shl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shl.size = Vector2(500, 70)
	shl.position = Vector2(110, y + 40)
	p.add_child(shl)
	ui["ship_l"] = shl
	var rb := Game.button(">", false, 80, 70, 34)
	rb.position = Vector2(620, y + 28)
	rb.pressed.connect(func(): _cycle_ship(1))
	p.add_child(rb)
	y += 106
	# 關卡（房主選）
	var stl := Game.label("STAGE  (host chooses)", 18, Color(0.6, 0.85, 1), 4)
	stl.position = Vector2(26, y)
	p.add_child(stl)
	var st := Game.label("", 24, Color(1, 0.85, 0.35), 5)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.size = Vector2(500, 70)
	st.position = Vector2(110, y + 40)
	p.add_child(st)
	ui["stage_l"] = st
	if Net.role == "host":
		var sb1 := Game.button("<", false, 80, 70, 34)
		sb1.position = Vector2(20, y + 28)
		sb1.pressed.connect(func(): _cycle_stage(-1))
		p.add_child(sb1)
		var sb2 := Game.button(">", false, 80, 70, 34)
		sb2.position = Vector2(620, y + 28)
		sb2.pressed.connect(func(): _cycle_stage(1))
		p.add_child(sb2)
	y += 110
	# 準備／出擊
	var rdy := Game.button("READY", false, 300, 90, 34)
	rdy.position = Vector2(20, y)
	rdy.pressed.connect(func():
		my.ready = not my.ready
		Game.sfx("sfx_14_ui_click", -2)
		_send_sel())
	p.add_child(rdy)
	ui["ready_b"] = rdy
	var go := Game.button("LAUNCH!", true, 360, 90, 38)
	go.position = Vector2(340, y)
	go.pressed.connect(_start)
	p.add_child(go)
	ui["go_b"] = go
	var lv := Game.button("LEAVE ROOM", false, 300, 70, 26)
	lv.position = Vector2(210, y + 110)
	lv.pressed.connect(func():
		Net.close()
		_page_menu())
	p.add_child(lv)
	_refresh()
	if auto != "":
		my.ready = true
		_send_sel()

func _owned_ships() -> Array:
	return Game.SHIPS.keys().filter(func(s): return Game.owns(s))

func _cycle_ship(dir: int) -> void:
	var list := _owned_ships()
	var i := wrapi(list.find(my.ship) + dir, 0, list.size())
	my.ship = list[i]
	my.ready = false
	Game.sfx("sfx_15_ui_upgrade", -8)
	_send_sel()

func _cycle_stage(dir: int) -> void:
	stage_i = wrapi(stage_i + dir, 0, Game.unlocked)
	Game.sfx("sfx_14_ui_click", -6)
	_send_sel()

func _send_sel() -> void:
	Game.pilot = my.pilot
	Game.ship = my.ship
	if Net.role == "host":
		roster[0] = my.duplicate()
		_broadcast_roster()
	else:
		Net.send({"t": "sel", "pilot": my.pilot, "ship": my.ship, "ready": my.ready})
	_refresh()

# 房主：把完整名單＋關卡送給所有人
func _broadcast_roster() -> void:
	for sl in roster.keys():
		if sl != 0 and not Net.peers.has(sl):
			roster.erase(sl)
	Net.send({"t": "roster", "r": roster, "stage": stage_i})

func _on_join(sl: int) -> void:
	roster[sl] = {"pilot": "", "ship": "", "ready": false}
	Game.sfx("sfx_15_ui_upgrade", -4)
	_broadcast_roster()
	_refresh()

func _on_left(sl: int) -> void:
	roster.erase(sl)
	_broadcast_roster()
	_refresh()

func _on_msg(m: Dictionary) -> void:
	match m.t:
		"sel":
			if Net.role != "host":
				return
			roster[int(m._from)] = {"pilot": m.pilot, "ship": m.ship, "ready": m.ready}
			_broadcast_roster()
			_refresh()
			_maybe_shot()
			if auto == "host" and _all_ready() and roster.size() >= main.coop_n and not main.lobby_shot:
				get_tree().create_timer(0.5).timeout.connect(_start)
		"roster":
			roster.clear()
			for k in m.r.keys():
				roster[int(k)] = m.r[k]
			roster[Net.slot] = my.duplicate()
			stage_i = int(m.stage)
			_refresh()
			_maybe_shot()
		"start":
			roster.clear()
			for k in m.r.keys():
				roster[int(k)] = m.r[k]
			_go(int(m.stage))

func _maybe_shot() -> void:
	if not main.lobby_shot or has_meta("shot") or roster.size() < maxi(2, main.coop_n):
		return
	for sl in roster:
		if roster[sl].pilot == "":
			return
	set_meta("shot", true)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/tmp/sb_shots")
	get_viewport().get_texture().get_image().save_png("/tmp/sb_shots/lobby_%s%d.png" % [auto, Net.slot])
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()

func _all_ready() -> bool:
	if roster.size() < 2:
		return false
	for sl in roster:
		if not roster[sl].ready or roster[sl].pilot == "":
			return false
	return true

func _refresh() -> void:
	if not ui.has("card0"):
		return
	if Net.slot >= 0:
		roster[Net.slot] = my.duplicate()
	info_l.text = "ROOM %s   %d / 4 PLAYERS" % [Net.room, roster.size()]
	for k in 4:
		var c: Dictionary = ui["card%d" % k]
		var s: Dictionary = roster.get(k, {})
		c.panel.modulate = Color(1, 1, 1, 1) if not s.is_empty() else Color(1, 1, 1, 0.45)
		if k == Net.slot:
			c.panel.modulate = Color(1.1, 1.1, 1.2)
		if s.is_empty() or s.pilot == "":
			c.face.texture = null
			c.name.text = "..." if not s.is_empty() else "EMPTY"
			c.ship.texture = null
			c.sname.text = ""
			c.ready.text = ""
			continue
		c.face.texture = Game.tex(Game.PILOTS[s.pilot].expr + ("smiling" if s.ready else "determined"))
		c.name.text = Game.PILOTS[s.pilot].name + ("  (YOU)" if k == Net.slot else "")
		c.ship.texture = Game.tex(Game.SHIPS[s.ship].tex)
		c.ship.flip_v = Game.SHIPS[s.ship].flip
		c.sname.text = Game.SHIPS[s.ship].name
		c.ready.text = "READY!" if s.ready else ""
	for pid in Game.PILOTS.keys():
		_style(ui["pilot_" + pid], pid == my.pilot)
	ui.ship_l.text = Game.SHIPS[my.ship].name
	ui.stage_l.text = "%02d  %s" % [stage_i + 1, Game.STAGES[stage_i].name]
	ui.ready_b.text = "CANCEL" if my.ready else "READY"
	var can: bool = Net.role == "host" and _all_ready()
	ui.go_b.disabled = not can
	ui.go_b.text = "LAUNCH!" if Net.role == "host" else "HOST LAUNCHES"
	if Net.role == "host" and not can:
		ui.go_b.text = "WAIT PLAYERS" if roster.size() < 2 else "WAIT READY"

func _style(b: Button, on: bool) -> void:
	if b.has_method("set_selected"):
		b.set_selected(on)
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.12, 0.25, 0.9) if not on else Color(0.3, 0.22, 0.05, 0.95)
	sb.border_color = Color(1, 0.85, 0.3) if on else Color(0.35, 0.55, 0.8)
	sb.set_border_width_all(5 if on else 3)
	sb.set_corner_radius_all(14)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)

func _start() -> void:
	if Net.role != "host" or not _all_ready():
		return
	Net.set_locked(true)
	Net.send({"t": "start", "stage": stage_i, "r": roster})
	_go(stage_i)

func _go(i: int) -> void:
	var r := {}
	for k in roster:
		r[int(k)] = {"pilot": roster[k].pilot, "ship": roster[k].ship}
	Game.coop = {"role": Net.role, "slot": Net.slot, "roster": r, "n": r.size()}
	Game.sortie = {}
	main.goto_stage(i)
