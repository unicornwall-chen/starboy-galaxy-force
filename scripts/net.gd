extends Node
## 連線多人（最多 4 人）的網路層
## 星狀連線：房主（slot 0）同時連 1～3 位加入方（slot 1～3），加入方只連房主
## 網頁版：用 PeerJS（WebRTC 直連，免伺服器）——JS 端在 web_extra/net.js
## 電腦版：用本機 TCP（只給開發測試，多個視窗互連）
## 訊息一律是 Dictionary，用 var_to_bytes 編碼；收到的訊息會加上 "_from"（送出者的 slot）

signal status_changed(s: String)
signal message(m: Dictionary)
signal peer_joined(slot: int)
signal peer_left(slot: int)

const PREFIX := "starboygf-"
const TCP_PORT := 47123
const MAX_PLAYERS := 4

var role := ""            # "" / "host" / "guest"
var room := ""
var slot := 0             # 自己的編號：房主 0，加入方 1～3（房主分配）
var peers := {}           # 房主：已連上的加入方 slot → true
var locked := false       # 房主：出擊中不再接受新人
var status := "idle"      # idle, opening, waiting, connecting, connected, closed, error
var err := ""
var rtt := 0.1            # 來回延遲（秒，取最慢的那位）
var _rtts := {}
var _web := false
var _ping_t := 0.0
var _clock := 0.0
# 電腦版 TCP
var _srv: TCPServer
var _tcp: StreamPeerTCP          # 加入方 → 房主
var _buf := PackedByteArray()
var _conns := {}                 # 房主：slot → {"tcp", "buf"}

func _ready() -> void:
	_web = OS.has_feature("web")
	process_mode = Node.PROCESS_MODE_ALWAYS

func is_online() -> bool:
	return status == "connected"

func player_count() -> int:
	return (peers.size() + 1) if role == "host" else 0

func now() -> float:
	return _clock

func new_code() -> String:
	return "%04d" % (randi() % 9000 + 1000)

func host(code: String) -> void:
	close()
	role = "host"
	room = code
	slot = 0
	_set_status("opening")
	if _web:
		JavaScriptBridge.eval("SBNet.host('%s%s')" % [PREFIX, code])
	else:
		_srv = TCPServer.new()
		var e := _srv.listen(TCP_PORT, "127.0.0.1")
		_set_status("waiting" if e == OK else "error")

func join(code: String) -> void:
	close()
	role = "guest"
	room = code
	slot = -1
	_set_status("opening")
	if _web:
		JavaScriptBridge.eval("SBNet.join('%s%s')" % [PREFIX, code])
	else:
		_tcp = StreamPeerTCP.new()
		_tcp.connect_to_host("127.0.0.1", TCP_PORT)
		_set_status("connecting")

func set_locked(on: bool) -> void:
	locked = on
	if _web and role == "host":
		JavaScriptBridge.eval("SBNet.locked=%s" % ("true" if on else "false"))

func close() -> void:
	if _web:
		JavaScriptBridge.eval("SBNet.reset()")
	if _tcp:
		_tcp.disconnect_from_host()
	for s in _conns:
		_conns[s].tcp.disconnect_from_host()
	if _srv:
		_srv.stop()
	_tcp = null
	_srv = null
	_conns.clear()
	_buf.clear()
	peers.clear()
	_rtts.clear()
	locked = false
	role = ""
	slot = 0
	_set_status("idle")

## 房主：送給所有加入方；加入方：送給房主
func send(m: Dictionary) -> void:
	if status != "connected":
		return
	_raw(-1, var_to_bytes(m))

## 房主：只送給某一位
func send_to(to: int, m: Dictionary) -> void:
	if status != "connected" or role != "host":
		return
	_raw(to, var_to_bytes(m))

## 房主：轉送給除了 skip 以外的所有加入方
func send_except(skip: int, m: Dictionary) -> void:
	if status != "connected" or role != "host":
		return
	var b := var_to_bytes(m)
	for s in peers.keys():
		if s != skip:
			_raw(s, b)

func _raw(to: int, b: PackedByteArray) -> void:
	if _web:
		var s64 := Marshalls.raw_to_base64(b)
		if to < 0:
			JavaScriptBridge.eval("SBNet.send('%s')" % s64)
		else:
			JavaScriptBridge.eval("SBNet.sendTo(%d,'%s')" % [to, s64])
		return
	var hdr := PackedByteArray()
	hdr.resize(4)
	hdr.encode_u32(0, b.size())
	if role == "guest":
		if _tcp:
			_tcp.put_data(hdr + b)
	else:
		for s in _conns:
			if to < 0 or s == to:
				_conns[s].tcp.put_data(hdr + b)

func _set_status(s: String) -> void:
	if s == status:
		return
	status = s
	status_changed.emit(s)

func _process(d: float) -> void:
	_clock += d
	if role == "":
		return
	if _web:
		_poll_web()
	else:
		_poll_tcp()
	if status == "connected":
		_ping_t -= d
		if _ping_t <= 0.0:
			_ping_t = 1.0
			send({"t": "ping", "ts": _clock})

# ---------- 加入方進出（房主） ----------
func _peer_open(s: int) -> void:
	peers[s] = true
	_set_status("connected")
	send_to(s, {"t": "hello", "slot": s})
	peer_joined.emit(s)

func _peer_close(s: int) -> void:
	if not peers.has(s):
		return
	peers.erase(s)
	_rtts.erase(s)
	peer_left.emit(s)
	if peers.is_empty() and status == "connected":
		_set_status("waiting")

func _handle(from: int, b: PackedByteArray) -> void:
	var m = bytes_to_var(b)
	if typeof(m) != TYPE_DICTIONARY:
		return
	m["_from"] = from
	match m.get("t", ""):
		"ping":
			if role == "host":
				send_to(from, {"t": "pong", "ts": m.ts})
			else:
				send({"t": "pong", "ts": m.ts})
		"pong":
			_rtts[from] = lerpf(_rtts.get(from, 0.1), clampf(_clock - float(m.ts), 0.0, 1.0), 0.3)
			rtt = 0.0
			for v in _rtts.values():
				rtt = maxf(rtt, v)
		"hello":
			if role == "guest":
				slot = int(m.slot)
				_set_status("connected")
		_:
			message.emit(m)

func _poll_web() -> void:
	var st = JavaScriptBridge.eval("SBNet.status")
	if typeof(st) == TYPE_STRING and st != status:
		if st == "error":
			err = str(JavaScriptBridge.eval("SBNet.err"))
		# 加入方要等房主分配編號（hello）才算連上
		if not (role == "guest" and st == "connected" and slot < 0) and not (role == "host" and st == "connected"):
			_set_status(st)
	var s = JavaScriptBridge.eval("SBNet.poll()")
	if typeof(s) != TYPE_STRING or s == "":
		return
	for line: String in s.split("\n", false):
		var bar := line.find("|")
		if bar < 0:
			continue
		var from := int(line.substr(0, bar))
		var body := line.substr(bar + 1)
		if body == "!open":
			if role == "host":
				_peer_open(from)
		elif body == "!close":
			if role == "host":
				_peer_close(from)
		else:
			_handle(from, Marshalls.base64_to_raw(body))

func _read_tcp(t: StreamPeerTCP, buf: PackedByteArray, from: int) -> PackedByteArray:
	var n := t.get_available_bytes()
	if n > 0:
		var r := t.get_data(n)
		if r[0] == OK:
			buf.append_array(r[1])
	while buf.size() >= 4:
		var len := buf.decode_u32(0)
		if buf.size() < 4 + len:
			break
		_handle(from, buf.slice(4, 4 + len))
		buf = buf.slice(4 + len)
	return buf

func _poll_tcp() -> void:
	if role == "host":
		while _srv and _srv.is_connection_available():
			var c := _srv.take_connection()
			if locked or peers.size() >= MAX_PLAYERS - 1:
				c.disconnect_from_host()
				continue
			var s := 1
			while _conns.has(s):
				s += 1
			_conns[s] = {"tcp": c, "buf": PackedByteArray()}
			_peer_open(s)
		for s in _conns.keys():
			var c: Dictionary = _conns[s]
			c.tcp.poll()
			var st: int = c.tcp.get_status()
			if st == StreamPeerTCP.STATUS_CONNECTED:
				c.buf = _read_tcp(c.tcp, c.buf, s)
			elif st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
				_conns.erase(s)
				_peer_close(s)
		return
	if _tcp == null:
		return
	_tcp.poll()
	var s := _tcp.get_status()
	if s == StreamPeerTCP.STATUS_CONNECTED:
		_buf = _read_tcp(_tcp, _buf, 0)
	elif s == StreamPeerTCP.STATUS_ERROR or (s == StreamPeerTCP.STATUS_NONE and status in ["connected", "connecting"]):
		_set_status("closed" if status == "connected" else "error")
