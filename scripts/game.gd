extends Node
## 全域：關卡資料、音效、存檔、共用小工具

const STAGES := [
	{"name": "ORBITAL DEFENSE", "bg": "bg_stage_01_orbital_defense", "boss": "boss_01_iron_vulture", "boss_name": "IRON VULTURE"},
	{"name": "ASTEROID BELT", "bg": "bg_stage_02_asteroid_belt", "boss": "boss_02_asteroid_crusher", "boss_name": "ASTEROID CRUSHER"},
	{"name": "NEBULA CITADEL", "bg": "bg_stage_03_nebula_citadel", "boss": "boss_03_void_leviathan", "boss_name": "VOID LEVIATHAN"},
	{"name": "FROST RING", "bg": "bg_stage_04_frost_ring", "boss": "boss_04_frost_valkyrie", "boss_name": "FROST VALKYRIE"},
	{"name": "INFERNO SECTOR", "bg": "bg_stage_05_inferno_sector", "boss": "boss_05_inferno_phoenix", "boss_name": "INFERNO PHOENIX"},
	{"name": "ABANDONED SHIPYARD", "bg": "bg_stage_06_abandoned_shipyard", "boss": "boss_06_gemini_dreadnought", "boss_name": "GEMINI DREADNOUGHT"},
	{"name": "TEMPEST GAS GIANT", "bg": "bg_stage_07_tempest_gas_giant", "boss": "boss_07_tempest_carrier", "boss_name": "TEMPEST CARRIER"},
	{"name": "DARK MATTER RIFT", "bg": "bg_stage_08_dark_matter_rift", "boss": "boss_08_phantom_eye", "boss_name": "PHANTOM EYE"},
	{"name": "IMPERIAL STAR GATE", "bg": "bg_stage_09_imperial_star_gate", "boss": "boss_09_judgment_bastion", "boss_name": "JUDGMENT BASTION"},
	{"name": "VOID THRONE CORE", "bg": "bg_stage_10_void_throne_core", "boss": "boss_10_emperor_omega", "boss_name": "EMPEROR OMEGA"},
]


# ---------- 駕駛員（v3） ----------
const PILOTS := {
	"eric": {"name": "ERIC", "call": "BLUE COMET", "expr": "eric_expr_", "cockpit": "eric_cockpit",
		"passive": "HOT-BLOODED ASSAULT", "desc": "Main gun damage +10%"},
	"ariel": {"name": "ARIEL", "call": "STELLA VALKYRIE", "expr": "ariel_expr_", "cockpit": "ariel_cockpit",
		"passive": "STARLIGHT RESONANCE", "desc": "Wingman fire rate +15%\nUltimate recharge -10%"},
	"wallace": {"name": "WALLACE", "call": "IRON EAGLE", "expr": "wallace_expr_", "cockpit": "wallace_cockpit",
		"passive": "IRON VETERAN", "desc": "Starts with +1 shield\nInvincible 3 sec after a hit"},
	"mandy": {"name": "MANDY", "call": "FLEET ENGINEER", "expr": "mandy_expr_", "cockpit": "mandy_cockpit",
		"passive": "FIELD ENGINEER", "desc": "Repairs 1 HP every 40 sec\nAll items fly to you"},
}

# ---------- 四大主力戰機（v3） ----------
# stats：POWER / SPEED / ARMOR（1~5 格）
const SHIPS := {
	"sf01": {"price": 0, "name": "SF-01 BLUE COMET", "role": "BALANCED ALL-ROUNDER", "tex": "ship_sf01", "flip": true,
		"hp": 5, "speed": 560.0, "stats": [3, 3, 3], "wing": "wing_sf01", "card": "ult_01_mega_star_nova",
		"weapon": "Twin blue plasma cannon. Lv.4+ adds micro homing missiles, Lv.5 fires 7 gold-blue beams.",
		"ult": "MEGA STAR NOVA", "ult_short": "STAR NOVA", "ult_icon": "icon_starlight_nova",
		"ult_desc": "A giant plasma nuke detonates mid-screen. 360 shockwave clears every enemy bullet."},
	"sf02": {"price": 800, "name": "SF-02 CRIMSON PHOENIX", "role": "HYPER-SPEED PIERCING LASER", "tex": "ship_sf02", "flip": false,
		"hp": 5, "speed": 650.0, "stats": [4, 5, 2], "wing": "wing_sf02", "card": "ult_02_crimson_phoenix_overdrive",
		"weapon": "Twin crimson rail lasers. Extremely fast fire that pierces straight through enemies.",
		"ult": "PHOENIX OVERDRIVE", "ult_short": "OVERDRIVE", "ult_icon": "icon_mega_bomb",
		"ult_desc": "4 sec invincible. Phoenix wings ignite and twin hyper-rail beams melt everything ahead."},
	"sf03": {"price": 1200, "name": "SF-03 EMERALD TITAN", "role": "HEAVY ARMOR & MISSILE FORTRESS", "tex": "ship_sf03", "flip": false,
		"hp": 5, "speed": 470.0, "stats": [5, 2, 5], "wing": "wing_sf03", "card": "ult_03_titan_missile_barrage",
		"weapon": "Wide emerald plasma scatter plus shoulder pods of red-head homing missiles. Heavy armor: starts with +1 shield.",
		"ult": "TITAN MISSILE BARRAGE", "ult_short": "BARRAGE", "ult_icon": "icon_mega_bomb",
		"ult_desc": "Hex fortress shield deploys while 24 homing micro-missiles saturate the screen."},
	"sf04": {"price": 1500, "name": "SF-04 STELLA VALKYRIE", "role": "HIGH-MOBILITY PRISM & FUNNELS", "tex": "ship_sf04", "flip": false,
		"hp": 5, "speed": 620.0, "stats": [3, 4, 3], "wing": "wing_sf04", "card": "ult_04_stella_prism_constellation",
		"weapon": "Ice-blue prism beams. From Lv.3, auto-homing star shards join the attack.",
		"ult": "STELLA PRISM CONSTELLATION", "ult_short": "CONSTELLATION", "ult_icon": "icon_starlight_nova",
		"ult_desc": "6 crescent funnels form a star. Prism lasers shred enemies and turn bullets into score."},
	"sf05": {"price": 1800, "name": "SF-05 THUNDER FALCON", "role": "CHAIN LIGHTNING INTERCEPTOR", "tex": "ship_sf05", "flip": false,
		"hp": 5, "speed": 600.0, "stats": [4, 4, 2], "wing": "wing_sf05", "card": "ult_05_thunderstorm",
		"weapon": "Chain lightning bolts: every hit arcs to 2-4 nearby enemies. Tesla orbs zap anything close.",
		"ult": "THUNDERSTORM", "ult_short": "THUNDER", "ult_icon": "icon_starlight_nova",
		"ult_desc": "4 sec lightning storm. Bolts strike every enemy on screen again and again."},
	"sf06": {"price": 2000, "name": "SF-06 SHADOW VIPER", "role": "STEALTH POISON ASSASSIN", "tex": "ship_sf06", "flip": false,
		"hp": 5, "speed": 640.0, "stats": [3, 5, 2], "wing": "wing_sf06", "card": "ult_06_shadow_strike",
		"weapon": "High-speed venom needles. Poison deals damage for 3 sec and stacks. Twin blade discs orbit and cut bullets.",
		"ult": "SHADOW STRIKE", "ult_short": "SHADOW", "ult_icon": "icon_mega_bomb",
		"ult_desc": "3 sec stealth and invincible, then a full-screen shadow slash cuts down everything."},
	"sf07": {"price": 2200, "name": "SF-07 AURORA GUARDIAN", "role": "SHIELD & REFLECT DEFENDER", "tex": "ship_sf07", "flip": false,
		"hp": 5, "speed": 500.0, "stats": [3, 2, 5], "wing": "wing_sf07", "card": "ult_07_aurora_wall",
		"weapon": "Wave beams. The nose shield eats bullets in front: every 20 absorbed charges 1 ultimate. Shield drones block bullets.",
		"ult": "AURORA WALL", "ult_short": "AURORA", "ult_icon": "icon_prism_barrier",
		"ult_desc": "5 sec giant aurora wall in front of you. Every enemy bullet bounces back at the enemy."},
	"sf08": {"price": 2500, "name": "SF-08 NOVA SINGULARITY", "role": "GRAVITY CONTROL", "tex": "ship_sf08", "flip": false,
		"hp": 5, "speed": 560.0, "stats": [5, 3, 3], "wing": "wing_sf08", "card": "ult_08_singularity",
		"weapon": "Gravity orbs swallow enemy bullets along their path. Gravity cores slow nearby bullets by 50%.",
		"ult": "SINGULARITY", "ult_short": "BLACK HOLE", "ult_icon": "icon_starlight_nova",
		"ult_desc": "A giant black hole opens mid-screen for 4 sec, devouring bullets and small enemies."},
}

# ---------- 出擊前購買（每次出擊扣款） ----------
const SHOP := {
	"pow2": {"name": "START POW Lv.2", "cost": 150},
	"pow3": {"name": "START POW Lv.3", "cost": 400},
	"shield": {"name": "EXTRA SHIELD +1", "cost": 120},
	"ult": {"name": "EXTRA ULTIMATE +1", "cost": 250},
	"magnet": {"name": "ITEM MAGNET", "cost": 80},
}

var coop := {}               # 連線雙打中：{role, mate_pilot, mate_ship}
var autotest_ship := false  # --shiptest：滿火力測試武器與絕招
var pilot := "eric"
var ship := "sf01"
var owned: Array = ["sf01"]  # 已購買的戰機
var sortie := {}           # 本次出擊買的東西：{"pow": 1~3, "shield": bool, "ult": bool, "magnet": bool}

const SAVE_PATH := "user://save.cfg"

var H := 1280.0             # 實際畫面高度（寬固定 720，高依手機比例延伸）
var autotest_die := false
var autotest_boss := false
var autotest_gif := false
var autotest := 0          # >0 = 自動測試（自動駕駛＋截圖）
var bgm_on := true
var sfx_on := true
var high_score := 0
var unlocked := 1
var coins := 0
var stars := {}            # stage_index(str) -> 最佳星數

var _bgm: AudioStreamPlayer
## 安卓手機網頁版：改由瀏覽器自己混音（Sample 模式），避免遊戲忙的時候聲音斷斷續續、爆音
## 這個模式不能用自訂匯流排與殘響等效果，所以改走 Master、不做左右定位、音樂壓低改調播放器音量
var low_audio := false
const BGM_DB := -8.0
var _sfx: Array = []
var _sfx_i := 0
var _last_play := {}
var _cur_bgm := ""
var _tex_cache := {}
var explosion_frames: SpriteFrames

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	low_audio = _want_low_audio()
	print("AUDIO MODE: ", "sample (browser mix)" if low_audio else "stream")
	if not low_audio:
		_setup_buses()
	_bgm = AudioStreamPlayer.new()
	_bgm.volume_db = bgm_db()
	_bgm.bus = "Master" if low_audio else "Music"
	prep_player(_bgm)
	add_child(_bgm)
	for i in (10 if low_audio else 6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master" if low_audio else "SFX"
		prep_player(p)
		add_child(p)
		_sfx.append(p)
	# 立體聲定位：依音效在畫面上的左右位置分配左右聲道
	for i in 18:
		var q := AudioStreamPlayer2D.new()
		q.attenuation = 0.0          # 不因距離變小聲，只做左右定位
		q.max_distance = 6000.0
		q.panning_strength = 1.6
		add_child(q)
		_sfx2d.append(q)
	explosion_frames = SpriteFrames.new()
	explosion_frames.add_animation("boom")
	explosion_frames.set_animation_loop("boom", false)
	explosion_frames.set_animation_speed("boom", 16)
	for i in range(1, 5):
		explosion_frames.add_frame("boom", tex("vfx_explosion_0%d" % i))
	load_save()
	get_viewport().size_changed.connect(_update_h)
	_update_h()

signal h_changed

func _update_h() -> void:
	var nh := maxf(1280.0, get_viewport().get_visible_rect().size.y)
	if absf(nh - H) > 4.0:
		H = nh
		h_changed.emit()

# ---------- 全螢幕（Android 瀏覽器） ----------
func is_app_mode() -> bool:
	if not OS.has_feature("web"):
		return false
	var r = JavaScriptBridge.eval("window.matchMedia('(display-mode: fullscreen)').matches || window.matchMedia('(display-mode: standalone)').matches", true)
	return bool(r)

func can_fullscreen() -> bool:
	return OS.has_feature("web_android") and not is_app_mode() \
		and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN

func go_fullscreen() -> void:
	if can_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

# ---------- 資源 ----------
func tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load("res://assets/sprites/%s.png" % name)
	return _tex_cache[name]

func card_tex(name: String) -> Texture2D:
	return load("res://assets/cards/%s.jpg" % name)

func owns(sid: String) -> bool:
	return owned.has(sid) or autotest > 0

func buy_ship(sid: String) -> bool:
	var price: int = SHIPS[sid].price
	if owns(sid) or coins < price:
		return false
	coins -= price
	owned.append(sid)
	save()
	return true

func pilot_def() -> Dictionary:
	return PILOTS[pilot]

func ship_def() -> Dictionary:
	return SHIPS[ship]

func sortie_cost(so: Dictionary) -> int:
	var c := 0
	if int(so.get("pow", 1)) == 2: c += SHOP.pow2.cost
	if int(so.get("pow", 1)) == 3: c += SHOP.pow3.cost
	for k in ["shield", "ult", "magnet"]:
		if so.get(k, false): c += SHOP[k].cost
	return c

func bg_tex(name: String) -> Texture2D:
	return load("res://assets/bg/%s.jpg" % name)

# ---------- 音樂 ----------
func play_bgm(name: String, loop := true) -> void:
	if name == _cur_bgm and _bgm.playing:
		return
	_cur_bgm = name
	var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % name)
	s.loop = loop
	_bgm.stream = s
	if bgm_on:
		_bgm.play()

func stop_bgm() -> void:
	_bgm.stop()
	_cur_bgm = ""

func set_bgm_on(v: bool) -> void:
	bgm_on = v
	if v and _bgm.stream:
		_bgm.play()
	else:
		_bgm.stop()
	save()

func set_sfx_on(v: bool) -> void:
	sfx_on = v
	save()

# 安卓網頁版自動開啟；測試用網址加 ?audio=sample 強制開、?audio=stream 強制關
func _want_low_audio() -> bool:
	if not OS.has_feature("web"):
		return false
	var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('audio')||''")
	if q == "sample":
		return true
	if q == "stream":
		return false
	return OS.has_feature("web_android")

func bgm_db() -> float:
	return BGM_DB - 3.0 if low_audio else BGM_DB

## 讓播放器在安卓網頁版交給瀏覽器混音（其他遊戲腳本建立的播放器也要呼叫）
func prep_player(p: Node) -> void:
	if low_audio:
		p.set("playback_type", AudioServer.PLAYBACK_TYPE_SAMPLE)
		p.set("bus", "Master")

# ---------- 立體音效 ----------
# 匯流排：Music（加寬立體聲、可被壓低）／SFX（小空間殘響）／Boom（重低音＋大空間殘響）→ Master（限幅避免爆音）
const BOOM_SFX := ["sfx_09_explosion_boss", "sfx_04_mega_bomb", "sfx_13_boss_warning", "sfx_16_player_hit"]
const UI_SFX := ["sfx_14_ui_click", "sfx_15_ui_upgrade"]
var _sfx2d: Array = []
var _sfx2d_i := 0
var _duck_tw: Tween
var _stream_cache := {}

func _add_bus(name: String, effects: Array) -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, "Master")
	for e in effects:
		AudioServer.add_bus_effect(i, e)

func _setup_buses() -> void:
	if AudioServer.get_bus_index("SFX") >= 0:
		return
	var wide := AudioEffectStereoEnhance.new()
	wide.pan_pullout = 1.35
	_add_bus("Music", [wide])
	var room := AudioEffectReverb.new()
	room.room_size = 0.35
	room.damping = 0.6
	room.wet = 0.12
	room.dry = 1.0
	room.spread = 1.0
	_add_bus("SFX", [room])
	var eq := AudioEffectEQ6.new()
	eq.set_band_gain_db(0, 5.0)    # 32 Hz
	eq.set_band_gain_db(1, 4.0)    # 100 Hz
	var hall := AudioEffectReverb.new()
	hall.room_size = 0.85
	hall.damping = 0.35
	hall.wet = 0.28
	hall.dry = 1.0
	hall.spread = 1.0
	hall.predelay_msec = 40.0
	_add_bus("Boom", [eq, hall])
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.8
	lim.pre_gain_db = -2.0
	AudioServer.add_bus_effect(0, lim)

func _stream(name: String) -> AudioStream:
	if not _stream_cache.has(name):
		_stream_cache[name] = load("res://assets/audio/%s.ogg" % name)
	return _stream_cache[name]

## pos：音效在畫面上的位置（給了就會依左右分配聲道）
func sfx(name: String, vol_db := 0.0, min_gap := 0.04, pos = null) -> void:
	if not sfx_on:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(name, -1.0)) < min_gap:
		return
	_last_play[name] = now
	var bus := "Boom" if name in BOOM_SFX else "SFX"
	if low_audio:
		# 瀏覽器混音沒有限幅器：整體壓低一點，同時大聲的音效疊在一起也不會破音
		var p0: AudioStreamPlayer = _sfx[_sfx_i]
		_sfx_i = (_sfx_i + 1) % _sfx.size()
		p0.stream = _stream(name)
		p0.volume_db = vol_db - 8.0
		p0.pitch_scale = 1.0
		p0.play()
		return
	# 同一個音效每次音高微調，連發時不會像重播錄音（介面音效不變）
	var pitch := 1.0 if name in UI_SFX else randf_range(0.93, 1.07)
	if pos is Vector2:
		var q: AudioStreamPlayer2D = _sfx2d[_sfx2d_i]
		_sfx2d_i = (_sfx2d_i + 1) % _sfx2d.size()
		q.stream = _stream(name)
		q.bus = bus
		q.volume_db = vol_db
		q.pitch_scale = pitch
		q.global_position = Vector2(clampf(pos.x, 0.0, 720.0), H * 0.5)
		q.play()
		return
	var p: AudioStreamPlayer = _sfx[_sfx_i]
	_sfx_i = (_sfx_i + 1) % _sfx.size()
	p.stream = _stream(name)
	p.bus = bus
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

## 暫時壓低背景音樂（放絕招、魔王警告時讓重點音效凸顯）
func duck(db := -10.0, hold := 1.2) -> void:
	if low_audio:
		if _duck_tw:
			_duck_tw.kill()
		_duck_tw = create_tween()
		_duck_tw.tween_property(_bgm, "volume_db", bgm_db() + db, 0.12)
		_duck_tw.tween_interval(hold)
		_duck_tw.tween_property(_bgm, "volume_db", bgm_db(), 0.8)
		return
	var i := AudioServer.get_bus_index("Music")
	if i < 0:
		return
	if _duck_tw:
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_method(func(v): AudioServer.set_bus_volume_db(i, v), AudioServer.get_bus_volume_db(i), db, 0.12)
	_duck_tw.tween_interval(hold)
	_duck_tw.tween_method(func(v): AudioServer.set_bus_volume_db(i, v), db, 0.0, 0.8)

# ---------- 存檔 ----------
func load_save() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) != OK:
		return
	high_score = c.get_value("p", "high_score", 0)
	unlocked = c.get_value("p", "unlocked", 1)
	coins = c.get_value("p", "coins", 0)
	stars = c.get_value("p", "stars", {})
	bgm_on = c.get_value("p", "bgm_on", true)
	sfx_on = c.get_value("p", "sfx_on", true)
	pilot = c.get_value("p", "pilot", "eric")
	ship = c.get_value("p", "ship", "sf01")
	if not PILOTS.has(pilot): pilot = "eric"
	owned = c.get_value("p", "owned", ["sf01"])
	if not owned.has("sf01"): owned.append("sf01")
	if not SHIPS.has(ship) or not owned.has(ship): ship = "sf01"

func save() -> void:
	if autotest > 0:
		return
	var c := ConfigFile.new()
	c.set_value("p", "high_score", high_score)
	c.set_value("p", "unlocked", unlocked)
	c.set_value("p", "coins", coins)
	c.set_value("p", "stars", stars)
	c.set_value("p", "bgm_on", bgm_on)
	c.set_value("p", "sfx_on", sfx_on)
	c.set_value("p", "pilot", pilot)
	c.set_value("p", "ship", ship)
	c.set_value("p", "owned", owned)
	c.save(SAVE_PATH)

# ---------- UI 小工具 ----------
func label(text: String, size: int, color := Color.WHITE, outline := 6) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.15))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

const Button3D := preload("res://scripts/button3d.gd")

func button(text: String, gold := false, w := 420, h := 84, fs := 34) -> Button:
	var b: Button = Button3D.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fs)
	b.gold = gold
	b.shine = gold
	b.base_col = Color(1.0, 0.74, 0.2) if gold else Color(0.16, 0.45, 0.85)
	b.edge_col = Color(1.0, 0.93, 0.6) if gold else Color(0.45, 0.8, 1.0)
	b.text_col = Color(0.25, 0.12, 0.0) if gold else Color.WHITE
	b.pressed.connect(func(): sfx("sfx_14_ui_click", -4))
	return b

func icon_button(texname: String, s := 84) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = tex(texname)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(s, s)
	b.size = Vector2(s, s)
	b.pressed.connect(func(): sfx("sfx_14_ui_click", -4))
	return b

func panel(w: float, h: float) -> Panel:
	var p := Panel.new()
	p.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.1, 0.22, 0.94)
	sb.border_color = Color(0.35, 0.75, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 12
	p.add_theme_stylebox_override("panel", sb)
	return p
