extends Node
## 畫面切換：標題 ↔ 關卡

const TitleScript = preload("res://scripts/title.gd")
const StageScript = preload("res://scripts/stage.gd")
const HangarScript = preload("res://scripts/hangar.gd")
const LobbyScript = preload("res://scripts/lobby.gd")
const SplashScript = preload("res://scripts/walldy_splash.gd")

var current: Node = null
var lobby_shot := false
var coop_auto := ""   # 自動測試連線：host / guest
var coop_n := 2       # 自動測試：房主等幾人到齊才出擊（--coopn=4）

func _ready() -> void:
	Game.h_changed.connect(_on_h_changed)
	# 自動測試模式：godot --path . -- --autotest=1
	# 先讀測試參數（駕駛員／戰機），再處理截圖模式
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ship="):
			Game.ship = a.split("=")[1]
		if a.begins_with("--pilot="):
			Game.pilot = a.split("=")[1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			Game.autotest = int(a.split("=")[1])
		if a == "--bossgif":
			Game.autotest_boss = true
			Game.autotest_gif = true
		if a == "--bossonly":
			Game.autotest_boss = true
		if a == "--lobbyshot":
			lobby_shot = true
		if a.begins_with("--coop="):
			coop_auto = a.split("=")[1]
		if a.begins_with("--coopn="):
			coop_n = int(a.split("=")[1])
		if a == "--shiptest":
			Game.autotest_ship = true
		if a == "--die":
			Game.autotest_die = true
		if a.begins_with("--ship="):
			Game.ship = a.split("=")[1]
		if a.begins_with("--pilot="):
			Game.pilot = a.split("=")[1]
		if a == "--hangarshot":
			goto_hangar(0)
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/sb_shots/0_hangar.png")
			get_tree().quit()
			return
		if a == "--splashshot":   # 開機動畫截圖（固定時間點）
			goto_splash()
			current.frozen = true
			DirAccess.make_dir_recursive_absolute("/tmp/sb_shots")
			for tt in [0.6, 1.1, 1.45, 1.9, 2.3, 2.7, 3.4]:
				current.t = tt
				current.queue_redraw()
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("/tmp/sb_shots/splash_%d.png" % int(tt * 100))
			get_tree().quit()
			return
		if a == "--titlegif":
			goto_title()
			DirAccess.make_dir_recursive_absolute("/tmp/sb_gif")
			for n in 18:
				await get_tree().create_timer(0.12).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("/tmp/sb_gif/t%02d.jpg" % n)
			var tt = get_child(get_child_count() - 1)
			if tt.has_method("_open_select"):
				tt._open_select()
				for n in 5:
					await get_tree().create_timer(0.12).timeout
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("/tmp/sb_gif/s%02d.jpg" % n)
			get_tree().quit()
			return
		if a == "--titleshot":
			goto_title()
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/sb_shots/0_title.png")
			get_tree().quit()
			return
	# 網頁版：網址帶 ?room=1234 就直接開大廳加入那個房間（朋友傳來的邀請連結）
	var join_room := ""
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("(function(){var q=new URLSearchParams(location.search);return (q.get('coop')||'')+'|'+(q.get('room')||'')+'|'+(q.get('autotest')||'')+'|'+(q.get('coopn')||'');})()")
		if typeof(q) == TYPE_STRING:
			var parts: PackedStringArray = q.split("|")
			if parts[0] != "":
				coop_auto = parts[0]
			if parts[2] != "":
				Game.autotest = int(parts[2])
			if parts.size() > 3 and parts[3] != "":
				coop_n = int(parts[3])
			if parts[1].length() == 4 and parts[1].is_valid_int():
				join_room = parts[1]
	if join_room != "":
		goto_lobby()
		current.join_code(join_room)
	elif coop_auto != "":
		goto_lobby()
	elif Game.autotest > 0:
		goto_stage(Game.autotest - 1)
	else:
		goto_splash()

func _on_h_changed() -> void:
	# 畫面高度改變（例如進入全螢幕）時，標題與機庫重新排版
	await get_tree().process_frame
	if current is TitleScript:
		goto_title()
	elif current is HangarScript:
		goto_hangar(current.target_stage)

func _swap(n: Node) -> void:
	get_tree().paused = false
	if current:
		current.queue_free()
	current = n
	add_child(n)

func goto_lobby() -> void:
	Game.coop = {}
	var l = LobbyScript.new()
	l.main = self
	l.auto = coop_auto
	_swap(l)

## 開機動畫：每次開遊戲只播一次（邀請連結、自動測試不播）
func goto_splash() -> void:
	var sp = SplashScript.new()
	sp.sound = Game.sfx_on
	sp.finished.connect(goto_title)
	_swap(sp)

func goto_title() -> void:
	Game.coop = {}
	Net.close()
	var t = TitleScript.new()
	t.main = self
	_swap(t)

func goto_hangar(i: int) -> void:
	var h = HangarScript.new()
	h.target_stage = clampi(i, 0, Game.STAGES.size() - 1)
	h.main = self
	_swap(h)

func goto_stage(i: int) -> void:
	var s = StageScript.new()
	s.stage_index = clampi(i, 0, Game.STAGES.size() - 1)
	s.main = self
	_swap(s)
