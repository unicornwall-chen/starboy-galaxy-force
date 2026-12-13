// 星際男孩 連線雙打：PeerJS（WebRTC 直連）膠水層，給 Godot 用 JavaScriptBridge 呼叫
(function () {
  var ICE = [
    { urls: 'stun:stun.l.google.com:19302' },
    { urls: 'stun:stun1.l.google.com:19302' },
    { urls: 'stun:stun.cloudflare.com:3478' }
  ];
  function opts() {
    var o = { config: { iceServers: ICE }, debug: 0 };
    // 測試用：網址加 ?peerhost=localhost&peerport=9000 可改連本機配對伺服器
    var q = new URLSearchParams(location.search);
    if (q.get('peerhost')) { o.host = q.get('peerhost'); o.port = +(q.get('peerport') || 9000); o.path = '/'; o.secure = false; }
    return o;
  }
  var N = {
    peer: null, conn: null, inbox: [], status: 'idle', err: '',
    _conn: function (c) {
      var self = this;
      this.conn = c;
      c.on('open', function () { self.status = 'connected'; });
      c.on('data', function (d) { self.inbox.push(d); });
      c.on('close', function () { if (self.conn === c) self.status = 'closed'; });
      c.on('error', function (e) { self.err = String(e && e.type || e); self.status = 'error'; });
    },
    _perr: function (e) {
      this.err = String(e && e.type || e);
      // 已連上之後配對伺服器斷線不影響直連
      if (this.status !== 'connected') this.status = 'error';
    },
    host: function (id) {
      var self = this;
      this.reset();
      this.status = 'opening';
      this.peer = new Peer(id, opts());
      this.peer.on('open', function () { self.status = 'waiting'; });
      this.peer.on('connection', function (c) {
        if (self.conn && self.conn.open) { c.close(); return; }
        self._conn(c);
      });
      this.peer.on('error', function (e) { self._perr(e); });
    },
    join: function (id) {
      var self = this;
      this.reset();
      this.status = 'opening';
      this.peer = new Peer(opts());
      this.peer.on('open', function () {
        self.status = 'connecting';
        self._conn(self.peer.connect(id, { reliable: true, serialization: 'json' }));
        setTimeout(function () { if (self.status === 'connecting') { self.err = 'timeout'; self.status = 'error'; } }, 15000);
      });
      this.peer.on('error', function (e) { self._perr(e); });
    },
    send: function (s) { if (this.conn && this.conn.open) this.conn.send(s); },
    poll: function () {
      if (!this.inbox.length) return '';
      var r = this.inbox.join('\n');
      this.inbox = [];
      return r;
    },
    reset: function () {
      try { if (this.conn) this.conn.close(); } catch (e) {}
      try { if (this.peer) this.peer.destroy(); } catch (e) {}
      this.peer = null; this.conn = null; this.inbox = []; this.status = 'idle'; this.err = '';
    }
  };
  window.SBNet = N;
  window.addEventListener('pagehide', function () { N.reset(); });
})();
