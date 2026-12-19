// 星際男孩 連線多人（最多 4 人）：PeerJS（WebRTC 直連）膠水層，給 Godot 用 JavaScriptBridge 呼叫
// 房主同時連最多 3 位加入方；收到的資料以 "slot|內容" 一行一筆交給 Godot，進出用 "slot|!open" / "slot|!close"
(function () {
  var ICE = [
    { urls: 'stun:stun.l.google.com:19302' },
    { urls: 'stun:stun1.l.google.com:19302' },
    { urls: 'stun:stun.cloudflare.com:3478' }
  ];
  var MAX_GUESTS = 3;
  function opts() {
    var o = { config: { iceServers: ICE }, debug: 0 };
    // 測試用：網址加 ?peerhost=localhost&peerport=9000 可改連本機配對伺服器
    var q = new URLSearchParams(location.search);
    if (q.get('peerhost')) { o.host = q.get('peerhost'); o.port = +(q.get('peerport') || 9000); o.path = '/'; o.secure = false; }
    return o;
  }
  var N = {
    peer: null, conns: {}, inbox: [], status: 'idle', err: '', isHost: false, locked: false,
    _open: function () {
      for (var k in this.conns) if (this.conns[k].open) return true;
      return false;
    },
    _wire: function (c, slot) {
      var self = this;
      this.conns[slot] = c;
      c.on('open', function () {
        self.status = 'connected';
        if (self.isHost) self.inbox.push(slot + '|!open');
      });
      c.on('data', function (d) { self.inbox.push(slot + '|' + d); });
      c.on('close', function () {
        if (self.conns[slot] !== c) return;
        delete self.conns[slot];
        if (self.isHost) {
          self.inbox.push(slot + '|!close');
          if (!self._open()) self.status = 'waiting';
        } else self.status = 'closed';
      });
      c.on('error', function (e) {
        if (self.isHost) return;   // 某位加入方出錯不影響房間
        self.err = String(e && e.type || e); self.status = 'error';
      });
    },
    _perr: function (e) {
      this.err = String(e && e.type || e);
      // 已連上之後配對伺服器斷線不影響直連
      if (this.status !== 'connected') this.status = 'error';
    },
    host: function (id) {
      var self = this;
      this.reset();
      this.isHost = true;
      this.status = 'opening';
      this.peer = new Peer(id, opts());
      this.peer.on('open', function () { self.status = 'waiting'; });
      this.peer.on('connection', function (c) {
        var n = 0, s = 1;
        for (var k in self.conns) n++;
        if (self.locked || n >= MAX_GUESTS) { c.on('open', function () { c.close(); }); return; }
        while (self.conns[s]) s++;
        self._wire(c, s);
      });
      this.peer.on('disconnected', function () { try { self.peer.reconnect(); } catch (e) {} });
      this.peer.on('error', function (e) { self._perr(e); });
    },
    join: function (id) {
      var self = this;
      this.reset();
      this.isHost = false;
      this.status = 'opening';
      this.peer = new Peer(opts());
      this.peer.on('open', function () {
        self.status = 'connecting';
        self._wire(self.peer.connect(id, { reliable: true, serialization: 'json' }), 0);
        setTimeout(function () { if (self.status === 'connecting') { self.err = 'timeout'; self.status = 'error'; } }, 15000);
      });
      this.peer.on('error', function (e) { self._perr(e); });
    },
    send: function (s) {
      for (var k in this.conns) { var c = this.conns[k]; if (c.open) c.send(s); }
    },
    sendTo: function (slot, s) {
      var c = this.conns[slot];
      if (c && c.open) c.send(s);
    },
    poll: function () {
      if (!this.inbox.length) return '';
      var r = this.inbox.join('\n');
      this.inbox = [];
      return r;
    },
    reset: function () {
      for (var k in this.conns) { try { this.conns[k].close(); } catch (e) {} }
      try { if (this.peer) this.peer.destroy(); } catch (e) {}
      this.peer = null; this.conns = {}; this.inbox = []; this.status = 'idle'; this.err = ''; this.locked = false;
    }
  };
  window.SBNet = N;
  window.addEventListener('pagehide', function () { N.reset(); });
})();
