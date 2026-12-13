extends Node
## 連線雙打的網路層
## 網頁版：用 PeerJS（WebRTC 直連，免伺服器）——JS 端在 web_extra/net.js
## 電腦版：用本機 TCP（只給開發測試，兩個視窗互連）
## 訊息一律是 Dictionary，用 var_to_bytes 編碼

signal status_changed(s: String)
signal message(m: Dictionary)

const PREFIX := "starboygf-"
const TCP_PORT := 47123

var role := ""            # "" / "host" / "guest"
var room := ""
var status := "idle"      # idle, opening, waiting, connecting, connected, closed, error
var err := ""
var rtt := 0.1            # 來回延遲（秒）
var _web := false
var _ping_t := 0.0
var _clock := 0.0
# 電腦版 TCP
var _srv: TCPServer
var _tcp: StreamPeerTCP
var _buf := PackedByteArray()

func _ready() -> void:
	_web = OS.has_feature("web")
	process_mode = Node.PROCESS_MODE_ALWAYS

func is_online() -> bool:
	return status == "connected"

func now() -> float:
	return _clock

func new_code() -> String:
	return "%04d" % (randi() % 9000 + 1000)

func host(code: String) -> void:
	close()
	role = "host"
	room = code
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
	_set_status("opening")
	if _web:
		JavaScriptBridge.eval("SBNet.join('%s%s')" % [PREFIX, code])
	else:
		_tcp = StreamPeerTCP.new()
		_tcp.connect_to_host("127.0.0.1", TCP_PORT)
		_set_status("connecting")

func close() -> void:
	if _web:
		JavaScriptBridge.eval("SBNet.reset()")
	if _tcp:
		_tcp.disconnect_from_host()
	if _srv:
		_srv.stop()
	_tcp = null
	_srv = null
	_buf.clear()
	role = ""
	_set_status("idle")

func send(m: Dictionary) -> void:
	if status != "connected":
		return
	var b := var_to_bytes(m)
	if _web:
		JavaScriptBridge.eval("SBNet.send('%s')" % Marshalls.raw_to_base64(b))
	elif _tcp:
		var hdr := PackedByteArray()
		hdr.resize(4)
		hdr.encode_u32(0, b.size())
		_tcp.put_data(hdr + b)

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

func _handle(b: PackedByteArray) -> void:
	var m = bytes_to_var(b)
	if typeof(m) != TYPE_DICTIONARY:
		return
	match m.get("t", ""):
		"ping":
			send({"t": "pong", "ts": m.ts})
		"pong":
			rtt = lerpf(rtt, clampf(_clock - float(m.ts), 0.0, 1.0), 0.3)
		_:
			message.emit(m)

func _poll_web() -> void:
	var st = JavaScriptBridge.eval("SBNet.status")
	if typeof(st) == TYPE_STRING and st != status:
		if st == "error":
			err = str(JavaScriptBridge.eval("SBNet.err"))
		_set_status(st)
	var s = JavaScriptBridge.eval("SBNet.poll()")
	if typeof(s) != TYPE_STRING or s == "":
		return
	for line in s.split("\n", false):
		_handle(Marshalls.base64_to_raw(line))

func _poll_tcp() -> void:
	if _srv and _tcp == null and _srv.is_connection_available():
		_tcp = _srv.take_connection()
		_set_status("connected")
	if _tcp == null:
		return
	_tcp.poll()
	var s := _tcp.get_status()
	if s == StreamPeerTCP.STATUS_CONNECTED:
		if status != "connected":
			_set_status("connected")
		var n := _tcp.get_available_bytes()
		if n > 0:
			var r := _tcp.get_data(n)
			if r[0] == OK:
				_buf.append_array(r[1])
		while _buf.size() >= 4:
			var len := _buf.decode_u32(0)
			if _buf.size() < 4 + len:
				break
			_handle(_buf.slice(4, 4 + len))
			_buf = _buf.slice(4 + len)
	elif s == StreamPeerTCP.STATUS_ERROR or (s == StreamPeerTCP.STATUS_NONE and status == "connected"):
		_set_status("closed")
